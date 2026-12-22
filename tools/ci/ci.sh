#!/usr/bin/env bash
# HexTavern CI.  hızlı: bash tools/ci/ci.sh   |   tam (görüntü+performans+denge): bash tools/ci/ci.sh --full
source "$(dirname "$0")/env.sh"; cd "$ROOT"; FULL=0; [ "$1" = "--full" ] && FULL=1
declare -A PID; declare -a ORDER
stage() { local n="$1"; shift; ORDER+=("$n"); ( "$@" >"$LOGS/$n.log" 2>&1 ) & PID[$n]=$!; }
clean() { "$@"; local r=$?; return $r; }
imp() { gd import --headless --import --quit
  # yeni modellerde otomatik LOD kapalı olmalı (low-poly yüzeyleri bozuyor); düzelt ve yeniden içe aktar
  local L; L=$(grep -lE "generate_lods=true" Assets/Models/*.glb.import 2>/dev/null); [ -z "$L" ] && return 0
  sed -i 's/generate_lods=true/generate_lods=false/;s/force_disable_compression=false/force_disable_compression=true/' $L; gd import --headless --import --quit; }
scripts() { gd scripts --headless -s res://tools/ci/check_scripts.gd; }
tests() { gd tests --headless -s res://tests/run_tests.gd; }
smoke() { gd smoke --headless --quit-after 300; }
assets() { node tools/ci/check_assets.mjs; }
sim() { bash tools/ci/sim.sh; }
shots() { bash tools/ci/shots.sh "$LOGS/shots"; }
echo "CI kayıtları: $LOGS"; FAIL=0
imp >"$LOGS/import.log" 2>&1; grep -E "^ERROR|SCRIPT ERROR|Parse Error" "$LOGS/import.log" && { echo "KALDI import"; exit 1; }
stage scripts scripts; stage tests tests; stage smoke smoke; stage assets assets
if [ $FULL = 1 ]; then stage shots shots; [ -f tools/ci/sim.sh ] && stage sim sim; fi
for n in "${ORDER[@]}"; do
  wait "${PID[$n]}"; r=$?; L="$LOGS/$n.log"
  [ "$n" != assets ] && grep -qE "SCRIPT ERROR|Parse Error|Failed to load" "$L" && r=1
  if [ $r = 0 ]; then echo "GECTI $n  $(grep -E '^(CHECK|TESTS|ASSETS|PERF|SIM)' "$L" | tail -1)"
  else FAIL=1; echo "KALDI $n (kod $r)"; grep -E "FAIL|HATA|BOZUK|EKSIK|SCRIPT ERROR|ERROR|^(CHECK|TESTS|PERF|SIM)|at:" "$L" | head -15; fi
done
[ $FAIL = 0 ] && echo "CI YESIL" || echo "CI KIRMIZI"; exit $FAIL
