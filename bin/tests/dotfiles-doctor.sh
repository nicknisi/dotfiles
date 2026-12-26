#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home" PATH="$tmp/bin:$PATH" GIT_CONFIG_NOSYSTEM=1
repo="$tmp/repo"
mkdir -p "$tmp/bin" "$repo/bin" "$repo/home/.pi/agent" "$repo/config/omniwm/shell/themes" "$repo/config/rex" "$HOME/.config"
cp "$root/bin/"{dotfiles-doctor,pi-doctor} "$repo/bin/"
echo '{"extensions":["-builtin:tool-search"]}' >"$repo/home/.pi/agent/settings.json"
echo custom >"$repo/config/omniwm/shell/themes/dotfiles.luau"
echo local >"$repo/config/rex/init.lua"
ln -s "$repo/home/.pi" "$HOME/.pi"
ln -s "$repo/config/omniwm" "$repo/config/rex" "$HOME/.config/"
git init -q "$repo"
git -C "$repo" config filter.pi-settings.clean "jq 'del(.lastChangelogVersion, .extensionChangelogVersions)'"
cat >"$tmp/bin/fake" <<'SH'
#!/bin/sh
case ${0##*/} in
  uname) echo "$OS" ;;
  getent) echo 'vscode:x:1000:1000::/home/vscode:/usr/bin/zsh' ;;
  launchctl) test "$1" = print && echo 'state = running' ;;
  rex)
    echo "$*" >>"$HOME/rex-log"
    test -z "${REX_SERVER:-}${REX_BLOCK:-}" && test "$*" = '--autostart=false keymap --json' || exit 1
    test -z "${STOPPED:-}" || exit 1
    printf '{"config":{"path":"%s/.config/rex/init.lua","exists":true}}' "$HOME" ;;
  systemctl) echo "$*" >>"$HOME/log"; test "$2" != is-active ;;
esac
SH
chmod +x "$tmp/bin/fake"
for tool in uname getent launchctl rex systemctl pacman Hyprland uwsm qs hypridle hyprlock; do ln -s fake "$tmp/bin/$tool"; done

doctor="$repo/bin/dotfiles-doctor"
export OS=Darwin MISE_ENV='' REX_SERVER=remote REX_BLOCK=other
"$doctor" >"$tmp/report"
if grep -q SKIP "$tmp/report"; then exit 1; fi
STOPPED=yes "$doctor" >"$tmp/report"
grep -q 'SKIP.*Rex' "$tmp/report"
[[ $(<"$HOME/rex-log") == "$(printf '%s\n' '--autostart=false keymap --json' '--autostart=false keymap --json')" ]]
export OS=Linux WAYLAND_DISPLAY=wayland-1
MISE_ENV=devcontainer "$doctor"
[[ ! -e $HOME/log ]]
WAYLAND_DISPLAY='' "$doctor" >"$tmp/report"
grep -q 'SKIP.*Wayland' "$tmp/report"
mkdir -p "$HOME/Developer/riker-live"
rm "$HOME/.pi"
if "$doctor" >"$tmp/report"; then exit 1; fi
grep -q 'FAIL.*\.pi should link' "$tmp/report"
grep -q 'FAIL.*Riker live' "$tmp/report"
grep -q 'FAIL.*Quickshell not running' "$tmp/report"
[[ ! -e $HOME/.pi && $(<"$HOME/.config/omniwm/shell/themes/dotfiles.luau") == custom ]]
echo DOCTOR_PASS
