#!/usr/bin/env bash
# Tanıtım videosu: sahneleri oyundan çeker, birleştirir, müziği altına koyar.
#   cek.sh <şehir kaydı klasörü> <çalışma klasörü> <çıktı.mp4> [yalnız çekilecek sahneler... | kurgu]
# Kayıt klasöründe economy_save_v1.json (şehir aşaması, bütün dostluklar) olmalı; kaynak kayıt değişmez. ffmpeg ister.
cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 2
source tools/ci/env.sh
export HT_KAYIT="$1" T=400
WORK="$2"; OUT="$3"; shift 3
ALL=(kucuk tarla servis salon sehir mevsim savas sofra son)
SHOTS=("$@"); [ $# -gt 0 ] || SHOTS=("${ALL[@]}")
[ "${SHOTS[0]}" != kurgu ] || SHOTS=()      # yalnız birleştir
mkdir -p "$WORK"
[ ! -e override.cfg ] || { echo "override.cfg zaten var, durdum"; exit 2; }
trap 'rm -f override.cfg' EXIT      # film yazıcısı pencere boyunu ve kaliteyi buradan okur
printf '[display]\nwindow/size/window_width_override=1920\nwindow/size/window_height_override=1080\n\n[editor]\nmovie_writer/video_quality=0.95\n' > override.cfg
film() { HT_SAHNE=$1 gd "f_$1" --screen "${EKRAN:-0}" --write-movie "$WORK/$1.avi" --fixed-fps 60 -s res://art-src/tanitim/cekim.gd > "$WORK/$1.txt" 2>&1; }
for s in "${SHOTS[@]}"; do while [ "$(jobs -rp | wc -l)" -ge 3 ]; do sleep 0.3; done; film "$s" & done; wait
! grep -E "SCRIPT ERROR|Parse Error" "$WORK"/*.txt || exit 1
in=(); f=""; j=""; n=0; total=0; night=0
for s in "${ALL[@]}"; do
  a=$(awk '/^KES bas/{print $3}' "$WORK/$s.txt"); b=$(awk '/^KES son/{print $3}' "$WORK/$s.txt")
  a=$((a + 1))
  [ "$s" != savas ] || night=$total      # akşam katmanı savaştan sonra
  in+=(-i "$WORK/$s.avi")
  f+="[$n:v]trim=start_frame=$a:end_frame=$b,setpts=PTS-STARTPTS,format=yuv420p[v$n];[$n:a]atrim=start_sample=$((a * 800)):end_sample=$((b * 800)),asetpts=PTS-STARTPTS,afade=t=in:d=0.12,afade=t=out:st=$(awk "BEGIN{print ($b-$a)/60-0.2}"):d=0.2[a$n];"
  j+="[v$n][a$n]"; n=$((n + 1)); total=$((total + b - a))
done
len=$(awk "BEGIN{print $total/60}"); dusk=$(awk "BEGIN{print $night/60}")
echo "SURE $len sn, akşam katmanı $dusk"
M=Assets/Audio/Music
f+="${j}concat=n=$n:v=1:a=1[v][fx];[fx]volume=${SES:-2.2},alimiter=limit=0.3:attack=2:release=80:level=false,asplit[fx1][key];"
f+="[$n:a]atrim=0:$len[m1];[$((n + 1)):a]atrim=0:$len,volume='0.15+0.85*min(1,max(0,(t-$dusk)/3))':eval=frame[m2];"
f+="[m1][m2]amix=2:normalize=0,volume=${MUZIK:-0.62},afade=t=in:d=0.6,afade=t=out:st=$(awk "BEGIN{print $len-2.2}"):d=2.2[mm];"
f+="[mm][key]sidechaincompress=threshold=0.05:ratio=3:attack=15:release=350[duck];[duck][fx1]amix=2:normalize=0,loudnorm=I=-15:TP=-1.5:LRA=11,aresample=48000[a]"
ffmpeg -v error -y "${in[@]}" -i $M/gunduz.wav -i $M/aksam.wav -filter_complex "$f" -map "[v]" -map "[a]" -c:v libx264 -crf 20 -preset medium -pix_fmt yuv420p -r 60 -c:a aac -b:a 192k -movflags +faststart "$OUT"
