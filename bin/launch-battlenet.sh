#!/bin/bash
# launch-battlenet.sh

GE="$HOME/.local/share/Steam/compatibilitytools.d/GE-Proton11-11-x86_64"
UMU=$(command -v umu-run || find "$HOME/.local/share" -name umu-run -type f 2>/dev/null | head -1)

env -u VK_ICD_FILENAMES -u LD_PRELOAD -u LD_LIBRARY_PATH -u __NV_PRIME_RENDER_OFFLOAD -u __NV_DISABLE_EXPLICIT_SYNC \
    GAMEID=umu-default \
    PROTONPATH="$GE" \
    WINEPREFIX=/home/silverest/Faugus/battlenet-ge \
    VK_LOADER_LAYERS_DISABLE='*' PROTON_LOG=1 WINE_SIMULATE_WRITECOPY=1 \
    PROTON_PREFER_SDL=1 \
    "$UMU" "/home/silverest/Faugus/battlenet/drive_c/Program Files (x86)/Battle.net/Battle.net.exe" --in-process-gpu
