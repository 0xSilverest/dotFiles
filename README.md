# dotFiles

### Preview

![Preview1](./Imgs/preview1.webp)
![Preview2](./Imgs/preview2.webp)
![Preview3](./Imgs/preview3.webp)

Credit:

Georgi Karadenizov : ![Wallpaper](https://www.artstation.com/artwork/LRPJBP)

### Tools

| Tools | Software |
| --- | --- |
| WM | [Hyprland](.config/hypr) |
| Shell UI | Quickshell (separate repo) |
| Terminal | [Kitty](.config/kitty) |
| Shell | [fish](.config/fish) |
| Editor | [Neovim](.config/nvim) |
| File Manager | [Thunar](.config/gtk-3.0) |
| Launcher | Quickshell (separate repo) |

### Fixes

GRUB config for Huawei Matebook 14D AMD Ryzen 2500U to random freezes issues

```
GRUB_CMDLINE_LINUX_DEFAULT="quiet idle=nomwait acpi_backlight=video apparmor=1"
```
