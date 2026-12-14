import argparse
import re
import sys
import tomllib
from pathlib import Path
from typing import Callable

ROOT = Path(__file__).resolve().parents[2]
HEX = re.compile(r"^#[0-9a-fA-F]{6}$")
CHECKED_GROUPS = ("text", "syntax", "status")
MIN_TEXT = 4.5
MIN_FG = 7.0
FG_SURFACES = ("plum", "surface3", "selectionFocused", "diffAdd", "diffChange", "diffDelete", "diffText")


class PaletteError(Exception):
    pass


class Palette(dict):
    def __init__(self, values: dict[str, str], groups: dict[str, dict[str, str]]):
        super().__init__(values)
        self.groups = groups


def load(path: Path) -> dict[str, dict[str, str]]:
    with open(path, "rb") as f:
        return tomllib.load(f)


def resolve(groups: dict[str, dict[str, str]]) -> Palette:
    raw: dict[str, str] = {}
    for group, entries in groups.items():
        for name, value in entries.items():
            if name in raw:
                raise PaletteError(f"duplicate name {name} in group {group}")
            raw[name] = value

    resolved: dict[str, str] = {}

    def lookup(name: str, seen: tuple[str, ...]) -> str:
        if name in resolved:
            return resolved[name]
        if name in seen:
            raise PaletteError(f"cyclic reference {' -> '.join(seen + (name,))}")
        if name not in raw:
            raise PaletteError(f"unknown name {name} referenced by {seen[-1]}")
        value = raw[name]
        if value.startswith("#"):
            if not HEX.match(value):
                raise PaletteError(f"{name} = {value} is not #rrggbb")
            result = value.lower()
        else:
            result = lookup(value, seen + (name,))
        resolved[name] = result
        return result

    for name in raw:
        lookup(name, ())
    return Palette({name: resolved[name] for name in raw}, groups)


def _luminance(hex_color: str) -> float:
    channels = [int(hex_color[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    linear = [c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4 for c in channels]
    return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]


def contrast(a: str, b: str) -> float:
    la, lb = _luminance(a), _luminance(b)
    return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)


def check_contrast(p: dict[str, str], groups: dict[str, dict[str, str]]) -> list[str]:
    messages = []
    for group in CHECKED_GROUPS:
        for name in groups.get(group, {}):
            minimum = MIN_FG if name == "fg" else MIN_TEXT
            ratio = contrast(p[name], p["bg"])
            if ratio < minimum:
                messages.append(f"{name} on bg is {ratio:.2f}, needs {minimum}")
    for surface in FG_SURFACES:
        if surface in p:
            ratio = contrast(p["fg"], p[surface])
            if ratio < MIN_FG:
                messages.append(f"fg on {surface} is {ratio:.2f}, needs {MIN_FG}")
    return messages


def render_palette_md(p: Palette) -> str:
    lines = ["# Twilight Serpent Nocturne palette", "", "| Group | Name | Hex | Contrast on bg |", "|---|---|---|---|"]
    for group, entries in p.groups.items():
        for name in entries:
            ratio = f"{contrast(p[name], p['bg']):.1f}" if group in CHECKED_GROUPS else ""
            lines.append(f"| {group} | {name} | `{p[name]}` | {ratio} |")
    return "\n".join(lines) + "\n"


def render_kitty(p: Palette) -> str:
    pairs = [
        ("foreground", p["fg"]),
        ("background", p["bg"]),
        ("selection_foreground", p["fg"]),
        ("selection_background", p["selection"]),
        ("cursor", p["gold"]),
        ("cursor_text_color", p["bg"]),
        ("url_color", p["dustyBlue"]),
        ("active_border_color", p["borderActive"]),
        ("inactive_border_color", p["borderInactive"]),
        ("bell_border_color", p["warning"]),
        ("wayland_titlebar_color", "system"),
        ("active_tab_foreground", p["bg"]),
        ("active_tab_background", p["gold"]),
        ("inactive_tab_foreground", p["fg"]),
        ("inactive_tab_background", p["surface1"]),
        ("tab_bar_background", p["bg"]),
        ("mark1_foreground", p["bg"]),
        ("mark1_background", p["dustyBlue"]),
        ("mark2_foreground", p["bg"]),
        ("mark2_background", p["lavender"]),
        ("mark3_foreground", p["bg"]),
        ("mark3_background", p["softTeal"]),
    ]
    pairs += [(f"color{i}", p[f"ansi{i}"]) for i in range(16)]
    return "\n".join(f"{key:<24}{value}" for key, value in pairs) + "\n"


GTK3_NAMES = {
    "primary": "lavender",
    "secondary": "sage",
    "foreground": "fg",
    "muted": "muted",
    "background": "bg",
    "surface": "surface1",
    "surfaceLight": "surface2",
    "accent1": "dustyBlue",
    "accent2": "rose",
    "accent3": "gold",
    "accent4": "sage",
    "accent5": "softTeal",
    "error": "error",
    "warning": "warning",
    "success": "success",
    "link": "dustyBlue",
    "border": "plum",
    "selection": "selection",
    "hover": "hover",
    "active": "active",
    "comment": "comment",
    "cursor": "gold",
}


def render_gtk3(p: Palette) -> str:
    pairs = [(name, p[source]) for name, source in GTK3_NAMES.items()]
    pairs += [(f"color{i}", p[f"ansi{i}"]) for i in range(16)]
    return "\n".join(f"@define-color {name} {value};" for name, value in pairs) + "\n"


GTK4_NAMES = {
    "accent_color": "gold",
    "accent_bg_color": "gold",
    "accent_fg_color": "abyss",
    "destructive_color": "error",
    "destructive_bg_color": "error",
    "destructive_fg_color": "abyss",
    "success_color": "sage",
    "success_bg_color": "sage",
    "success_fg_color": "abyss",
    "warning_color": "warning",
    "warning_bg_color": "warning",
    "warning_fg_color": "abyss",
    "error_color": "error",
    "error_bg_color": "error",
    "error_fg_color": "abyss",
    "window_bg_color": "bg",
    "window_fg_color": "fg",
    "view_bg_color": "abyss",
    "view_fg_color": "fg",
    "headerbar_bg_color": "surface1",
    "headerbar_fg_color": "fg",
    "headerbar_border_color": "surface3",
    "headerbar_backdrop_color": "bg",
    "headerbar_shade_color": "abyss",
    "sidebar_bg_color": "surface1",
    "sidebar_fg_color": "fg",
    "sidebar_backdrop_color": "bg",
    "sidebar_border_color": "surface3",
    "sidebar_shade_color": "abyss",
    "secondary_sidebar_bg_color": "bg",
    "secondary_sidebar_fg_color": "fg",
    "secondary_sidebar_backdrop_color": "bg",
    "secondary_sidebar_border_color": "surface3",
    "secondary_sidebar_shade_color": "abyss",
    "card_bg_color": "surface1",
    "card_fg_color": "fg",
    "card_shade_color": "abyss",
    "dialog_bg_color": "surface1",
    "dialog_fg_color": "fg",
    "popover_bg_color": "surface2",
    "popover_fg_color": "fg",
    "popover_shade_color": "abyss",
    "thumbnail_bg_color": "surface2",
    "thumbnail_fg_color": "fg",
    "shade_color": "abyss",
    "scrollbar_outline_color": "abyss",
}


def render_gtk4(p: Palette) -> str:
    return "\n".join(f"@define-color {name} {p[source]};" for name, source in GTK4_NAMES.items()) + "\n"


QT_ROLES = (
    "fg", "surface1", "plum", "surface3", "abyss", "surface2", "fg", "fg", "fg", "surface1",
    "bg", "abyss", "selection", "fg", "dustyBlue", "lavender", "surface2", "muted", "surface1", "fg",
)


def render_qt(p: Palette) -> str:
    def row(text_override: str | None) -> str:
        entries = []
        for index, name in enumerate(QT_ROLES):
            if text_override and index in (0, 6, 8):
                name = text_override
            entries.append("#ff" + p[name][1:])
        entries.append("#80" + p["fg"][1:])
        return ", ".join(entries)

    return (
        "[ColorScheme]\n"
        f"active_colors={row(None)}\n"
        f"disabled_colors={row('muted')}\n"
        f"inactive_colors={row(None)}\n"
    )


def render_hypr_lua(p: Palette) -> str:
    return (
        "return {\n"
        f'    borderActive = "rgb({p["borderActive"][1:]})",\n'
        f'    borderInactive = "rgb({p["borderInactive"][1:]})",\n'
        f'    shadow = "rgba({p["abyss"][1:]}ee)",\n'
        "}\n"
    )


HYPRLOCK_NAMES = ("fg", "bg", "surface1", "gold", "lavender", "error", "warning")


def render_hyprlock(p: Palette) -> str:
    lines = []
    for name in HYPRLOCK_NAMES:
        r, g, b = (int(p[name][i:i + 2], 16) for i in (1, 3, 5))
        lines.append(f"${name} = rgb({r}, {g}, {b})")
    lines.append(f"$mutedHex = #{p['muted']}")
    return "\n".join(lines) + "\n"


NVIM_NAMES = {
    "bg": "bg",
    "surface": "surface1",
    "surfaceLight": "surface2",
    "overlayLight": "plum",
    "caretRow": "surface1",
    "indent": "surface2",
    "selectedIndent": "surface3",
    "border": "plum",
    "fg": "fg",
    "muted": "muted",
    "lineNumber": "muted",
    "comment": "comment",
    "primary": "lavender",
    "secondary": "sage",
    "blue": "dustyBlue",
    "pink": "rose",
    "yellow": "gold",
    "green": "sage",
    "cyan": "softTeal",
    "error": "error",
    "warning": "warning",
    "success": "success",
    "link": "dustyBlue",
    "selection": "selection",
    "selectionFocused": "selectionFocused",
    "hover": "hover",
    "active": "active",
    "diffAdd": "diffAdd",
    "diffChange": "diffChange",
    "diffDelete": "diffDelete",
    "diffText": "diffText",
}


def render_nvim(p: Palette) -> str:
    lines = [f'  {key} = "{p[source]}",' for key, source in NVIM_NAMES.items()]
    lines.append('  none = "NONE",')
    return "return {\n" + "\n".join(lines) + "\n}\n"


JS_RESERVED = frozenset(
    "await break case catch class const continue debugger default delete do else enum export extends "
    "false finally for function if implements import in instanceof interface let new null package "
    "private protected public return static super switch this throw true try typeof var void while "
    "with yield".split()
)


def render_qml_palette(p: Palette) -> str:
    props = "\n".join(
        f'    readonly property color {name}: "{value}"' for name, value in p.items() if name not in JS_RESERVED
    )
    return f"pragma Singleton\nimport QtQuick\n\nQtObject {{\n{props}\n}}\n"


def render_qmldir(p: Palette) -> str:
    return "singleton Nocturne 1.0 Nocturne.qml\n"


QML_PALETTE_DIRS = (
    ".config/quickshell/nocturne/palette",
    ".config/quickshell/launcher/palette",
    ".config/quickshell/lockscreen/palette",
    ".config/quickshell/sddm-nocturne/palette",
)


FISH_COLORS = (
    ("fish_color_normal", "fg"),
    ("fish_color_command", "lavender"),
    ("fish_color_keyword", "rose"),
    ("fish_color_quote", "sage"),
    ("fish_color_redirection", "softTeal"),
    ("fish_color_end", "warning"),
    ("fish_color_error", "error"),
    ("fish_color_param", "fg"),
    ("fish_color_option", "dustyBlue"),
    ("fish_color_comment", "muted"),
    ("fish_color_selection", "--background=selection"),
    ("fish_color_search_match", "--background=selectionFocused"),
    ("fish_color_operator", "softTeal"),
    ("fish_color_escape", "rose"),
    ("fish_color_autosuggestion", "muted"),
    ("fish_color_valid_path", "--underline"),
    ("fish_color_cwd", "gold"),
    ("fish_color_user", "sage"),
    ("fish_color_host", "dustyBlue"),
    ("fish_pager_color_progress", "muted"),
    ("fish_pager_color_prefix", "gold"),
    ("fish_pager_color_completion", "fg"),
    ("fish_pager_color_description", "muted"),
    ("fish_pager_color_selected_background", "--background=selectionFocused"),
    ("__fish_git_prompt_color_branch", "lavender"),
    ("__fish_git_prompt_color_upstream", "softTeal"),
    ("__fish_git_prompt_color_staged", "sage"),
    ("__fish_git_prompt_color_stashed", "dustyBlue"),
    ("__fish_git_prompt_color_unstaged", "warning"),
    ("__fish_git_prompt_color_untracked", "error"),
)


def render_fish(p: Palette) -> str:
    lines = []
    for var, spec in FISH_COLORS:
        if spec.startswith("--background="):
            value = "--background=" + p[spec.split("=", 1)[1]][1:]
        elif spec.startswith("--"):
            value = spec
        else:
            value = p[spec][1:]
        lines.append(f"set -g {var} {value}")
    return "\n".join(lines) + "\n"


def _yazi_style(p: Palette, fg: str | None = None, bg: str | None = None, **flags: bool) -> str:
    parts = []
    if fg:
        parts.append(f'fg = "{p[fg]}"')
    if bg:
        parts.append(f'bg = "{p[bg]}"')
    parts.extend(f"{k} = {'true' if v else 'false'}" for k, v in flags.items())
    return "{ " + ", ".join(parts) + " }" if parts else "{}"


YAZI_SECTIONS: tuple[tuple[str, tuple[tuple[str, dict], ...]], ...] = (
    ("mgr", (
        ("cwd", {"fg": "gold", "bold": True}),
        ("find_keyword", {"fg": "gold", "bold": True, "underline": True}),
        ("find_position", {"fg": "lavender", "bold": True}),
        ("symlink_target", {"fg": "softTeal", "italic": True}),
        ("marker_copied", {"fg": "sage", "bg": "sage"}),
        ("marker_cut", {"fg": "error", "bg": "error"}),
        ("marker_marked", {"fg": "softTeal", "bg": "softTeal"}),
        ("marker_selected", {"fg": "gold", "bg": "gold"}),
        ("count_copied", {"fg": "bg", "bg": "sage"}),
        ("count_cut", {"fg": "bg", "bg": "error"}),
        ("count_selected", {"fg": "bg", "bg": "gold"}),
        ("border_style", {"fg": "borderInactive"}),
    )),
    ("tabs", (
        ("active", {"fg": "bg", "bg": "gold", "bold": True}),
        ("inactive", {"fg": "fg", "bg": "surface1"}),
    )),
    ("mode", (
        ("normal_main", {"fg": "bg", "bg": "gold", "bold": True}),
        ("normal_alt", {"fg": "gold", "bg": "surface2"}),
        ("select_main", {"fg": "bg", "bg": "lavender", "bold": True}),
        ("select_alt", {"fg": "lavender", "bg": "surface2"}),
        ("unset_main", {"fg": "bg", "bg": "rose", "bold": True}),
        ("unset_alt", {"fg": "rose", "bg": "surface2"}),
    )),
    ("indicator", (
        ("parent", {"fg": "fg", "bg": "selection"}),
        ("current", {"fg": "fg", "bg": "selectionFocused", "bold": True}),
        ("preview", {"fg": "fg", "bg": "selection"}),
    )),
    ("status", (
        ("perm_sep", {"fg": "muted"}),
        ("perm_type", {"fg": "sage"}),
        ("perm_read", {"fg": "gold"}),
        ("perm_write", {"fg": "error"}),
        ("perm_exec", {"fg": "softTeal"}),
        ("progress_label", {"fg": "fg", "bold": True}),
        ("progress_normal", {"fg": "sage", "bg": "surface2"}),
        ("progress_error", {"fg": "error", "bg": "surface2"}),
    )),
    ("which", (
        ("border", {"fg": "borderActive"}),
        ("mask", {"bg": "abyss"}),
        ("cand", {"fg": "softTeal"}),
        ("rest", {"fg": "muted"}),
        ("desc", {"fg": "lavender"}),
        ("separator_style", {"fg": "muted"}),
    )),
    ("confirm", (
        ("border", {"fg": "borderActive"}),
        ("title", {"fg": "gold"}),
        ("btn_yes", {"fg": "bg", "bg": "gold"}),
    )),
    ("spot", (
        ("border", {"fg": "borderActive"}),
        ("title", {"fg": "gold"}),
        ("tbl_col", {"fg": "dustyBlue"}),
        ("tbl_cell", {"fg": "bg", "bg": "gold"}),
    )),
    ("notify", (
        ("title_info", {"fg": "info"}),
        ("title_warn", {"fg": "warning"}),
        ("title_error", {"fg": "error"}),
    )),
    ("pick", (
        ("border", {"fg": "borderActive"}),
        ("active", {"fg": "lavender", "bold": True}),
    )),
    ("input", (
        ("border", {"fg": "borderActive"}),
        ("title", {"fg": "gold"}),
        ("selected", {"fg": "fg", "bg": "selectionFocused"}),
    )),
    ("cmp", (
        ("border", {"fg": "borderActive"}),
        ("active", {"fg": "fg", "bg": "selectionFocused"}),
    )),
    ("tasks", (
        ("border", {"fg": "borderActive"}),
        ("title", {"fg": "gold"}),
        ("hovered", {"fg": "lavender", "bold": True}),
    )),
    ("help", (
        ("border", {"fg": "borderActive"}),
        ("chord", {"fg": "softTeal"}),
        ("desc", {"fg": "muted"}),
        ("hovered", {"fg": "fg", "bg": "selectionFocused", "bold": True}),
    )),
)

YAZI_FILETYPES: tuple[tuple[str, str], ...] = (
    ('mime = "image/*"', "gold"),
    ('mime = "{audio,video}/*"', "lavender"),
    ('mime = "application/{zip,rar,7z*,tar,gzip,xz,zstd,bzip*,lzma,compress,archive,cpio,arj,xar,ms-cab*}"', "rose"),
    ('mime = "application/{pdf,doc,rtf,epub*}"', "sage"),
    ('url = "*", is = "orphan"', "error"),
    ('url = "*", is = "exec"', "sage"),
    ('url = "*/"', "dustyBlue"),
)


def render_yazi(p: Palette) -> str:
    lines = []
    for section, entries in YAZI_SECTIONS:
        lines.append(f"[{section}]")
        width = max(len(key) for key, _ in entries)
        for key, style in entries:
            lines.append(f"{key.ljust(width)} = {_yazi_style(p, **style)}")
        lines.append("")
    lines.append("[filetype]")
    lines.append("rules = [")
    for match, color in YAZI_FILETYPES:
        lines.append(f'    {{ {match}, fg = "{p[color]}" }},')
    lines.append("]")
    return "\n".join(lines) + "\n"


RENDERERS: dict[str, Callable[[Palette], str]] = {
    ".config/fish/conf.d/nocturne.fish": render_fish,
    **{f"{d}/Nocturne.qml": render_qml_palette for d in QML_PALETTE_DIRS},
    **{f"{d}/qmldir": render_qmldir for d in QML_PALETTE_DIRS},
    ".config/nvim/lua/nocturne/palette.lua": render_nvim,
    ".config/hypr/colors.lua": render_hypr_lua,
    ".config/hypr/hyprlock-colors.conf": render_hyprlock,
    ".config/qt5ct/colors/nocturne.conf": render_qt,
    ".config/qt6ct/colors/nocturne.conf": render_qt,
    ".config/gtk-3.0/colors.css": render_gtk3,
    ".config/gtk-4.0/gtk.css": render_gtk4,
    "theme/nocturne/PALETTE.md": render_palette_md,
    ".config/kitty/nocturne.conf": render_kitty,
    ".config/yazi/theme.toml": render_yazi,
}


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--palette", type=Path, default=ROOT / "theme/nocturne/palette.toml")
    parser.add_argument("--root", type=Path, default=ROOT)
    args = parser.parse_args(argv)

    try:
        groups = load(args.palette)
        p = resolve(groups)
    except (PaletteError, tomllib.TOMLDecodeError) as e:
        print(f"error: {e}")
        return 1
    problems = check_contrast(p, groups)
    if problems:
        for problem in problems:
            print(f"error: {problem}")
        return 1

    outputs = {rel: render(p) for rel, render in RENDERERS.items()}
    root = args.root.resolve()
    for rel, content in outputs.items():
        target = root / rel
        if target.is_file() and target.read_text() == content:
            print(f"unchanged {rel}")
            continue
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(content)
        print(f"wrote {rel}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
