#!/bin/bash
# Baut Browser- und Android-Fassung nach godot/build. Aufruf: tools/export.sh [Pfad zu godot]
set -e; cd "$(dirname "$0")/.."; G=${1:-godot}; mkdir -p build/web; touch build/.gdignore; rm -f build/web/*
$G --headless --path . --export-release Web build/web/index.html
gzip -9 -c build/web/index.wasm > build/web/engine.bin; rm build/web/index.wasm build/web/index*.png
$G --headless --path . --export-release Android build/BunkerZero.apk
