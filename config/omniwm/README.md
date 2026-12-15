# OmniWM

OmniWM 0.9.5 (build 91, IPC 25). `settings.luau` is the live settings file,
including shortcuts, app rules, workspaces and monitor overrides. Settings
edits write back to it. `schemaVersion = 5` belonged to the legacy TOML
importer, not the Luau table. Don't keep a second settings file.

In [this build's importer](https://github.com/OmniNull/OmniWM/blob/ecc0cf6defba0c9b7140f6967ea82deefc6a2e9c/Sources/OmniWM/Core/Config/TOMLImport/TOMLImportLaunch.swift#L94-L113),
OmniWM reads TOML only when the destination Luau file is absent. It leaves
the old file behind. [SettingsFilePersistence](https://github.com/OmniNull/OmniWM/blob/ecc0cf6defba0c9b7140f6967ea82deefc6a2e9c/Sources/OmniWM/Core/Config/SettingsFilePersistence.swift#L474-L485)
saves Luau. Back up both files on older machines and compare any settings
written to TOML after migration, especially display UUIDs, before retiring it.

## Bar and island

`bin/bar` lists the looks. Use `bar bridge`, `bar next` or `bar prev`;
`crew` maps to the `wayline` profile. OmniWM writes the active profile and
personal overrides to `shell/shell.luau`. Look-specific code lives in
`shell/<profile>/`; the six local widgets and their helpers live in
`shell/widgets/` and `shell/lib/`. Don't patch the app-managed `shell/default/`
or its declarations. `bin/theme` renders the current pack into the ignored
`shell/themes/dotfiles.luau`; `wallpaper` is built into OmniWM.

Keep `windowLevel = "status"` on the eight full-width overlapping bars.
At `normal`, a revealed macOS menu bar can cover the widgets even with
menu auto-hide enabled. Check `shell/shell.luau` for personal overrides
if this returns. Use the Apple and App Menu widgets to reach native menus.

`omniwm-agents` and `omniwm-calendar` push JSON into in-memory shell vars.
A missing or invalid feed, or no update for 120s (agents) or 300s (meetings),
shows an unknown crew count or falls back to the native calendar. The next
valid push restores the data. The island uses the same agent snapshot and
shows the current theme's tagline. The producers run as LaunchAgents installed
by `mise bootstrap`.

For a triangle, query **both** profile problems and per-widget state. An
empty problems list can still mean a failed widget or a bundled fallback:

```sh
ctl=/Applications/OmniWM.app/Contents/MacOS/omniwmctl
"$ctl" version
"$ctl" query shell-widgets | jq '.result.payload | {profile, problems, bad: [.widgets[] | select(.error or .state != "loaded")]}'
python3 config/omniwm/check.py --live
```

In 0.9.5 the old `omniwm.l10n` function is gone. It broke the custom bell
during render, the status widget when opening Wi-Fi, and calendar and other
panels on demand. Use strings and Luau `string.format` (`%d`, not `%lld`).
Test popouts as well as the initial render after an upgrade.

## Workspaces

Like Hyprland and AeroSpace, there are two sets: nine plain numbered workspaces
and eight lettered ones. OmniWM workspace IDs must be positive integers, so the
lettered workspaces are numbers 11–18 with a letter display name.

| Number | Label / Option key | Purpose | Layout |
| --- | --- | --- | --- |
| 1–9 | 1–9 | General purpose, no app rules | Dwindle |
| 11 | A | AI | Dwindle |
| 12 | C | Chat: Discord, Messages | Dwindle |
| 13 | D | Development: Ghostty, WezTerm, VS Code | Dwindle |
| 14 | N | Notes / spare | Dwindle |
| 15 | S | Productivity: Slack, Obsidian, Notion, calendar, mail, Linear | Dwindle |
| 16 | W | Web: Brave Origin, Helium, Safari, Chrome | Dwindle |
| 17 | X | OmniFocus | Dwindle |
| 18 | Z | Zoom | Dwindle |

Option + digit or letter switches; add Shift to send the focused window without
following. All are fixed workspace targets that survive monitor reassignment;
OmniWM's per-monitor slot actions are left unassigned. Hotkey IDs are zero-based
(`switchWorkspace.10` is workspace 11); IDs above `.8` need OmniWM 0.7.4+.

B→W and P→S duplicate aliases are omitted because each OmniWM action takes one
binding. N stays unassigned to apps, as in Hyprland: Obsidian goes to S, not N.

## Window keys

All use **Option** in place of Super, leaving Command shortcuts to macOS apps.

| Keys | Action |
| --- | --- |
| Option + H/J/K/L | Focus left/down/up/right |
| Option + Shift + H/J/K/L | Move (Dwindle joins/extracts groups; Niri moves across/within columns) |
| Option + Shift + −/= | Shrink/grow focused window, Dwindle only |
| Option + −/= | Shrink/grow column width, Niri only |
| Control + Option + Shift + −/= | Shrink/grow window height, Niri only |
| Option + F | Fill workspace, retaining outer gaps |
| Option + Shift + F | macOS native fullscreen (creates a macOS Space) |
| Option + Shift + Space | Toggle floating |
| Option + Q | Close focused window, not quit the app |
| Option + / | Toggle split, Dwindle only |
| Option + , | Toggle tabbed column, Niri only |
| Control + Option + L | Toggle Dwindle / Niri on current workspace |
| Option + Tab | Focus previous window (not Hyprland's thumbnail switcher) |
| Option + Shift + Tab | Overview |
| Control + Option + Tab | Previous workspace |
| Control + Option + Shift + H/J/K/L | Move the current workspace and all its windows to the monitor left/below/above/right (use J/K when displays are stacked vertically) |
| Option + M / Option + Shift + M | Toggle / assign scratchpad 1 (Comms) |
| Control + Command + Tab / grave | Next / last monitor |
| Option + grave | Built-in Quake terminal: bottom, 80% wide, 65% high |

Dwindle groups use J/K to change tabs; Shift+H/J/K/L joins or extracts a tab.
There is no direct Hyprland group-toggle equivalent. Dwindle smart resize uses
OmniWM's step size, not Hyprland's 100px helper.

Three-finger horizontal swipes switch workspaces; four-finger swipes scroll Niri.
Disable conflicting macOS gestures in System Settings → Trackpad → More Gestures
if macOS intercepts them. This config does not change system preferences.

## Differences and setup

- OmniWM app rules assign the **first tracked window** of an app; subsequent
  windows open on the workspace active at creation. Existing windows are not
  forcibly moved when the config reloads. This differs from Hyprland's routing
  of every new window.
- Quake is OmniWM's embedded terminal, not a Ghostty application window.
- No shell-command hotkeys: Option+Return (Ghostty), Option+Shift+Return (browser),
  theme cycling, lock, and capture shortcuts are not ported. Use existing macOS
  or Raycast shortcuts instead. Command+Space remains untouched.
- Clipboard history is enabled. No global keyboard remapping is enabled.
- Borders are 2pt. The global gaps are 8pt inside, 12pt left/right/top and
  4pt below. The eight looks use a 40pt full-width workspace bar split
  around the notch, with the island centered on displays without a notch.
- `bin/omniwm-monitors` watches display and workspace-bar events. It uses
  OmniWM's UUID, not a name or a match between two coordinate systems. New
  displays get a single-window fit of about 5/6 by 80% (nearest 10pt).
  Existing fits and disconnected displays stay untouched. Connected top
  gaps track the menu height plus 12pt with the native bar, plus 50pt
  otherwise. A new gap matching the global top needs no override.
- Run `bin/omniwm-monitors --dry-run` to preview. The script and checker
  share a non-executing reader for OmniWM's generated literal settings
  table. Computed Luau settings are not supported by these tools. The
  watcher refuses to edit unfamiliar syntax. It patches only the relevant
  entries and replaces the resolved target atomically. After updating the
  script restart the existing watcher with
  `launchctl kickstart -k gui/$(id -u)/com.nicknisi.omniwm-monitors`.
  See `/tmp/com.nicknisi.omniwm-monitors.log` for errors.
- Don't run AeroSpace alongside OmniWM. SketchyBar supports both WMs; with IPC
  enabled, start `sketchybar` to use its workspace pills and custom widgets (see
  `../sketchybar/README.md`). Disable the native workspace bar separately if desired.
  An existing `borders` process can draw an extra border. Neither service is stopped
  or changed by installing this config.

Install through the repository's normal symlink mechanism after backing up any
existing `~/.config/omniwm` directory:

```sh
mise bootstrap dotfiles apply ~/.config/omniwm
python3 config/omniwm/check.py
bash bin/tests/bar.sh
python3 -B bin/tests/omniwm-agents.py
python3 -B bin/tests/omniwm-monitors.py
python3 -B bin/tests/omniwm-widgets.py  # requires the Luau CLI on PATH
/Applications/OmniWM.app/Contents/MacOS/omniwmctl query workspaces \
  --fields number,display-name,layout --format table
```

The offline check validates this profile, not the entire OmniWM schema.
The Luau test runs the actual local renders and popouts with simulated
host data; it cannot check native layout. For each look, check `--live` on
launch, after a file reload and after switching. Open Wi-Fi, battery, Keep
Awake, notifications, calendar, crew, Control Center and the island. Check
for clipping near the notch and on external displays. To test recovery,
unset `agents`, `meetings` or `theme` with `"$ctl" shell unset <key>` and wait
for the LaunchAgents to republish. Don't clear real notifications as a test.

References: [settings](https://omniwm.app/config/settings-reference/),
[keys](https://omniwm.app/guides/keyboard-shortcuts/),
[app rules](https://omniwm.app/features/app-rules/).
