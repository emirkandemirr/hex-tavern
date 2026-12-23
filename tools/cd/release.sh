#!/usr/bin/env bash
# Sürüm hattı: tam CI -> paket -> paketi açılış testi -> git etiketi.  bash tools/cd/release.sh 0.2.0 "not"
source "$(dirname "$0")/../ci/env.sh"; cd "$ROOT"; V="$1"; [ -z "$V" ] && { echo "sürüm no gerekli"; exit 2; }
[ -n "$(git status --porcelain)" ] && { echo "Kaydedilmemiş değişiklik var, önce commit"; exit 1; }
bash tools/ci/ci.sh --full || { echo "CI kırmızı: sürüm çıkmadı"; exit 1; }
D="${BUILDS:-$HOME/HexTavern-Builds}/v$V"; mkdir -p "$D"; W="$(cygpath -m "$D")"
if [ -d "$(cygpath "$APPDATA")/Godot/export_templates/4.8.stable" ]; then
  timeout 200 "$GODOT" --headless --path "$ROOT" --export-release Windows "$W/HexTavern.exe" >"$D/export.log" 2>&1; F="$D/HexTavern.exe"; RUN=("$F")
else   # dışa aktarma şablonu kurulu değil: oyun paketi + bilgisayardaki Godot ile çalıştıran kısayol
  timeout 200 "$GODOT" --headless --path "$ROOT" --export-pack Windows "$W/HexTavern.pck" >"$D/export.log" 2>&1; F="$D/HexTavern.pck"; RUN=("$GODOT" --main-pack "$W/HexTavern.pck")
  printf '@echo off\r\nstart "" "%s" --main-pack "%%~dp0HexTavern.pck" --screen 1\r\n' "$(cygpath -w "$GODOT")" >"$D/Oyna.bat"
  [ "$(uname)" = Darwin ] && { printf '#!/bin/bash\n"%s" --main-pack "$(dirname "$0")/HexTavern.pck"\n' "$GODOT" >"$D/Oyna.command"; chmod +x "$D/Oyna.command"; rm -f "$D/Oyna.bat"; }
fi
[ -s "$F" ] || { echo "paket oluşmadı"; tail -5 "$D/export.log"; exit 1; }
mkdir -p "$LOGS/ud_pkg"; (cd "$D" && own "$LOGS/ud_pkg" timeout 60 "${RUN[@]}" --headless --quit-after 200) >"$D/acilis.log" 2>&1; r=$?
if [ $r != 0 ] || grep -qE "SCRIPT ERROR|Failed to load|Parse Error" "$D/acilis.log"; then echo "paket açılış testi KALDI ($r)"; grep -E "ERROR" "$D/acilis.log" | head; exit 1; fi
git tag -a "v$V" -m "${2:-v$V}" && echo "SÜRÜM v$V hazır: $W ($(du -h "$F" | cut -f1))"
