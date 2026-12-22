#!/usr/bin/env bash
# Procura z-fighting e frestas de quina em todos os modelos do jogo. Rode da raiz do projeto, depois do build.
# Um modelo so: bash tools/check_models.sh lighthouse
set -u
BLENDER="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
declare -A FLAGS=(
  [boat]=""
  [town]=""
  [fishing]="--variants peixe_"
  [lighthouse]="--apart int_"
  [market]="--variants banca_gelo,banca_peixaria,banca_seca"
  [menu]="--apart letra_"
  [shore]=""
  [backpack]=""
  [houses]="--apart marina_int_ --apart jonah_int_ --apart rook_int_ --apart barlow_int_ --apart cecily_int_ --apart cecily_sotao_ --apart jonah --apart rook --apart barlow --apart cecily"
)
bad=0
for m in ${@:-boat town fishing lighthouse market menu shore houses backpack}; do
  out=$("$BLENDER" -b --factory-startup -P tools/check_model.py -- "game/assets/$m.glb" ${FLAGS[$m]} 2>&1)
  echo "$out" | grep -E "^(ZFIGHT|FRESTA|CHECK )|Error"
  echo "$out" | grep -q "^CHECK_TOTAL 0$" || bad=1
done
exit $bad
