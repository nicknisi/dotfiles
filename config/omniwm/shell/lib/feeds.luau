-- Shell vars are untyped JSON, shared by the bar and island. Cache decoding,
-- not freshness: a producer can stop without changing the last value.
local function snapshot(ctx, key, validate)
    local raw = ctx.data.vars and ctx.data.vars[key]
    if type(raw) ~= "string" or raw == "" then return nil end
    local cached = ctx.state[key]
    if not cached or cached.raw ~= raw then
        local ok, value = pcall(json.decode, raw)
        cached = { raw = raw }
        if ok and type(value) == "table" and validate(value) then cached.value = value end
        ctx.state[key] = cached
    end
    return cached.value
end

local function number(n)
    return type(n) == "number" and n >= 0 and n < math.huge
end

local function count(n)
    return number(n) and n % 1 == 0
end

local function list(rows, valid)
    if type(rows) ~= "table" then return false end
    for i, row in rows do
        if type(i) ~= "number" or type(row) ~= "table" or not valid(row) then return false end
    end
    return true
end

local function cost(row)
    return type(row[1]) == "string" and number(row[2])
end

local function agent(a)
    return type(a.kind) == "string" and type(a.host) == "string" and type(a.age) == "string"
        and type(a.where) == "string" and type(a.label) == "string"
        and (a.attention == nil or type(a.attention) == "boolean")
end

local function crew(d)
    if not number(d.t) or not count(d.total) or not count(d.subagents) or not count(d.attention)
        or not list(d.agents, agent) or type(d.hosts) ~= "table" then return false end
    for host, n in d.hosts do
        if type(host) ~= "string" or not count(n) then return false end
    end
    local spend = d.spend
    if type(spend) ~= "table" or not number(spend.today) or not count(spend.sessions)
        or not list(spend.tools, cost) or not list(spend.models, cost) then d.spend = nil end
    local usage = d.claude5h
    if type(usage) ~= "table" or not number(usage.used)
        or (usage.resets ~= nil and not number(usage.resets)) then d.claude5h = nil end
    return true
end

local function event(e)
    if not number(e.start) or not number(e["end"]) or e["end"] < e.start or type(e.title) ~= "string"
        or type(e.days) ~= "table" or type(e.allDay) ~= "boolean" then return false end
    for _, field in { "location", "organizer", "service" } do
        if type(e[field]) ~= "string" then e[field] = nil end
    end
    if not count(e.attendees) then e.attendees = nil end
    if type(e.color) ~= "string" or not string.match(e.color, "^#%x%x%x%x%x%x$") then e.color = "accent" end
    if type(e.join) ~= "string" or not string.match(e.join, "^https?://%S+$") then e.join = nil end
    return true
end

local function calendar(m)
    return number(m.updated) and list(m.events, event)
end

local function pack(p)
    return type(p.name) == "string" and type(p.tagline) == "string"
end

local feeds = {}

function feeds.agents(ctx)
    local d = snapshot(ctx, "agents", crew)
    local age = d and ctx.data.seconds - d.t
    return if age and age >= -5 and age < 120 then d else nil
end

function feeds.meetings(ctx)
    local m = snapshot(ctx, "meetings", calendar)
    local age = m and ctx.data.seconds - m.updated
    return if age and age >= -5 and age <= 300 then m.events else nil
end

function feeds.theme(ctx)
    return snapshot(ctx, "theme", pack)
end

return table.freeze(feeds)
