#!/usr/bin/env python3
"""Exercise the Blood `omniwm-monitors` binary against disposable Luau settings, never the user's files."""

import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / "config/omniwm"))
from luau_settings import Settings

BIN = (Path(sys.argv[1]) if len(sys.argv) > 1 else (
    Path(os.environ["OMNIWM_MONITORS_BIN"]) if os.environ.get("OMNIWM_MONITORS_BIN")
    else Path.home() / ".local/bin/omniwm-monitors"
)).resolve()
assert BIN.exists(), f"missing binary: {BIN}"

with tempfile.TemporaryDirectory() as tmp:
    directory = Path(tmp)
    target = directory / "real.luau"
    path = directory / "settings.luau"
    path.symlink_to(target)
    original = (ROOT / "config/omniwm/settings.luau").read_text()
    target.write_text(original)

    read = lambda: Settings(path.read_text()).data
    before = read()
    builtin = before["monitorDwindleOverrides"][0]["monitorDisplayUUID"]
    new = "01234567-89AB-CDEF-0123-456789ABCDEF"
    displays = [{"id": ident, "uuid": ident, "name": 'Test "Display" \\ 画面',
                 "frame": {"x": 0, "y": -100, "width": 1920, "height": 1080}, "menuBarHeight": 24}
                for ident in (builtin, new)]
    bars = {builtin: True, new: False}

    state_file = directory / "ctl-state.json"
    ctl = directory / "omniwmctl"
    ctl.write_text(f"""#!{sys.executable}
import json, pathlib, sys
st = json.loads(pathlib.Path({str(state_file)!r}).read_text())
if sys.argv[1:3] == ["query", "displays"]:
    print(json.dumps({{"result": {{"payload": {{"displays": st["displays"]}}}}}}))
elif sys.argv[1:3] == ["query", "workspace-bar"]:
    monitors = [{{"id": k, "enabled": v}} for k, v in st["bars"].items()]
    print(json.dumps({{"result": {{"payload": {{"monitors": monitors}}}}}}))
else:
    sys.exit(2)
""")
    ctl.chmod(0o755)

    def write_state():
        state_file.write_text(json.dumps({"displays": displays, "bars": bars}))

    def run(*args):
        write_state()
        env = dict(os.environ, OMNIWM_CTL=str(ctl), OMNIWM_MONITORS_SETTINGS=str(path))
        return subprocess.run([str(BIN), *args], capture_output=True, text=True, env=env)

    # Dry run prints diff and leaves file untouched
    r = run("--dry-run")
    assert r.returncode == 0, r.stderr
    assert r.stdout and target.read_text() == original

    # Apply overrides
    r = run()
    assert r.returncode == 0, r.stderr
    after = read()
    for key in before.keys() - {"monitorDwindleOverrides", "monitorGapOverrides"}:
        assert after[key] == before[key], key
    fits = after["monitorDwindleOverrides"]
    assert fits[:-1] == before["monitorDwindleOverrides"]
    assert fits[-1]["singleWindowFit"] == "1600x860" and fits[-1]["monitorName"] == displays[1]["name"]
    gaps = lambda: {row["monitorDisplayUUID"]: row["outerGapTop"] for row in read()["monitorGapOverrides"]}
    assert gaps()[builtin] == 36 and gaps()[new] == 74
    for row in before["monitorGapOverrides"]:
        if row["monitorDisplayUUID"] != builtin:
            assert row in after["monitorGapOverrides"]

    # Toggle workspace bar -> outerGapTop updates from 74 to 36
    bars[new] = True
    r = run()
    assert r.returncode == 0, r.stderr
    assert gaps()[new] == 36

    # Idempotence and symlink preservation
    stamp = target.stat().st_mtime_ns
    r = run()
    assert r.returncode == 0, r.stderr
    assert target.stat().st_mtime_ns == stamp and path.is_symlink()

    # Empty override tables and comment preservation
    empty = '''--!strict
local settings: OmniWMSettings = {
    gaps = { outer = { top = 12 } }, -- keep this comment
    monitorDwindleOverrides = {},
    monitorGapOverrides = {},
}
return settings
'''
    target.write_text(empty)
    r = run()
    assert r.returncode == 0, r.stderr
    assert len(read()["monitorDwindleOverrides"]) == 2 and gaps()[new] == 36
    assert "-- keep this comment" in target.read_text()

    # Unsafe computed table refused without modifying file
    broken = empty.replace("top = 12", "top = compute()")
    target.write_text(broken)
    r = run()
    assert r.returncode != 0, "unsafe to rewrite a computed table"
    assert target.read_text() == broken and not (directory / "settings.toml").exists()

print("OK: monitor dry run, overrides, toggles, symlink, idempotence and safe failure")
