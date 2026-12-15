"""Exercise the launchd script against disposable Luau settings, never the user's files."""

import contextlib
import io
import runpy
import tempfile
from pathlib import Path

root = Path(__file__).resolve().parents[2]
agent = runpy.run_path(str(root / "bin/omniwm-monitors"))
main = agent["main"]
env = main.__globals__
assert env["SETTINGS"].name == "settings.luau"
agent["self_check"]()
for message in ("null", "[]", '{"channel":"workspace-bar","result":null}',
                '{"channel":"workspace-bar","result":{"payload":{"monitors":[{}]}}}'):
    assert agent["should_apply"](message, {"d1": True}) == (False, {"d1": True})

with tempfile.TemporaryDirectory() as tmp:
    directory = Path(tmp)
    target = directory / "real.luau"
    path = directory / "settings.luau"
    path.symlink_to(target)
    original = (root / "config/omniwm/settings.luau").read_text()
    target.write_text(original)
    read = lambda: env["Settings"](path.read_text()).data
    before = read()
    builtin = before["monitorDwindleOverrides"][0]["monitorDisplayUUID"]
    new = "01234567-89AB-CDEF-0123-456789ABCDEF"
    displays = [{"id": ident, "uuid": ident, "name": 'Test "Display" \\ 画面',
                 "frame": {"x": 0, "y": -100, "width": 1920, "height": 1080}, "menuBarHeight": 24}
                for ident in (builtin, new)]
    bars = {builtin: True, new: False}
    env.update(SETTINGS=path, omniwm_displays=lambda: displays, bar_enabled=lambda: bars)
    out = io.StringIO()
    with contextlib.redirect_stdout(out):
        main(True)
    assert out.getvalue() and target.read_text() == original
    main(False)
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
    bars[new] = True
    main(False)
    assert gaps()[new] == 36
    stamp = target.stat().st_mtime_ns
    main(False)
    assert target.stat().st_mtime_ns == stamp and path.is_symlink()
    empty = '''--!strict
local settings: OmniWMSettings = {
    gaps = { outer = { top = 12 } }, -- keep this comment
    monitorDwindleOverrides = {},
    monitorGapOverrides = {},
}
return settings
'''
    target.write_text(empty)
    main(False)
    assert len(read()["monitorDwindleOverrides"]) == 2 and gaps()[new] == 36
    assert "-- keep this comment" in target.read_text()
    broken = empty.replace("top = 12", "top = compute()")
    target.write_text(broken)
    try:
        main(False)
    except ValueError:
        pass
    else:
        raise AssertionError("unsafe to rewrite a computed table")
    assert target.read_text() == broken and not (directory / "settings.toml").exists()
print("OK: monitor dry run, overrides, toggles, symlink, idempotence and safe failure")
