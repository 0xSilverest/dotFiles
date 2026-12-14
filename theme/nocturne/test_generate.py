import io
import re
import os
import shutil
import sys
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from generate import (
    JS_RESERVED,
    ROOT,
    RENDERERS,
    PaletteError,
    check_contrast,
    contrast,
    load,
    main,
    resolve,
)

PALETTE = ROOT / "theme/nocturne/palette.toml"


def run_main(args):
    buf = io.StringIO()
    with redirect_stdout(buf):
        code = main(args)
    return code, buf.getvalue()


class ResolveTests(unittest.TestCase):
    def test_reference_resolves(self):
        p = resolve({"accent": {"gold": "#e6c385"}, "syntax": {"type": "gold"}})
        self.assertEqual(p["type"], "#e6c385")

    def test_chained_reference_resolves(self):
        p = resolve({"a": {"gold": "#e6c385"}, "b": {"type": "gold"}, "c": {"ansi3": "type"}})
        self.assertEqual(p["ansi3"], "#e6c385")

    def test_dangling_reference_raises(self):
        with self.assertRaisesRegex(PaletteError, "lavendr"):
            resolve({"syntax": {"keyword": "lavendr"}})

    def test_cycle_raises(self):
        with self.assertRaises(PaletteError):
            resolve({"a": {"x": "y"}, "b": {"y": "x"}})

    def test_alpha_hex_rejected(self):
        with self.assertRaises(PaletteError):
            resolve({"base": {"bg": "#1b1820ff"}})

    def test_bad_hex_rejected(self):
        with self.assertRaises(PaletteError):
            resolve({"base": {"bg": "#1b18zz"}})

    def test_duplicate_name_rejected(self):
        with self.assertRaises(PaletteError):
            resolve({"a": {"gold": "#000000"}, "b": {"gold": "#ffffff"}})

    def test_values_lowercased(self):
        p = resolve({"base": {"bg": "#1B1820"}})
        self.assertEqual(p["bg"], "#1b1820")


class ContrastTests(unittest.TestCase):
    def test_known_ratio(self):
        self.assertAlmostEqual(contrast("#1b1820", "#e5ddd1"), 13.0, delta=0.1)

    def test_symmetric(self):
        self.assertAlmostEqual(contrast("#000000", "#ffffff"), contrast("#ffffff", "#000000"))

    def test_real_palette_passes(self):
        groups = load(PALETTE)
        self.assertEqual(check_contrast(resolve(groups), groups), [])

    def test_dim_muted_fails(self):
        groups = load(PALETTE)
        groups["text"]["muted"] = "#5a5466"
        msgs = check_contrast(resolve(groups), groups)
        self.assertTrue(any("muted" in m for m in msgs))

    def test_dim_fg_fails_on_plum(self):
        groups = load(PALETTE)
        groups["base"]["plum"] = "#8a7a98"
        msgs = check_contrast(resolve(groups), groups)
        self.assertTrue(any("plum" in m for m in msgs))


class MainTests(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        self.palette = self.tmp / "palette.toml"
        shutil.copy(PALETTE, self.palette)
        self.cwd = os.getcwd()

    def tearDown(self):
        os.chdir(self.cwd)
        shutil.rmtree(self.tmp)

    def args(self):
        return ["--palette", str(self.palette), "--root", str(self.tmp)]

    def test_first_run_writes_every_output(self):
        code, out = run_main(self.args())
        self.assertEqual(code, 0)
        for rel in RENDERERS:
            self.assertTrue((self.tmp / rel).is_file(), rel)
            self.assertIn(f"wrote {rel}", out)

    def test_second_run_unchanged(self):
        run_main(self.args())
        mtimes = {rel: (self.tmp / rel).stat().st_mtime_ns for rel in RENDERERS}
        code, out = run_main(self.args())
        self.assertEqual(code, 0)
        self.assertNotIn("wrote", out)
        for rel in RENDERERS:
            self.assertIn(f"unchanged {rel}", out)
            self.assertEqual((self.tmp / rel).stat().st_mtime_ns, mtimes[rel])

    def test_runs_from_other_cwd(self):
        elsewhere = Path(tempfile.mkdtemp())
        try:
            os.chdir(elsewhere)
            code, _ = run_main(self.args())
            self.assertEqual(code, 0)
            self.assertEqual(list(elsewhere.iterdir()), [])
            self.assertTrue((self.tmp / "theme/nocturne/PALETTE.md").is_file())
        finally:
            os.chdir(self.cwd)
            shutil.rmtree(elsewhere)

    def test_invalid_palette_writes_nothing(self):
        self.palette.write_text(self.palette.read_text().replace('keyword = "lavender"', 'keyword = "lavendr"'))
        code, out = run_main(self.args())
        self.assertEqual(code, 1)
        self.assertIn("lavendr", out)
        self.assertEqual(sorted(p.name for p in self.tmp.iterdir()), ["palette.toml"])

    def test_contrast_failure_writes_nothing(self):
        self.palette.write_text(self.palette.read_text().replace('muted = "#8a8197"', 'muted = "#5a5466"'))
        code, out = run_main(self.args())
        self.assertEqual(code, 1)
        self.assertIn("muted", out)
        self.assertEqual(sorted(p.name for p in self.tmp.iterdir()), ["palette.toml"])

    def test_default_root_is_repo(self):
        self.assertTrue((ROOT / "theme/nocturne/palette.toml").is_file())


class PaletteMdTests(unittest.TestCase):
    def test_lists_names_and_ratios(self):
        groups = load(PALETTE)
        md = RENDERERS["theme/nocturne/PALETTE.md"](resolve(groups))
        self.assertIn("| text | fg | `#e5ddd1` | 13.0 |", md)
        self.assertIn("| syntax | string | `#9fb89a` |", md)


def palette():
    return resolve(load(PALETTE))


class KittyTests(unittest.TestCase):
    def setUp(self):
        self.out = RENDERERS[".config/kitty/nocturne.conf"](palette())
        self.lines = {line.split()[0]: line.split()[1] for line in self.out.splitlines() if line.strip()}

    def test_base_colors(self):
        self.assertEqual(self.lines["background"], "#1b1820")
        self.assertEqual(self.lines["foreground"], "#e5ddd1")
        self.assertEqual(self.lines["selection_background"], "#403448")
        self.assertEqual(self.lines["cursor"], "#e6c385")

    def test_all_sixteen_ansi(self):
        p = palette()
        for i in range(16):
            self.assertEqual(self.lines[f"color{i}"], p[f"ansi{i}"])


GTK3 = ROOT / ".config/gtk-3.0"
GTK3_SHEETS = ("gtk.css", "thunar.css", "firefox.css")
GTK_AT_RULES = {"define", "import", "keyframes", "media", "font", "supports", "namespace"}


class Gtk3Tests(unittest.TestCase):
    def setUp(self):
        self.out = RENDERERS[".config/gtk-3.0/colors.css"](palette())
        self.defined = set(re.findall(r"@define-color\s+([\w-]+)\s+#[0-9a-f]{6};", self.out))

    def test_defines_every_name_the_sheets_use(self):
        for sheet in GTK3_SHEETS:
            text = (GTK3 / sheet).read_text()
            own = set(re.findall(r"@define-color\s+([\w-]+)", text))
            used = {u for u in re.findall(r"@([A-Za-z_][\w]*)", text) if u not in GTK_AT_RULES}
            missing = used - own - self.defined
            self.assertEqual(missing, set(), sheet)

    def test_core_values(self):
        self.assertIn("@define-color background #1b1820;", self.out)
        self.assertIn("@define-color primary #b3a0ce;", self.out)
        self.assertIn("@define-color color0 #241e2b;", self.out)

    def test_sheets_have_no_hex_literals(self):
        for sheet in GTK3_SHEETS:
            text = (GTK3 / sheet).read_text()
            hits = [m.group(0) for m in re.finditer(r"#[0-9a-fA-F]{6}\b|#[0-9a-fA-F]{3}\b", text)]
            self.assertEqual(hits, [], sheet)

    def test_sheets_use_gtk_alpha_not_rgba_of_named(self):
        for sheet in GTK3_SHEETS:
            self.assertNotRegex((GTK3 / sheet).read_text(), r"rgba\(\s*@", sheet)

    def test_sheets_import_generated_colors(self):
        for sheet in GTK3_SHEETS:
            self.assertNotIn("colors-twilightSerpent", (GTK3 / sheet).read_text(), sheet)


class RepoOutputTests(unittest.TestCase):
    def test_generated_targets_are_regular_files(self):
        for rel in RENDERERS:
            path = ROOT / rel
            self.assertFalse(path.is_symlink(), rel)
            self.assertTrue(path.is_file(), rel)


class QtTests(unittest.TestCase):
    def scheme(self, rel):
        out = RENDERERS[rel](palette())
        rows = dict(line.split("=", 1) for line in out.splitlines() if "=" in line)
        return out, {k: [v.strip() for v in rows[k].split(",")] for k in rows}

    def test_shape_and_roles(self):
        for rel in (".config/qt5ct/colors/nocturne.conf", ".config/qt6ct/colors/nocturne.conf"):
            out, rows = self.scheme(rel)
            self.assertTrue(out.startswith("[ColorScheme]\n"))
            self.assertEqual(set(rows), {"active_colors", "inactive_colors", "disabled_colors"})
            for key, entries in rows.items():
                self.assertEqual(len(entries), 21, key)
            active = rows["active_colors"]
            self.assertEqual(active[0], "#ffe5ddd1")
            self.assertEqual(active[10], "#ff1b1820")
            self.assertEqual(active[12], "#ff403448")
            self.assertEqual(active[20], "#80e5ddd1")
            self.assertEqual(rows["disabled_colors"][6], "#ff8a8197")

    def test_configs_point_at_nocturne(self):
        for tool in ("qt5ct", "qt6ct"):
            conf = (ROOT / f".config/{tool}/{tool}.conf").read_text()
            self.assertIn(f"color_scheme_path=/home/silverest/.config/{tool}/colors/nocturne.conf", conf)
            self.assertNotIn("twilightSerpent", conf)


class HyprTests(unittest.TestCase):
    def test_hypr_lua_module(self):
        out = RENDERERS[".config/hypr/colors.lua"](palette())
        self.assertEqual(
            out,
            'return {\n'
            '    borderActive = "rgb(e6c385)",\n'
            '    borderInactive = "rgb(352b3e)",\n'
            '    shadow = "rgba(111015ee)",\n'
            '}\n',
        )

    def test_hyprlock_variables(self):
        out = RENDERERS[".config/hypr/hyprlock-colors.conf"](palette())
        self.assertIn("$fg = rgb(229, 221, 209)\n", out)
        self.assertIn("$bg = rgb(27, 24, 32)\n", out)
        self.assertIn("$lavender = rgb(179, 160, 206)\n", out)
        for name in ("surface1", "gold", "error", "warning"):
            self.assertIn(f"${name} = rgb(", out)

    def test_hyprland_uses_generated_colors(self):
        conf = (ROOT / ".config/hypr/hyprland.lua").read_text()
        self.assertIn('require("colors")', conf)
        self.assertNotRegex(conf, r"rgba?\([0-9a-fA-F]{6,8}\)")

    def test_hyprlock_hosts_use_variables(self):
        for host in ("desktop", "laptop"):
            conf = (ROOT / f".config/hypr/hyprlock-hosts/{host}.conf").read_text()
            self.assertIn("source = ~/.config/hypr/hyprlock-colors.conf", conf)
            self.assertNotRegex(conf, r"rgba?\(\s*\d")


NVIM = ROOT / ".config/nvim"
NVIM_KEYS = (
    "bg", "surface", "surfaceLight", "overlayLight", "caretRow", "indent", "selectedIndent", "border",
    "fg", "muted", "lineNumber", "comment", "primary", "secondary", "blue", "pink", "yellow", "green",
    "cyan", "error", "warning", "success", "link", "selection", "selectionFocused", "hover", "active",
    "diffAdd", "diffChange", "diffDelete", "diffText",
)


class NvimTests(unittest.TestCase):
    def test_palette_module_keys(self):
        out = RENDERERS[".config/nvim/lua/nocturne/palette.lua"](palette())
        self.assertTrue(out.startswith("return {\n"))
        for key in NVIM_KEYS:
            self.assertRegex(out, rf'\n  {key} = "#[0-9a-f]{{6}}",\n', key)
        self.assertIn('  bg = "#1b1820",\n', out)
        self.assertIn('  primary = "#b3a0ce",\n', out)
        self.assertIn('  none = "NONE",\n', out)

    def test_every_key_the_module_reads_is_generated(self):
        out = RENDERERS[".config/nvim/lua/nocturne/palette.lua"](palette())
        provided = set(re.findall(r"\n  (\w+) = ", out))
        for name in ("init.lua", "lualine.lua"):
            used = set(re.findall(r"\bp\.(\w+)", (NVIM / "lua/nocturne" / name).read_text()))
            self.assertEqual(used - provided, set(), name)

    def test_new_files_have_no_comments(self):
        for rel in ("lua/nocturne/init.lua", "lua/nocturne/lualine.lua", "colors/nocturne.lua"):
            self.assertNotRegex((NVIM / rel).read_text(), r"--", rel)

    def test_config_loads_nocturne(self):
        self.assertIn("colorscheme('nocturne')", (NVIM / "init.lua").read_text())
        self.assertIn("require('nocturne.lualine')", (NVIM / "lua/plugins.lua").read_text())


QML_PALETTES = (
    ".config/quickshell/nocturne/palette",
    ".config/quickshell/launcher/palette",
    ".config/quickshell/lockscreen/palette",
    ".config/quickshell/sddm-nocturne/palette",
)


class QmlPaletteTests(unittest.TestCase):
    def test_singleton_has_every_name(self):
        p = palette()
        for d in QML_PALETTES:
            out = RENDERERS[f"{d}/Nocturne.qml"](p)
            self.assertTrue(out.startswith("pragma Singleton\n"))
            self.assertIn("import QtQuick\n", out)
            self.assertIn("QtObject {\n", out)
            for name, value in p.items():
                if name in JS_RESERVED:
                    continue
                self.assertIn(f'    readonly property color {name}: "{value}"\n', out)

    @unittest.skipUnless(shutil.which("qml6"), "qml6 not installed")
    def test_loads_in_qml_engine(self):
        import subprocess
        tmp = Path(tempfile.mkdtemp())
        try:
            (tmp / "palette").mkdir()
            (tmp / "palette/Nocturne.qml").write_text(RENDERERS[f"{QML_PALETTES[0]}/Nocturne.qml"](palette()))
            (tmp / "palette/qmldir").write_text(RENDERERS[f"{QML_PALETTES[0]}/qmldir"](palette()))
            (tmp / "main.qml").write_text(
                'import QtQuick\nimport "palette"\n'
                'QtObject { Component.onCompleted: Qt.exit(String(Nocturne.gold) === "#e6c385" ? 0 : 7) }\n'
            )
            env = dict(os.environ, QT_QPA_PLATFORM="offscreen")
            result = subprocess.run(["qml6", str(tmp / "main.qml")], capture_output=True, text=True, timeout=20, env=env)
            self.assertEqual(result.returncode, 0)
        finally:
            shutil.rmtree(tmp)

    def test_reserved_words_are_not_properties(self):
        out = RENDERERS[f"{QML_PALETTES[0]}/Nocturne.qml"](palette())
        self.assertNotIn("property color function:", out)

    def test_qmldir(self):
        for d in QML_PALETTES:
            self.assertEqual(RENDERERS[f"{d}/qmldir"](palette()), "singleton Nocturne 1.0 Nocturne.qml\n")


GTK4 = ROOT / ".config/gtk-4.0"


class Gtk4Tests(unittest.TestCase):
    def setUp(self):
        self.out = RENDERERS[".config/gtk-4.0/gtk.css"](palette())

    def test_libadwaita_core_colors(self):
        self.assertIn("@define-color window_bg_color #1b1820;", self.out)
        self.assertIn("@define-color window_fg_color #e5ddd1;", self.out)
        self.assertIn("@define-color accent_bg_color #e6c385;", self.out)
        self.assertIn("@define-color accent_fg_color #111015;", self.out)
        self.assertIn("@define-color headerbar_bg_color #241e2b;", self.out)
        self.assertIn("@define-color popover_bg_color #2b2333;", self.out)
        self.assertIn("@define-color destructive_bg_color #ef7a84;", self.out)

    def test_every_line_is_a_hex_define(self):
        for line in self.out.splitlines():
            self.assertRegex(line, r"^@define-color [a-z_]+ #[0-9a-f]{6};$")

    def test_breeze_copy_is_gone(self):
        self.assertEqual(sorted(p.name for p in GTK4.iterdir()), ["gtk.css", "settings.ini"])


class FishTests(unittest.TestCase):
    def test_fish_colors(self):
        out = RENDERERS[".config/fish/conf.d/nocturne.fish"](palette())
        self.assertIn("set -g fish_color_command b3a0ce\n", out)
        self.assertIn("set -g fish_color_quote 9fb89a\n", out)
        self.assertIn("set -g fish_color_error ef7a84\n", out)
        self.assertIn("set -g fish_color_cwd e6c385\n", out)
        self.assertIn("set -g fish_color_selection --background=403448\n", out)
        self.assertIn("set -g __fish_git_prompt_color_branch b3a0ce\n", out)
        self.assertNotIn("#", out)

    def test_config_fish_no_longer_sets_colors(self):
        for line in (ROOT / ".config/fish/config.fish").read_text().splitlines():
            if line.lstrip().startswith("#"):
                continue
            self.assertNotRegex(line, r"fish_(pager_)?color|__fish_git_prompt_color|\b[0-9a-fA-F]{6}\b", line)


class YaziTests(unittest.TestCase):
    def setUp(self):
        import tomllib
        self.out = RENDERERS[".config/yazi/theme.toml"](palette())
        self.theme = tomllib.loads(self.out)

    def test_parses_with_expected_sections(self):
        for section in ("mgr", "tabs", "mode", "indicator", "status", "which", "help", "filetype"):
            self.assertIn(section, self.theme)

    def test_uses_palette_colors(self):
        self.assertEqual(self.theme["mgr"]["cwd"]["fg"], "#e6c385")
        self.assertEqual(self.theme["indicator"]["current"]["bg"], "#4b3d56")
        self.assertEqual(self.theme["mode"]["select_main"]["bg"], "#b3a0ce")

    def test_every_color_is_hex(self):
        colors = re.findall(r'(?:fg|bg) = "([^"]+)"', self.out)
        self.assertTrue(colors)
        for color in colors:
            self.assertRegex(color, r"^#[0-9a-f]{6}$")

    def test_directories_colored(self):
        rules = self.theme["filetype"]["rules"]
        self.assertIn({"url": "*/", "fg": "#8ea9cc"}, rules)


class HyprlockMarkupTests(unittest.TestCase):
    def test_hex_variable_for_markup(self):
        self.assertIn("$mutedHex = ##8a8197\n", RENDERERS[".config/hypr/hyprlock-colors.conf"](palette()))

    def test_no_literal_hex_in_hosts(self):
        for host in ("desktop", "laptop"):
            text = (ROOT / f".config/hypr/hyprlock-hosts/{host}.conf").read_text()
            self.assertNotRegex(text, r"##[0-9a-fA-F]{6}")


if __name__ == "__main__":
    unittest.main()
