"""Check the literal Luau profile. With --live also check the running OmniWM shell."""

import argparse
from collections import Counter
import json
from pathlib import Path
import subprocess
import sys

sys.dont_write_bytecode = True
from luau_settings import Settings

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--live", action="store_true")
args = parser.parse_args()
root = Path(__file__).resolve().parent
config = Settings((root / "settings.luau").read_text()).data
assert not (root / "settings.toml").exists(), "legacy import file returned"
assert "schemaVersion" not in config
assert config["general"]["ipcEnabled"] is True
hotkeys = config["hotkeys"]
assert len({entry["id"] for entry in hotkeys}) == len(hotkeys) == 270
bindings = {entry["id"]: entry["binding"] for entry in hotkeys}
# Default is a context-specific palette/overview action, not a key chord.
defaults = [key for key, value in bindings.items() if value == "Default"]
assert len(defaults) == 24 and all(key.startswith(("palette.", "overview.")) for key in defaults)
assigned = Counter(value for value in bindings.values() if value not in ("Default", "Unassigned"))
assert sum(assigned.values()) == 95
assert all(count == 1 for count in assigned.values()), assigned
assert config["general"]["systemHyperTrigger"] == "None"
assert config["general"]["defaultLayoutType"] == "dwindle"
assert config["focus"]["followsWindowToMonitor"] is True
assert config["routing"]["mode"] == "macOS"

# Workspaces 1-9 are plain numbers on Option+digit; the lettered workspaces
# live at 11-18 on Option+letter. Hotkey ids are zero-based (workspace N -> .N-1).
letters = dict(zip(range(11, 19), "ACDNSWXZ"))
expected = {n: str(n) for n in range(1, 10)} | {n: l for n, l in letters.items()}
workspaces = config["workspaces"]
assert [int(w["name"]) for w in workspaces] == list(expected)
for workspace in workspaces:
    number = int(workspace["name"])
    key = expected[number]
    assert workspace.get("displayName", str(number)) == key
    assert workspace["monitorAssignment"] == {"type": "main"}
    assert workspace["layoutType"] in ("default", "dwindle")
    assert bindings[f"switchWorkspace.{number - 1}"] == f"Option+{key}"
    assert bindings[f"moveToWorkspace.{number - 1}"] == f"Option+Shift+{key}"
for slot in range(1, 10):
    assert bindings[f"switchWorkspaceSlot.{slot}"] == "Unassigned"
    assert bindings[f"moveToWorkspaceSlot.{slot}"] == "Unassigned"

for key, direction in zip("HJKL", ("left", "down", "up", "right")):
    assert bindings[f"focus.{direction}"] == f"Option+{key}"
    assert bindings[f"move.{direction}"] == f"Option+Shift+{key}"
    assert bindings[f"moveWorkspaceToMonitor.{direction}"] == f"Control+Option+Shift+{key}"
assert bindings["toggleWorkspaceLayout"] == "Control+Option+L"
assert bindings["toggleFullscreen"] == "Option+F"
assert bindings["toggleNativeFullscreen"] == "Option+Shift+F"
assert bindings["toggleFocusedWindowFloating"] == "Option+Shift+Space"
assert bindings["resizeFocusedWindow.grow"] == "Option+Shift+Equal"
assert bindings["resizeFocusedWindow.shrink"] == "Option+Shift+Minus"

assert bindings["toggleScratchpad.1"] == "Option+M"
assert bindings["assignFocusedWindowToScratchpad.1"] == "Option+Shift+M"
assert bindings["toggleQuakeTerminal"] == "Option+Grave"
assert bindings["focusMonitorNext"] == "Control+Command+Tab"
assert bindings["focusMonitorLast"] == "Control+Command+Grave"

names = {workspace["name"] for workspace in workspaces}
assert len({rule["id"] for rule in config["appRules"]}) == len(config["appRules"]) == 36
for rule in config["appRules"]:
    if "assignToWorkspace" in rule:
        assert rule["assignToWorkspace"] in names, rule
routes = {rule["bundleId"]: rule.get("assignToWorkspace") for rule in config["appRules"]}
for bundle, target in {
    "com.apple.MobileSMS": "12",
    "com.microsoft.VSCode": "13",
    "com.github.wez.wezterm": "13",
    "com.google.Chrome": "16",
    "com.google.Chrome.canary": "16",
    "com.apple.Safari": "16",
    "com.apple.iCal": "15",
    "notion.id": "15",
    "com.readdle.SparkDesktop": "15",
    "com.mimestream.Mimestream": "15",
    "com.linear": "15",
    "com.omnigroup.OmniFocus4": "17",
    "com.mitchellh.ghostty": "13",
    "com.hnc.Discord": "12",
    "com.brave.Browser.origin": "16",
    "net.imput.helium": "16",
    "com.tinyspeck.slackmacgap": "15",
    "md.obsidian": "15",
    "us.zoom.xos": "18",
}.items():
    assert routes[bundle] == target

assert config["gestures"]["fingerCount"] == 4
assert config["gestures"]["workspaceSwipeFingerCount"] == 3
assert config["gestures"]["workspaceSwipeAxis"] == "horizontal"
assert config["gestures"]["workspaceSwipeEnabled"] is True
assert config["quakeTerminal"]["position"] == "bottom"
assert config["quakeTerminal"]["widthPercent"] == 80.0
assert config["quakeTerminal"]["heightPercent"] == 65.0
for table, minimum in (("monitorDwindleOverrides", 18), ("monitorGapOverrides", 15)):
    rows = config[table]
    assert len({row["monitorDisplayUUID"].upper() for row in rows}) == len(rows) >= minimum
    assert len({row["id"] for row in rows}) == len(rows)
    for row in rows:
        if table == "monitorGapOverrides":
            assert isinstance(row["outerGapTop"], (int, float)) and row["outerGapTop"] >= 0
        else:
            width, height = row["singleWindowFit"].split("x")
            assert int(width) > 0 and int(height) > 0

shell = root / "shell"
profiles = "wayline phosphor liner sky outrun bridge arcade blueprint".split()
for folder in ["lib", "widgets", *(f"{name}/lib" for name in profiles)]:
    for file in (shell / folder).rglob("*.luau"):
        text = file.read_text()
        assert "omniwm.l10n" not in text and "%lld" not in text, file
print(f"OK: {len(workspaces)} workspaces, {len(hotkeys)} action IDs, {len(assigned)} unique shortcuts; "
      "routes, gestures, monitors and shell API checked")

if args.live:
    ctl = "/Applications/OmniWM.app/Contents/MacOS/omniwmctl"
    payload = json.loads(subprocess.check_output([ctl, "query", "shell-widgets"]))["result"]["payload"]
    assert payload["profile"] in profiles and not payload["problems"], payload
    widgets = {widget["name"]: widget for widget in payload["widgets"]}
    for widget in widgets.values():
        assert widget["state"] == "loaded" and not widget.get("error"), widget
    for name in ("status", "notifications", "agents", "fantastical", "prairie", "notch-island"):
        assert Path(widgets[name]["source"]).resolve() == shell / "widgets" / name / "init.luau", name
    print(f"OK: {payload['profile']}: {len(widgets)} loaded, all six custom sources, no problems or fallbacks")
