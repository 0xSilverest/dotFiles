# Twilight Serpent Nocturne

`palette.toml` is the single source of truth for every color on the desktop. Values are `#rrggbb` or the name of another color. Never edit a generated file by hand: change the palette and regenerate.

## Regenerate

```bash
python3 ~/dotFiles/theme/nocturne/generate.py
```

The generator validates the palette (unknown or cyclic names, bad hex, contrast against `bg`) and writes nothing if anything fails. It only rewrites files whose content changed and prints `wrote` or `unchanged` for each.

Tests:

```bash
cd ~/dotFiles && python3 -m unittest discover -s theme/nocturne -v
```

## Generated files

| File | Applies to | How to apply |
|---|---|---|
| `theme/nocturne/PALETTE.md` | human-readable sheet | nothing to do |
| `.config/kitty/nocturne.conf` | kitty | ctrl+shift+f5, or `pkill -USR1 kitty` |
| `.config/gtk-3.0/colors.css` | GTK 3 apps (gtk.css, thunar.css, firefox.css import it) | restart the app |
| `.config/gtk-4.0/gtk.css` | GTK 4 / libadwaita apps (ProtonPlus, Zenity, pavucontrol, Geeqie) | restart the app |
| `.config/qt5ct/colors/nocturne.conf`, `.config/qt6ct/colors/nocturne.conf` | Qt 5 and Qt 6 apps (Qt 6 apps load qt6ct even with `QT_QPA_PLATFORMTHEME=qt5ct`, since qt6ct registers that key) | restart the app |
| `.config/hypr/colors.lua` | Hyprland borders and shadow (`require("colors")` in hyprland.lua) | auto-reload on save |
| `.config/hypr/hyprlock-colors.conf` | hyprlock fallback lock (sourced by hyprlock-hosts/*.conf) | next lock |
| `.config/nvim/lua/nocturne/palette.lua` | nvim `nocturne` colorscheme and lualine theme | `:colorscheme nocturne` or restart nvim |
| `.config/quickshell/{nocturne/palette,launcher/palette,lockscreen/palette,sddm-nocturne/palette}/Nocturne.qml` + `qmldir` | quickshell bar, launcher, lockscreen, SDDM theme: singleton `Nocturne`, used as `Nocturne.gold`. Every file imports `"palette"` from its own folder (symlinked files resolve from the symlink folder). Names that are JavaScript reserved words (e.g. `function`) are left out. | quickshell auto-reloads (lock to test the lockscreen); SDDM via install_config.sh |
| `.config/fish/conf.d/nocturne.fish` | fish syntax, pager and git prompt colors | new shells (or `source` it) |
