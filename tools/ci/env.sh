# Ortak ayarlar. Godot testleri YALITILMIŞ kullanıcı klasöründe koşar: gerçek kayda dokunmaz.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -W 2>/dev/null || pwd)"
CFG=Godot      # yalıtılmış kullanıcı klasörünün içinde Godot'nun ayar klasörü
if [ "$(uname)" = Darwin ]; then      # Mac: brew install bash coreutils node (sistemin bash'i 3.2, declare -A bilmez)
  [ "${BASH_VERSINFO[0]}" -ge 4 ] || { echo "Yeni bash gerekli: brew install bash coreutils node"; exit 2; }
  GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
  BLENDER="${BLENDER:-/Applications/Blender.app/Contents/MacOS/Blender}"
  CFG="Library/Application Support/Godot"
  cygpath() { echo "${!#}"; }
  command -v timeout >/dev/null || timeout() { gtimeout "$@"; }
fi
GODOT="${GODOT:-/c/Users/User/OneDrive/Desktop/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64.exe}"
BLENDER="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.2/blender.exe}"
LOGS="${LOGS:-$(cygpath -m "${TMPDIR:-/tmp}")/hextavern-ci/$$}"
mkdir -p "$LOGS"
# Denemeler sessiz koşar (kullanıcı isteği): --audio-driver Dummy
# Her çağrı kendi kullanıcı klasörünü alır; koşular birbirinin kaydını görmez.
# Windows APPDATA'ya, Mac HOME'a bakar
if [ "$(uname)" = Darwin ]; then own() { local d="$1"; shift; HOME="$d" "$@"; }; else own() { local d="$1"; shift; APPDATA="$(cygpath -w "$d")" "$@"; }; fi
gd() { local n="$1"; shift; mkdir -p "$LOGS/ud_$n"; own "$LOGS/ud_$n" timeout "${T:-90}" "$GODOT" --audio-driver Dummy --path "$ROOT" "$@"; }
