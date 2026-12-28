#!/usr/bin/env bash
# Exercise the real post-packages hook without touching host packages or services.
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/config"
awk '/^\[bootstrap.hooks.post-packages\]/{copy=1; print; next} /^\[/{copy=0} copy' \
  "$root/config/mise/config.toml" >"$tmp/config/config.toml"
cat >"$tmp/bin/fake" <<'SH'
#!/bin/sh
case ${0##*/} in
  uname) echo "$OS"; exit ;;
  swiftc) touch "$4"; chmod +x "$4" ;;
  blood)
    out=""
    prev=""
    for a in "$@"; do
      if [ "$prev" = "-o" ]; then out=$a; fi
      prev=$a
    done
    [ -n "$out" ] && { touch "$out"; chmod +x "$out"; }
    ;;
  pacman) exit 1 ;;
esac
echo "${0##*/} $*" >>"$HOME/log"
SH
chmod +x "$tmp/bin/fake"
for name in uname swiftc blood launchctl pacman yay systemctl; do ln -s fake "$tmp/bin/$name"; done
apply() {
  mkdir -p "$tmp/$1"
  env -i HOME="$tmp/$1" PATH="$tmp/bin:$PATH" MISE_OFFLINE=1 DOTFILES_DIR="$root" \
    MISE_GLOBAL_CONFIG_FILE="$tmp/config/config.toml" MISE_ENV="${3:-}" OS="$2" \
    mise -C "$tmp/$1" bootstrap --only packages --yes
}

apply mac Darwin
apply mac Darwin
[[ $(grep -c '^launchctl bootstrap' "$tmp/mac/log") == 3 ]]
[[ $(grep -c '^swiftc ' "$tmp/mac/log") == 1 ]]
[[ $(grep -c '^blood build ' "$tmp/mac/log") == 5 ]]
grep -Fq "$tmp/mac/.local/bin/omniwm-monitors" "$tmp/mac/Library/LaunchAgents/com.nicknisi.omniwm-monitors.plist"
grep -Fq "$tmp/mac/.local/bin/omniwm-agents" "$tmp/mac/Library/LaunchAgents/com.nicknisi.omniwm-agents.plist"
apply arch Linux
[[ $(grep -c '^blood build ' "$tmp/arch/log") == 5 ]]
grep -q '^yay -S --needed --noconfirm hex-bin yaru-icon-theme bibata-cursor-theme-bin' "$tmp/arch/log"
grep -q '^systemctl --user enable quickshell.service' "$tmp/arch/log"
grep -q '^After=quickshell.service' "$tmp/arch/.config/systemd/user/app-1password@autostart.service.d/tray.conf"
apply ubuntu Linux devcontainer
[[ ! -e "$tmp/ubuntu/log" && ! -e "$tmp/ubuntu/.config/systemd" ]]
echo BOOTSTRAP_PASS
