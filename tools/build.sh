#!/usr/bin/env bash
# Regera tudo: texturas -> Blender -> importacao no Godot. Ajuste os caminhos se precisar.
set -e
cd "$(dirname "$0")/.."
BLENDER="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
GODOT="${GODOT:-../SpriteClaude/Godot_v4.7.2-stable_win64.exe}"
python tools/make_textures.py
"$BLENDER" -b --factory-startup --python-exit-code 1 -P tools/build_characters.py | grep -E "Error|PASSO|EXPORT_OK"
"$GODOT" --headless --path game --import > /dev/null
