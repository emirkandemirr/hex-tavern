#!/usr/bin/env bash
# HexTavern CI.  hızlı: bash tools/ci/ci.sh   |   tam (görüntü+performans+denge): bash tools/ci/ci.sh --full
source "$(dirname "$0")/env.sh"; cd "$ROOT"; FULL=0; [ "$1" = "--full" ] && FULL=1
declare -A PID; declare -a ORDER
stage() { local n="$1"; shift; ORDER+=("$n"); ( "$@" >"$LOGS/$n.log" 2>&1 ) & PID[$n]=$!; }
clean() { "$@"; local r=$?; return $r; }
# Projede .blend var: Blender yolu ayarlı değilse Godot başsız modda HİÇBİR dosyayı içe aktarmaz (hata kodu da vermez).
# Yalıtılmış kullanıcı klasöründe editör ayarı bulunmadığı için yolu burada yazıyoruz.
editor_settings() {
  [ -x "$BLENDER" ] || { echo "ERROR: Blender bulunamadı ($BLENDER); BLENDER değişkeniyle yolunu ver"; return 1; }
  local d="$LOGS/ud_import/$CFG" v; v=$("$GODOT" --version | cut -d. -f1,2); mkdir -p "$d"
  printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\nfilesystem/import/blender/blender_path = "%s"\n' "$(cygpath -m "$BLENDER")" >"$d/editor_settings-$v.tres"
}
imp1() {
  T=600 gd import --headless --import 2>&1 | tee "$LOGS/import_son.log"; local r=${PIPESTATUS[0]} o
  # bozuk .wav'da Godot önbellekteki eski çıktıyı bırakıp sonraki koşuda susuyor: eskiyi sil ki düzelene dek kırmızı kalsın
  sed -n "s|.*Can't save empty resource to path 'res://\(\.godot/imported/[^/']*\)'.*|\1|p" "$LOGS/import_son.log" | while read -r o; do rm -f -- "$o"; done
  [ $r = 0 ] || echo "ERROR: içe aktarma süreci kod $r ile bitti"; return $r
}
# Boş .godot ile Godot proje yazı tipini daha içe aktarmadan açmaya çalışır. İlk geçişte yalnız o yazı tipinin
# satırları ayıklanır; gerçekten bozuksa ikinci geçiş ve check_import.mjs yakalar.
first_pass() {
  local font names; font=$(sed -n 's|^theme/custom_font="res://\(.*\)"|\1|p' project.godot)
  names=$(basename "${font:-yok}"; [ -f "$font" ] && sed -n 's|^\[ext_resource.*path="res://\([^"]*\)".*|\1|p' "$font" | xargs -rn1 basename)
  echo "Boş .godot: ilk geçiş"; imp1 >"$LOGS/import_ilk.log" 2>&1; grep -vF "$names" "$LOGS/import_ilk.log"
}
imp() {
  editor_settings || return 1
  [ -n "$(ls .godot/imported 2>/dev/null)" ] || first_pass
  imp1
  # yeni modellerde otomatik LOD kapalı olmalı (low-poly yüzeyleri bozuyor); düzelt ve yeniden içe aktar
  local L; L=$(grep -lE "generate_lods=true" Assets/Models/*.glb.import 2>/dev/null)
  [ -z "$L" ] || { perl -pi -e 's/generate_lods=true/generate_lods=false/;s/force_disable_compression=false/force_disable_compression=true/' $L; imp1; }
  node tools/ci/check_import.mjs
}
scripts() { gd scripts --headless -s res://tools/ci/check_scripts.gd; }
GROUPS_N=3   # testler bu kadar süreçte aynı anda, her biri kendi kullanıcı klasöründe
tests() { gd "tests$1" --headless -s res://tests/run_tests.gd -- grup "$1/$GROUPS_N"; }
# Grupların koştuğu dosya ve test sayısı, klasördekiyle aynı olmalı: hiçbir test sessizce atlanmasın
test_total() {
  local f n want_f want_n; want_f=$(ls tests/test_*.gd | wc -l); want_n=$(cat tests/test_*.gd | grep -c '^func test_')
  read -r f n < <(cat "$LOGS"/tests[0-9]*.log | awk '/^GRUP/{f+=$2; n+=$4} END{print f+0, n+0}')
  echo "$f/$want_f dosya, $n/$want_n test"; [ "$f" = "$want_f" ] && [ "$n" = "$want_n" ]
}
smoke() { gd smoke --headless --quit-after 300; }
assets() { node tools/ci/check_assets.mjs; }
sim() { bash tools/ci/sim.sh; }
shots() { bash tools/ci/shots.sh "$LOGS/shots"; }
echo "CI kayıtları: $LOGS"; FAIL=0
imp >"$LOGS/import.log" 2>&1; r=$?; [ $r = 0 ] && ! grep -qE "^ERROR|SCRIPT ERROR|Parse Error" "$LOGS/import.log" || {
  grep -E "^BOZUK|^ERROR|SCRIPT ERROR|Parse Error" "$LOGS/import.log" | head -40; echo "KALDI import (kod $r)"; exit 1; }
echo "GECTI import  $(grep '^IMPORT' "$LOGS/import.log" | tail -1)"
stage scripts scripts; for i in $(seq $GROUPS_N); do stage "tests$i" tests "$i"; done; stage smoke smoke; stage assets assets
if [ $FULL = 1 ]; then stage shots shots; [ -f tools/ci/sim.sh ] && stage sim sim; fi
for n in "${ORDER[@]}"; do
  wait "${PID[$n]}"; r=$?; L="$LOGS/$n.log"
  [ "$n" != assets ] && grep -qE "SCRIPT ERROR|Parse Error|Failed to load" "$L" && r=1
  if [ $r = 0 ]; then echo "GECTI $n  $(grep -E '^(CHECK|TESTS|ASSETS|PERF|SIM)' "$L" | tail -1)"
  else FAIL=1; echo "KALDI $n (kod $r)"; grep -E "FAIL|HATA|BOZUK|EKSIK|SCRIPT ERROR|ERROR|^(CHECK|TESTS|PERF|SIM)|at:" "$L" | head -15; fi
done
if N=$(test_total); then echo "GECTI test sayısı  $N"; else FAIL=1; echo "KALDI test sayısı  $N"; fi
[ $FAIL = 0 ] && echo "CI YESIL" || echo "CI KIRMIZI"; exit $FAIL
