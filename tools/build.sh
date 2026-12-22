#!/usr/bin/env bash
# Regera tudo: texturas -> Blender -> importacao no Godot. Ajuste os caminhos se precisar.
set -e
cd "$(dirname "$0")/.."
BLENDER="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
GODOT="${GODOT:-../SpriteClaude/Godot_v4.7.2-stable_win64.exe}"
python tools/make_textures.py
"$BLENDER" -b --factory-startup --python-exit-code 1 -P tools/build_characters.py | grep -E "Error|PASSO|EXPORT_OK"
"$BLENDER" -b --factory-startup --python-exit-code 1 -P tools/build_boat.py | grep -E "Error|EXPORT_OK"
"$BLENDER" -b --factory-startup --python-exit-code 1 -P tools/build_fishing.py | grep -E "Error|PONTA|EXPORT_OK"
"$BLENDER" -b --factory-startup --python-exit-code 1 -P tools/build_shore.py | grep -E "Error|EXPORT_OK"
"$BLENDER" -b --factory-startup --python-exit-code 1 -P tools/build_menu.py | grep -E "Error|EXPORT_OK"
"$BLENDER" -b --factory-startup --python-exit-code 1 -P tools/build_town.py | grep -E "Error|EXPORT_OK"
"$BLENDER" -b --factory-startup --python-exit-code 1 -P tools/build_market.py | grep -E "Error|EXPORT_OK"
"$BLENDER" -b --factory-startup --python-exit-code 1 -P tools/build_lighthouse.py | grep -E "Error|EXPORT_OK"
"$BLENDER" -b --factory-startup --python-exit-code 1 -P tools/build_houses.py | grep -E "Error|EXPORT_OK"
"$BLENDER" -b --factory-startup --python-exit-code 1 -P tools/build_backpack.py | grep -E "Error|EXPORT_OK"
"$GODOT" --headless --path game --import > /dev/null
