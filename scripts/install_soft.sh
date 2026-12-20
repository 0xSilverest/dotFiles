#!/bin/bash
set -euo pipefail

print_usage() {
    echo "Usage: $0 [--gaming] [--nvidia] [--creative-suite]"
    echo "  --gaming         : Steam, Wine, Vulkan, Lutris, etc."
    echo "  --nvidia         : NVIDIA drivers"
    echo "  --creative-suite : GIMP, Inkscape, Krita, Darktable"
}

install_creative_suite=false
install_nvidia=false
install_gaming=false

while [[ "$#" -gt 0 ]]; do
    case $1 in
        --creative-suite) install_creative_suite=true ;;
        --nvidia) install_nvidia=true ;;
        --gaming) install_gaming=true ;;
        -h|--help) print_usage; exit 0 ;;
        *) echo "Unknown parameter passed: $1"; print_usage; exit 1 ;;
    esac
    shift
done

add_repo() {
    local alias="$1" url="$2"
    if ! zypper lr "$alias" &> /dev/null; then
        echo "Adding repository $alias..."
        sudo zypper ar -f "$url" "$alias"
    fi
}

echo "Installing personal software..."

add_repo home_AvengeMedia_danklinux \
    'https://download.opensuse.org/repositories/home:/AvengeMedia:/danklinux/openSUSE_Tumbleweed/'
sudo zypper --gpg-auto-import-keys ref

wm_de=(
    hyprland hyprpaper hyprlock hypridle
    thunar quickshell
    grim slurp wl-clipboard
)

terminal_utils=(
    kitty fish bat eza ncdu ripgrep
    ripgrep-bash-completion ripgrep-fish-completion
    bottom fzf fd neovim
    jq zoxide cnf
    yazi poppler-tools ImageMagick resvg 7zip
)

system_utils=(
    udiskie NetworkManager
    NetworkManager-applet qt6ct brightnessctl
    qt5ct gtk3-tools libnotify-tools xrandr
    opi flatpak
)

viewers=(
    qview okular
)

tools=(
    mpv playerctl ffmpeg-7 qbittorrent
    audacity obs-studio unrar peazip
    neovide easyeffects strawberry
    MozillaThunderbird mpd qutebrowser
)

fonts=(
    nerdfonts-symbolsonly-fonts iosevka-fonts
    google-noto-fonts fira-code-fonts
    fontawesome-fonts fontawesome-fonts-web
    google-noto-sans-cjk-fonts google-noto-coloremoji-fonts
    jetbrains-mono-fonts adobe-sourcesanspro-fonts
    google-droid-fonts liberation-fonts
)

flatpaks=(
    com.bitwarden.desktop
)

laptop=(
    tlp tlp-pd powertop intel-media-driver upower
)

creative_suite=(
    gimp inkscape darktable krita
)

gaming=(
    steam wine wine-gecko wine-mono winetricks
    vulkan-tools vulkan-devel
    vulkan-headers Mesa vkd3d-devel
    gamemode mangohud lutris
)

packages_to_install=(
    "${wm_de[@]}"
    "${terminal_utils[@]}"
    "${system_utils[@]}"
    "${viewers[@]}"
    "${tools[@]}"
    "${fonts[@]}"
)

case "$(hostnamectl chassis 2>/dev/null || true)" in
    laptop|tablet|convertible) packages_to_install+=("${laptop[@]}") ;;
esac

if [ "$install_creative_suite" = true ]; then
    packages_to_install+=("${creative_suite[@]}")
fi

if [ "$install_gaming" = true ]; then
    packages_to_install+=("${gaming[@]}")
fi

mapfile -t unique_packages < <(printf '%s\n' "${packages_to_install[@]}" | sort -u)

echo "Installing ${#unique_packages[@]} packages..."
sudo zypper in --no-confirm "${unique_packages[@]}"

if [ "$install_nvidia" = true ]; then
    echo "Installing NVIDIA repository and drivers..."
    sudo zypper in --no-confirm openSUSE-repos-Tumbleweed-NVIDIA
    sudo zypper --gpg-auto-import-keys ref
    sudo zypper inr --no-confirm
    sudo zypper in --no-confirm nvidia-settings
fi

echo "Installing codecs from Packman..."
opi codecs -n

echo "Installing flatpaks..."
sudo flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
sudo flatpak install -y --noninteractive flathub "${flatpaks[@]}"

fc-cache -f

echo "Software install complete."
