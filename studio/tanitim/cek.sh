#!/usr/bin/env bash
# cek.sh klip...   : klipleri iki iki kaydeder
S="C:/Users/User/AppData/Local/Temp/claude/11fefaee9e3d97f5/28c5091d-2daf-419f-8f22-b222233bbbda/scratchpad/tr"
source "$S/proj/tools/ci/env.sh"; ROOT="$S/proj"
one() { mkdir -p "$S/k/$1"; rm -f "$S/k/$1"/k*; T=280 gd "tr_$1" --screen 1 --resolution 1920x1080 --fixed-fps 60 --write-movie "$S/k/$1/k.png" -s res://tanitim.gd -- $1 >"$S/k/$1.log" 2>&1; grep -E "^KLIP|SCRIPT ERROR|Parse Error|^ERROR|at: |NIYET|ZAR" "$S/k/$1.log" | head -12; }
while [ $# -gt 0 ]; do one $1 & [ -n "$2" ] && one $2 & [ -n "$3" ] && one $3 & wait; shift; shift; shift; done
