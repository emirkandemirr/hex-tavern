#!/usr/bin/env bash
# Denge botu: üç profili aynı anda, penceresiz ve sabit tohumla oynatır.   bash tools/ci/sim.sh [hafta] [tohum] [bugday]
source "$(dirname "$0")/env.sh"; W="${1:-16}"; SD="${2:-20}"; T="${T:-120}"; R=0; PR="${PROFIL:-usta acemi yigan}"; declare -A P; SUM=""
for k in $PR; do gd "sim_$k" --headless --fixed-fps "${FPS:-60}" -s res://tools/ci/sim.gd -- $k $W $SD $3 >"$LOGS/sim_$k.log" 2>&1 & P[$k]=$!; done
for k in $PR; do
  L="$LOGS/sim_$k.log"; wait "${P[$k]}"; r=$?
  grep -E "^$k |^FAIL|^HATA|^  " "$L"; grep -A2 -E "SCRIPT ERROR|Parse Error" "$L" | head -15
  grep -qE "SCRIPT ERROR|Parse Error" "$L" && r=1
  S=$(grep '^SONUC' "$L"); [ -z "$S" ] && { echo "FAIL $k: sonuç yok (kod $r)"; r=1; }
  [ $r = 0 ] || R=1; SUM="$SUM${SUM:+ | }${S#SONUC }"
done
echo "SIM $SUM"; exit $R
