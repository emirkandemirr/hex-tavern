# Ortak ayarlar. Godot testleri YALITILMIŞ kullanıcı klasöründe koşar: gerçek kayda dokunmaz.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -W 2>/dev/null || pwd)"
GODOT="${GODOT:-/c/Users/User/OneDrive/Desktop/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64.exe}"
BLENDER="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.2/blender.exe}"
LOGS="${LOGS:-$(cygpath -m "${TMPDIR:-/tmp}")/hextavern-ci/$$}"
mkdir -p "$LOGS"
# Denemeler sessiz koşar (kullanıcı isteği): --audio-driver Dummy
# Her çağrı kendi kullanıcı klasörünü alır; koşular birbirinin kaydını görmez.
gd() { local n="$1"; shift; mkdir -p "$LOGS/ud_$n"; APPDATA="$(cygpath -w "$LOGS/ud_$n")" timeout "${T:-90}" "$GODOT" --audio-driver Dummy --path "$ROOT" "$@"; }
