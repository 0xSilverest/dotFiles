#!/bin/bash
set -euo pipefail

echo "Starting development environment setup..."

tools=(
    git nodejs-default npm-default yarn
    gcc gcc-c++ make libstdc++-devel tree-sitter tree-sitter-devel
    zlib-devel gmp-devel libyaml-devel
    sdl2-compat-devel SDL2_ttf-devel
    zip docker
)

sudo zypper in --no-confirm "${tools[@]}"

echo "Installing SDKMAN and JVM languages..."

if [ ! -d "$HOME/.sdkman" ]; then
    curl -fsSL "https://get.sdkman.io?rcupdate=false" | bash
fi

bash -c '
    source "$HOME/.sdkman/bin/sdkman-init.sh"
    graal="$(sdk list java | grep -oE "[0-9][0-9.]*-graalce" | sort -V | tail -1)"
    for candidate in "java" "java $graal" kotlin gradle maven scala; do
        yes | sdk install $candidate || echo "warn: sdk install $candidate failed"
    done
'

echo "Setting up Neovim plugins..."
nvim --headless "+Lazy! sync" +qa

echo "Development environment setup complete!"
