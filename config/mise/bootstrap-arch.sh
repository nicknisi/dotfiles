#!/bin/sh
# Install missing AUR packages and keep generated service links outside the repo.
set -eu

repo=$(cd -- "$(dirname -- "$0")/../.." && pwd)
if command -v blood >/dev/null 2>&1 || [ -x "$HOME/.blood/bin/blood" ]; then
  sh "$repo/tools/build.sh"
fi

aur_missing=""
for pkg in hex-bin yaru-icon-theme bibata-cursor-theme-bin; do
  pacman -Q "$pkg" >/dev/null 2>&1 || aur_missing="$aur_missing $pkg"
done
if [ -n "$aur_missing" ]; then
  aur_helper="$(command -v yay || command -v paru || true)"
  [ -n "$aur_helper" ] || { echo "install yay or paru to bootstrap:$aur_missing" >&2; exit 1; }
  # shellcheck disable=SC2086
  "$aur_helper" -S --needed --noconfirm $aur_missing
fi

command -v systemctl >/dev/null 2>&1 || exit 0
unit_dir="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
mkdir -p "$unit_dir"
cat >"$unit_dir/quickshell.service" <<'EOF'
[Unit]
Description=Quickshell: status bar, notification daemon and OSD
Documentation=https://quickshell.outfoxxed.me/
PartOf=graphical-session.target
After=graphical-session.target
ConditionEnvironment=WAYLAND_DISPLAY

[Service]
Type=simple
ExecStart=/usr/bin/qs
Slice=session.slice
Restart=on-failure
RestartSec=1s

[Install]
WantedBy=graphical-session.target
EOF
# Chromium-based apps (1Password, and Slack, Discord and Spotify if they
# autostart) probe org.kde.StatusNotifierWatcher once at startup and drop
# their tray icon for good when nobody owns it yet. Quickshell owns it
# once its bar is up, so autostarted 1Password waits for that first.
mkdir -p "$unit_dir/app-1password@autostart.service.d"
cat >"$unit_dir/app-1password@autostart.service.d/tray.conf" <<'EOF'
[Unit]
After=quickshell.service

[Service]
ExecStartPre=/bin/sh -c 'for i in $(seq 1 50); do busctl --user status org.kde.StatusNotifierWatcher >/dev/null 2>&1 && exit 0; sleep 0.2; done; exit 0'
EOF
systemctl --user daemon-reload
systemctl --user enable quickshell.service hypridle.service hyprsunset.service \
  hyprpolkitagent.service batsignal.service wireplumber.service \
  pipewire.socket pipewire-pulse.socket
