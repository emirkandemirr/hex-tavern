#!/usr/bin/env bash
# Pencereyi İKİNCİ ekranda açar (kullanıcı kuralı), görüntüleri verilen klasöre yazar.
source "$(dirname "$0")/env.sh"; OUT="${1:-$LOGS/shots}"; mkdir -p "$OUT"
gd shots --screen 1 --resolution 1920x1080 -s res://tools/ci/shots.gd -- "$(cygpath -m "$OUT")" 2>&1 | grep -E "^PERF|SCRIPT ERROR|^ERROR|at:" ; r=${PIPESTATUS[0]}
echo "SHOTS $OUT"; exit $r
