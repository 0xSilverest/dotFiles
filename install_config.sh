#!/bin/bash
set -euo pipefail

DOT_FILES_DIR="$HOME/dotFiles"
SCRIPTS_DIR="$DOT_FILES_DIR/scripts"

echo "Starting comprehensive setup process..."

if [ -f "$SCRIPTS_DIR/install_soft.sh" ]; then
    echo "Installing software..."
    bash "$SCRIPTS_DIR/install_soft.sh" "$@"
else
    echo "Warning: install_soft.sh not found in $SCRIPTS_DIR"
fi

if [ -x "$DOT_FILES_DIR/dotfiles_manager" ]; then
    echo "Restoring dotfiles..."
    bash "$DOT_FILES_DIR/dotfiles_manager" restore
else
    echo "Warning: dotfiles_manager not found in $DOT_FILES_DIR"
fi

if [ -f "$SCRIPTS_DIR/setup_dev_environment.sh" ]; then
    echo "Setting up development environment..."
    bash "$SCRIPTS_DIR/setup_dev_environment.sh"
else
    echo "Warning: setup_dev_environment.sh not found in $SCRIPTS_DIR"
fi

echo "Setting up additional configurations..."

QS_PAM="$HOME/.config/quickshell/lockscreen/pam/quickshell-lock"
if [ -f "$QS_PAM" ]; then
    echo "Installing quickshell lockscreen PAM stack..."
    sudo install -m 644 "$QS_PAM" /etc/pam.d/quickshell-lock
    sudo install -d -m 700 -o "$USER" -g root /var/lib/quickshell-faillock
else
    echo "Warning: $QS_PAM not found, lockscreen will fall back to hyprlock"
fi

SDDM_THEME="$HOME/.config/quickshell/sddm-nocturne"
if [ -d "$SDDM_THEME" ] && [ -d /usr/share/sddm ]; then
    echo "Installing SDDM theme twilight-nocturne..."
    sudo rm -rf /usr/share/sddm/themes/twilight-nocturne
    sudo cp -r "$SDDM_THEME" /usr/share/sddm/themes/twilight-nocturne
    sudo mkdir -p /etc/sddm.conf.d
    printf '[Theme]\nCurrent=twilight-nocturne\n' | sudo tee /etc/sddm.conf.d/zz-twilight-nocturne.conf > /dev/null
else
    echo "Warning: SDDM or $SDDM_THEME missing, skipping login theme"
fi

if [ -x "$(command -v fish)" ]; then
    echo "Setting fish as default shell..."
    grep -qxF /usr/bin/fish /etc/shells || echo /usr/bin/fish | sudo tee -a /etc/shells
    current_shell="$(getent passwd "$USER" | cut -d: -f7)"
    if [ "$current_shell" != "/usr/bin/fish" ]; then
        chsh -s /usr/bin/fish
    fi
else
    echo "Fish shell not found. Skipping default shell change."
fi

echo "Setting up Neovim environment variables..."
fish -c "set -U EDITOR nvim"
fish -c "set -U VISUAL nvim"

if [ -x "$(command -v xdg-mime)" ]; then
    echo "Setting defaults..."
    xdg-mime default org.kde.okular.desktop application/pdf

    xdg-mime default thunar.desktop inode/directory

    xdg-mime default zen.desktop x-scheme-handler/http
    xdg-mime default zen.desktop x-scheme-handler/https
    xdg-mime default zen.desktop text/html

    xdg-mime default qview.desktop image/jpeg
    xdg-mime default qview.desktop image/png
    xdg-mime default qview.desktop image/gif
    xdg-mime default qview.desktop image/bmp
    xdg-mime default qview.desktop image/tiff

    xdg-mime default mpv.desktop video/mp4
    xdg-mime default mpv.desktop video/x-matroska
    xdg-mime default mpv.desktop video/x-msvideo

    xdg-mime default neovide.desktop text/plain
    xdg-mime default neovide.desktop text/x-python
    xdg-mime default neovide.desktop text/x-c++src
    xdg-mime default neovide.desktop text/x-c
    xdg-mime default neovide.desktop text/x-java
    xdg-mime default neovide.desktop text/x-clojure
    xdg-mime default neovide.desktop text/x-shellscript
    xdg-mime default neovide.desktop text/x-makefile
    xdg-mime default neovide.desktop text/x-markdown
    xdg-mime default neovide.desktop application/x-yaml
    xdg-mime default neovide.desktop application/xml

    xdg-mime default kitty.desktop application/x-terminal-emulator

    xdg-mime default org.kde.ark.desktop application/x-compress
    xdg-mime default org.kde.ark.desktop application/x-compressed-tar
    xdg-mime default org.kde.ark.desktop application/x-bzip-compressed-tar
    xdg-mime default org.kde.ark.desktop application/x-tar
    xdg-mime default org.kde.ark.desktop application/x-bzip
    xdg-mime default org.kde.ark.desktop application/x-gzip
    xdg-mime default org.kde.ark.desktop application/zip
    xdg-mime default org.kde.ark.desktop application/x-7z-compressed
    xdg-mime default org.kde.ark.desktop application/x-rar
    xdg-mime default org.kde.ark.desktop application/x-xz-compressed-tar

    xdg-mime default org.strawberrymusicplayer.strawberry.desktop audio/mpeg
    xdg-mime default org.strawberrymusicplayer.strawberry.desktop audio/flac
    xdg-mime default org.strawberrymusicplayer.strawberry.desktop audio/x-wav
    xdg-mime default org.strawberrymusicplayer.strawberry.desktop audio/aac
    xdg-mime default org.strawberrymusicplayer.strawberry.desktop audio/x-m4a
    xdg-mime default org.strawberrymusicplayer.strawberry.desktop audio/ogg
else
    echo "xdg-mime not found. Skipping default PDF viewer setup."
fi

echo "Setup complete please restart your pc."
