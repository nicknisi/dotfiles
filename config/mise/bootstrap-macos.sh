#!/bin/sh
# Build the calendar and Blood helpers and run the OmniWM producers as login agents.
set -eu

repo=$1
mkdir -p "$HOME/Library/LaunchAgents" "$HOME/.local/bin"
cal="$repo/config/omniwm/calendar" calbin="$HOME/.local/bin/omniwm-calendar"
if [ ! -x "$calbin" ] || [ "$cal/main.swift" -nt "$calbin" ] || [ "$cal/Info.plist" -nt "$calbin" ]; then
  swiftc -O "$cal/main.swift" -o "$calbin" -Xlinker -sectcreate -Xlinker __TEXT -Xlinker __info_plist -Xlinker "$cal/Info.plist"
  launchctl kickstart -k "gui/$(id -u)/com.nicknisi.omniwm-calendar" 2>/dev/null || true
fi
if command -v blood >/dev/null 2>&1 || [ -x "$HOME/.blood/bin/blood" ]; then
  built=$(sh "$repo/tools/build.sh")
  if [ -n "$built" ]; then
    printf '%s\n' "$built"
    for name in omniwm-monitors omniwm-agents; do
      case "$built" in
        *"/$name"*) launchctl kickstart -k "gui/$(id -u)/com.nicknisi.$name" 2>/dev/null || true ;;
      esac
    done
  fi
else
  echo "bootstrap-macos.sh: blood compiler not found; skipping tools/ build" >&2
fi
for name in omniwm-monitors omniwm-agents omniwm-calendar; do
  program="$HOME/.local/bin/$name"
  label=com.nicknisi.$name
  plist="$HOME/Library/LaunchAgents/$label.plist"
  cat >"$plist.new" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$label</string>
  <key>ProgramArguments</key>
  <array><string>$program</string><string>--watch</string></array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><dict><key>SuccessfulExit</key><false/></dict>
  <key>ThrottleInterval</key><integer>30</integer>
  <key>StandardErrorPath</key><string>/tmp/$label.log</string>
</dict>
</plist>
EOF
  if ! cmp -s "$plist.new" "$plist"; then
    mv "$plist.new" "$plist"
    launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true
    launchctl bootstrap "gui/$(id -u)" "$plist"
  else
    rm "$plist.new"
  fi
done
