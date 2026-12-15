"""Run the real local widgets with Luau CLI and a small OmniWM 0.9.5 host fixture."""

import subprocess
import tempfile
from pathlib import Path

shell = Path(__file__).resolve().parents[2] / "config/omniwm/shell"
looks = "bridge wayline phosphor liner sky outrun arcade blueprint".split()
widgets = "notifications status fantastical agents prairie notch-island".split()

# Resolve modules in the same order as the shell. The CLI isolates globals
# between files, so give each widget a local render/popout and a fresh cache.
host = """
local ui = setmetatable({popout = "popout"}, {__index = function()
    return function(props) return props end
end})
local omniwm = {} -- no l10n in 0.9.5
local now = os.time()
local today = os.date("*t", now)
local day = os.date("%Y-%m-%d", now)
local fixtures = {
    scalar = true, bad = { t = "yesterday", updated = {}, events = {}, name = true },
    nested = { t = now, total = 1, attention = 1, agents = {false}, hosts = {x = {}}, subagents = 0,
        updated = now, events = {{start = "soon"}}, spend = {today = "?"}, claude5h = {} },
    crew = { t = now, total = 1, attention = 1, agents = {{kind = "pi", host = "tmux", label = "test",
        where = "here", age = "1m", attention = true}}, hosts = {tmux = 1}, subagents = 0,
        spend = {today = 2, sessions = 1, tools = {{"pi", 2}}, models = {}} },
    calendar = { updated = now, events = {{title = "Standup", days = {day}, start = now + 600,
        ["end"] = now + 900, allDay = false, color = "#abcdef", join = "https://meet.google.com/test", service = "Meet"}} },
    pack = {name = "test", tagline = "Hello"},
}
local json = {decode = function(raw)
    if raw == "throw" then error("bad JSON") end
    return fixtures[raw]
end}
local data = {
    seconds = now, clock = "10:00 AM", date = "Monday", bar = {style = {height = 40}},
    calendar = {access = "full", events = {}, month = {year = today.year, month = today.month, title = "Month",
        marked = {}, weekdays = {"S","M","T","W","T","F","S"}, offset = 1, days = 31}},
    island = {size = {w = 560, h = 260}},
}
local function contains(node, text)
    if node.text == text then return true end
    for _, child in ipairs(node) do if contains(child, text) then return true end end
    return false
end
local failures = 0
local function check(name, render, popout)
    local ctx = {data = data, state = {}, format = {date = tostring, percent = tostring}}
    for _, raw in {"live", "missing", "invalid", "throw", "scalar", "bad", "nested", "live", "stale", "live"} do
        data.seconds = if raw == "stale" then now + 360 else now
        local live = raw == "live"
        data.vars = if raw == "missing" then {} elseif live or raw == "stale"
            then {agents = "crew", meetings = "calendar", theme = "pack"} else {agents = raw, meetings = raw, theme = raw}
        data.notifications = if raw == "missing" then nil elseif raw == "invalid" then {state = "malformed"}
            else {state = "ready", membershipComplete = true, items = {}, kept = 2,
                dismissAll = {state = "completed", completed = 3}}
        data.battery = if raw == "missing" then nil else 12
        data.wifi = if raw == "missing" then nil else {power = true, connected = true, rssi = -68}
        local bar = assert(render(ctx))
        if name == "status" then
            assert(#bar == 3 and bar[3].onRightClick and bar[1].h <= bar.h)
            for i, label in {"Wi-Fi", "Battery", "Keep Awake"} do
                assert(bar[i].popout)
                bar[i].onClick(ctx)
                assert(contains(popout(ctx), label), label)
            end
        elseif name == "notch-island" then
            for _, notched in {false, true} do
                data.island.notch = if notched then {x = 190, w = 180, h = 38} else nil
                ctx.state.open = false
                local island = render(ctx)[1]
                assert(island.w == (if notched then 180 else 120))
                island.onClick(ctx)
                assert(contains(render(ctx), "Hello") == (live or raw == "stale"))
            end
        elseif popout then
            assert(bar.onClick == ui.popout)
            local panel = assert(popout(ctx))
            if name == "fantastical" then
                assert(contains(panel, "Join Meet") == live and contains(panel, "Today"))
                assert((bar.help == "Standup") == live)
            elseif name == "agents" then
                assert(contains(panel, "test") == live)
            else
                assert(contains(panel, "Notifications") and contains(panel, "Clear All"))
                if live then
                    assert(contains(panel, "Dismissal requested: 3") and contains(panel, "macOS kept notifications: 2"))
                elseif raw == "missing" then
                    assert(contains(panel, "Loading notifications…"))
                elseif raw == "invalid" then
                    assert(contains(panel, "The notification database contains unsupported or malformed data."))
                end
            end
        else
            bar.onClick(ctx)
        end
    end
end
"""
with tempfile.TemporaryDirectory() as tmp:
    script = Path(tmp) / "widgets.luau"
    for look in looks:
        modules = {file.stem: file for directory in ("default", "", look)
                   for file in (shell / directory / "lib").glob("*.luau")}
        parts = [host, "local loaders, cache = {}, {}", """
local function require(path)
    local name = string.match(path, "[^/]+$")
    if not cache[name] then cache[name] = loaders[name]() end
    return cache[name]
end
"""]
        parts.append(f"""
local bar = (function()
{(shell / look / 'shell.luau').read_text()}
end)().workspaceBar
local overrides = (function()
{(shell / 'shell.luau').read_text()}
end)().profiles["{look}"] or {{}}
local level = (overrides.workspaceBar or {{}}).windowLevel or bar.windowLevel
assert(bar.windowLevel == "status" and level == "status", "{look}: bar can fall behind the native menu")
""")
        for name, file in modules.items():
            parts.append(f'loaders["{name}"] = function()\n{file.read_text()}\nend')
        for name in widgets:
            source = (shell / "widgets" / name / "init.luau").read_text()
            parts.append(f"""
do
    cache = {{}}
    local render, popout, interval
    {source}
    local ok, err = pcall(check, "{name}", render, popout)
    if not ok then print("{look}/{name}", err); failures += 1 end
end""")
        parts.append("assert(failures == 0)")
        script.write_text("\n".join(parts))
        subprocess.run(["luau", script], check=True)
        print(f"{look}: widget renders, clicks, popouts and recovery OK")
