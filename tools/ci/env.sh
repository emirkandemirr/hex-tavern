# Ortak ayarlar. Godot testleri YALITILMIŞ kullanıcı klasöründe koşar: gerçek kayda dokunmaz.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -W 2>/dev/null || pwd)"
CFG=Godot      # yalıtılmış kullanıcı klasörünün içinde Godot'nun ayar klasörü
if [ "$(uname)" = Darwin ]; then      # Mac: brew install bash coreutils node (sistemin bash'i 3.2, declare -A bilmez)
  if [ "${BASH_VERSINFO[0]}" -lt 4 ]; then      # PATH'te sistemin bash'i önde olabilir (git kancası gibi): yenisiyle baştan başlat
    for b in /opt/homebrew/bin/bash /usr/local/bin/bash; do [ -x "$b" ] && exec "$b" "$0" "$@"; done
    echo "Yeni bash gerekli: brew install bash coreutils node"; exit 2
  fi
  # yanında eski bir Godot.app durabilir: önce adında sürüm yazan
  [ -n "$GODOT" ] || { GODOT=/Applications/Godot-4.8.app/Contents/MacOS/Godot; [ -x "$GODOT" ] || GODOT=/Applications/Godot.app/Contents/MacOS/Godot; }
  BLENDER="${BLENDER:-/Applications/Blender.app/Contents/MacOS/Blender}"
  CFG="Library/Application Support/Godot"
  cygpath() { echo "${!#}"; }
  command -v timeout >/dev/null || timeout() { gtimeout "$@"; }
  wc() { command wc "$@" | tr -d ' '; }      # Mac'in wc'si sayının başına boşluk koyar
fi
GODOT="${GODOT:-/c/Users/User/OneDrive/Desktop/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64.exe}"
BLENDER="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.2/blender.exe}"
LOGS="${LOGS:-$(cygpath -m "${TMPDIR:-/tmp}")/hextavern-ci/$$}"
mkdir -p "$LOGS"
[ "$(uname)" != Darwin ] || LOGS="$(cd "$LOGS" && pwd -P)"      # /var bir kısayol: Godot gerçek yol verilmezse user:// içinde klasör açamıyor
# Denemeler sessiz koşar (kullanıcı isteği): --audio-driver Dummy
# Her çağrı kendi kullanıcı klasörünü alır; koşular birbirinin kaydını görmez.
# Windows APPDATA'ya, Mac HOME'a bakar
if [ "$(uname)" = Darwin ]; then own() { local d="$1"; shift; HOME="$d" "$@"; }; else own() { local d="$1"; shift; APPDATA="$(cygpath -w "$d")" "$@"; }; fi
gd() { local n="$1"; shift; mkdir -p "$LOGS/ud_$n"; own "$LOGS/ud_$n" timeout "${T:-90}" "$GODOT" --audio-driver Dummy --path "$ROOT" "$@"; }
