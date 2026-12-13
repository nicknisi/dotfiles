#!/usr/bin/env bash
# Custom Hex dictation UI routing, waveform rendering and non-interactive window policy.
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
qs=$(command -v qs)
qmlformat=$(command -v qmlformat6 || command -v qmlformat || command -v /usr/lib/qt6/bin/qmlformat)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

"$qmlformat" "$root/DictationOsd.qml" > "$tmp/osd.qml"
policy() { grep -Eq "^[[:space:]]*$1[[:space:]]*\$" "$tmp/osd.qml" || { echo "DictationOsd.qml: missing \`$1\`" >&2; exit 1; }; }
policy 'WlrLayershell\.keyboardFocus: WlrKeyboardFocus\.None'
policy 'exclusionMode: ExclusionMode\.Ignore'
policy 'mask: Region \{\}'
policy 'visible: Dictation\.surface\(Dictation\.phase\(voice\), Prefs\.barMode\) === "osd"'

export HOME="$tmp" XDG_CONFIG_HOME="$tmp/config" XDG_STATE_HOME="$tmp/state"
export XDG_DATA_HOME="$tmp/data" XDG_CACHE_HOME="$tmp/cache" XDG_RUNTIME_DIR="$tmp/runtime"
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software QT_QPA_PLATFORMTHEME=generic
unset DISPLAY WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE
mkdir -p "$tmp/qml" "$tmp/runtime"
chmod 700 "$tmp/runtime"
cp "$root"/*.qml "$root"/*.js "$tmp/qml/"
cp -R "$root/Commons" "$root/Ui" "$root/launcher" "$root/lib" "$root/Kit" "$tmp/qml/"
cp "$root/tests/dictation-osd.qml" "$tmp/qml/shell.qml"
if ! timeout 10 "$qs" --no-color -p "$tmp/qml" > "$tmp/result" 2>&1; then
  tail -30 "$tmp/result"; exit 1
fi
if grep -E 'DICTATION_OSD_FAIL|ERROR|ReferenceError|TypeError|Binding loop' "$tmp/result"; then exit 1; fi
grep DICTATION_OSD_PASS "$tmp/result"
