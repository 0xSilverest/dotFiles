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
    printf '[General]\nInputMethod=\n\n[Theme]\nCurrent=twilight-nocturne\n' | sudo tee /etc/sddm.conf.d/zz-twilight-nocturne.conf > /dev/null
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

if command -v xdg-mime &> /dev/null; then
    echo "Setting default applications..."
    set_default() {
        local app="$1" mime
        shift
        for mime in "$@"; do
            xdg-mime default "$app" "$mime"
        done
    }

    set_default org.kde.okular.desktop application/pdf
    set_default thunar.desktop inode/directory
    set_default zen.desktop x-scheme-handler/http x-scheme-handler/https text/html
    set_default com.interversehq.qView.desktop image/jpeg image/png image/gif image/bmp image/tiff image/webp
    set_default mpv.desktop video/mp4 video/x-matroska video/x-msvideo video/webm
    set_default neovide.desktop text/plain text/x-python text/x-c++src text/x-c text/x-java \
        text/x-clojure text/x-shellscript text/x-makefile text/x-markdown application/x-yaml application/xml
    set_default kitty.desktop application/x-terminal-emulator
    set_default peazip.desktop application/zip application/x-7z-compressed application/x-rar \
        application/x-tar application/x-compressed-tar application/x-bzip-compressed-tar \
        application/x-xz-compressed-tar application/x-bzip application/x-gzip application/x-compress
    set_default org.strawberrymusicplayer.strawberry.desktop audio/mpeg audio/flac audio/x-wav \
        audio/aac audio/x-m4a audio/ogg
else
    echo "xdg-mime not found. Skipping default applications."
fi

echo "Setup complete please restart your pc."
