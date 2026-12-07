-- A Dynamic Island around the MacBook notch, and as a centered pill on non-notch displays.
-- Collapsed it hugs the notch (or sits centered in the bar) and grows "wings" only when there's something
-- to show (a meeting about to start, music playing, a keep-awake timer; agents stay in the bar). Click to
-- expand into now playing (spinning cover, live bars, synced lyrics, controls) plus meeting/agents/awake
-- chips. On its own it only pops open for a few seconds when a meeting is about to start or you switch
-- theme packs.
interval = 1

local shapes = require("../lib/shapes")
local awake = require("../lib/awake")

local WING = 34
local OPEN_W = 470
local PILL_W = 120 -- collapsed width on displays without a physical notch
local PILL_H = 32
local PEEK = 5 -- seconds a live moment keeps the island open
local SPRING = { response = 0.38, bounce = 0.22 }
-- The bar look sets the island's voice: Phosphor speaks in accent-coloured Monaspace like a terminal.
local look = require("../lib/look")
local PHOSPHOR = look.personality == "phosphor"
local LINER = look.personality == "liner"
local WHITE = if PHOSPHOR then "accent" else "#ffffff"
local DIM = if PHOSPHOR then "accent/0.6" else "#a1a1aa"
local FONT = if PHOSPHOR then "Monaspace Neon" else nil
local LYRIC_FONT = if PHOSPHOR then "Monaspace Neon" else "Monaspace Radon"
local ROBOT = "M12,2A2,2 0 0,1 14,4C14,4.74 13.6,5.39 13,5.73V7H14A7,7 0 0,1 21,14H22A1,1 0 0,1 23,15V18"
    .. "A1,1 0 0,1 22,19H21V20A2,2 0 0,1 19,22H5A2,2 0 0,1 3,20V19H2A1,1 0 0,1 1,18V15A1,1 0 0,1 2,14H3"
    .. "A7,7 0 0,1 10,7H11V5.73C10.4,5.39 10,4.74 10,4A2,2 0 0,1 12,2M7.5,13A2.5,2.5 0 0,0 5,15.5"
    .. "A2.5,2.5 0 0,0 7.5,18A2.5,2.5 0 0,0 10,15.5A2.5,2.5 0 0,0 7.5,13M16.5,13A2.5,2.5 0 0,0 14,15.5"
    .. "A2.5,2.5 0 0,0 16.5,18A2.5,2.5 0 0,0 19,15.5A2.5,2.5 0 0,0 16.5,13Z"

-- Data -------------------------------------------------------------------------------------------

local function agents(ctx)
    local raw = ctx.data.vars.agents
    if raw and ctx.state.agentsRaw ~= raw then
        ctx.state.agentsRaw, ctx.state.agents = raw, json.decode(raw)
    end
    local d = raw and ctx.state.agents
    return if d and ctx.data.seconds - d.t < 120 then d else nil
end

local function theme(ctx)
    local raw = ctx.data.vars.theme
    if raw and ctx.state.themeRaw ~= raw then
        ctx.state.themeRaw, ctx.state.theme = raw, json.decode(raw)
    end
    return raw and ctx.state.theme
end

local function meeting(ctx)
    local cal = ctx.data.calendar
    if not cal or cal.access ~= "full" then return nil end
    local now = ctx.data.seconds
    for _, event in cal.events do
        if not event.allDay and event["end"] > now then
            local mins = math.ceil((event.start - now) / 60)
            return { id = event.id, title = event.title, color = event.color, mins = mins,
                when = if mins <= 0 then "now" else "in " .. mins .. "m" }
        end
    end
    return nil
end

local function position(media): number
    local at = media.elapsed or 0
    if media.playing then at += math.max(0, os.time() - media.sampledAt) * media.rate end
    return at
end

local function lyric(ctx, media): string?
    local lyrics = ctx.data.lyrics
    if not lyrics or lyrics.status ~= "synced" then return nil end
    local at, line = position(media), nil
    for _, entry in lyrics.lines do
        if entry.time > at then break end
        line = entry.text
    end
    return if line and line ~= "" then line else nil
end

-- Live moments: open the island for a few seconds when something new happens.
-- Live moments: open the island for a few seconds on its own. Only a meeting about to start and a theme
-- switch qualify; songs and agents update quietly (the wings and the bar's crew show them).
local function liveMoments(ctx, next)
    local state, now = ctx.state, ctx.data.seconds
    local pack = theme(ctx)
    local packName = pack and pack.name
    if packName and state.pack ~= nil and packName ~= state.pack then state.peekUntil = now + PEEK end
    state.pack = packName or state.pack
    if next and next.mins <= 5 and next.mins > -5 and state.nudged ~= next.id then
        state.nudged, state.peekUntil = next.id, now + PEEK
    end
    return state.peekUntil ~= nil and now < state.peekUntil
end

-- Pieces --------------------------------------------------------------------------------------------

-- Liner Notes: a square sleeve with the vinyl sliding out from behind it, spinning while it plays.
local function record(media, size: number)
    local disc = size * 0.92
    local vinyl = { w = disc, h = disc, align = "trailing", radius = disc / 2, fill = "#111111",
        loop = { rotate = { 0, 360, 4 }, paused = not media.playing } }
    for ring = 1, 3 do
        local r = disc * (0.92 - ring * 0.16)
        vinyl[#vinyl + 1] = ui.box{ w = r, h = r, radius = r / 2, border = "#2a2a2a", borderWidth = 1 }
    end
    vinyl[#vinyl + 1] = ui.box{ w = disc * 0.3, h = disc * 0.3, radius = disc * 0.15, fill = "red" }
    local sleeve = { w = size, h = size, align = "leading", shadow = "#00000080", shadowRadius = 4,
        ui.box{ w = size, h = size, fill = "#3f3f46" } }
    sleeve[#sleeve + 1] = if media.artwork then ui.image{ image = media.artwork, w = size, h = size }
        else ui.symbol{ name = "music.note", size = size * 0.45, color = WHITE }
    return ui.stack{ key = "record" .. size, w = size + disc * 0.45, h = size,
        ui.stack(vinyl), ui.stack(sleeve) }
end

local function cover(media, size: number)
    if LINER and size > 30 then return record(media, size) end
    local art = { key = "cover" .. size, w = size, h = size, opacity = if media.playing then 1 else 0.55,
        loop = { rotate = { 0, 360, 12 }, paused = not media.playing },
        ui.path{ d = shapes.path("Cookie12Sided"), viewBox = shapes.viewBox, w = size, h = size, mask = true },
        ui.box{ w = size, h = size, fill = "#3f3f46" } }
    art[#art + 1] = if media.artwork then ui.image{ image = media.artwork, w = size, h = size }
        else ui.symbol{ name = "music.note", size = size * 0.45, color = WHITE }
    return ui.stack(art)
end

-- Live music bars as native spectrum shapes: OmniWM drives their heights from the shared 30 Hz audio
-- bands with springs, so nothing re-renders in Luau. Bars grow up from the bottom; band 0 is bass.
local function bars(w: number, h: number, count: number)
    local slot = w / count
    -- blend 0 keeps the bars separate (glass melts shapes together by default); flat gradient, no blur/rim.
    local glass = { w = w, h = h, blend = 0, backdrop = false, rim = 0, shadow = "#00000000",
        gradient = { from = "accent", to = "purple", angle = 90 } }
    for i = 0, count - 1 do
        glass[#glass + 1] = ui.shape{ key = "bar" .. i, align = "topLeading", hit = false,
            w = slot * 0.6, h = h, dx = i * slot + slot * 0.2, radius = slot * 0.3,
            spectrum = { band = (i + 0.5) / count * 0.85, gain = 2.6, inset = 2, response = 0.18, bounce = 0.3 } }
    end
    return ui.glass(glass)
end

local function robot(size: number, color: string)
    return ui.path{ d = ROBOT, viewBox = { 0, 0, 24, 24 }, evenOdd = true, w = size, h = size, fill = color }
end

local function control(symbol: string, command: string, size: number)
    return ui.stack{ w = size + 12, h = size + 12, radius = (size + 12) / 2, hover = "#ffffff22", onClick = command,
        pressScale = 0.85, ui.symbol{ name = symbol, size = size, color = WHITE } }
end

local function infoChip(symbol, text: string, color: string?)
    return ui.row{ gap = 6, h = 28, pad = 10, radius = 14, fill = "#ffffff14",
        symbol, ui.text{ text = text, font = FONT, size = 12, weight = "semibold", color = color or WHITE, maxWidth = 150 } }
end

-- Wings: what the collapsed island shows beside the notch, by priority.
local function wings(ctx, media, next)
    if next and next.mins <= 5 and next.mins > -5 then -- around the start only, not the whole meeting
        return ui.box{ w = 10, h = 10, radius = 5, fill = next.color },
            ui.text{ text = next.when, font = FONT, size = 12, weight = "bold", color = WHITE }
    end
    if media and media.playing then
        return cover(media, 22), bars(24, 18, 5)
    end
    local left = awake.remaining(ctx)
    if left then
        return ui.symbol{ name = "cup.and.heat.waves.fill", size = 14, color = WHITE },
            ui.text{ text = left, font = FONT, size = 11, weight = "semibold", color = WHITE, maxWidth = WING }
    end
    return nil, nil
end

local function expanded(ctx, media, d, next, width: number)
    local rows = { w = width, gap = 12, center = false }
    if media then
        local inner = width - 64 - 12 - 120
        rows[#rows + 1] = ui.row{ w = width, gap = 12,
            cover(media, 64),
            ui.column{ gap = 3, center = false, grow = 1,
                ui.text{ text = (if PHOSPHOR then "$ nowplaying " else "") .. media.title, font = FONT, size = 15, weight = "bold", color = WHITE, maxWidth = inner },
                ui.text{ text = media.artist, font = FONT, size = 13, color = DIM, maxWidth = inner },
                bars(math.min(inner, 140), 20, 14) },
            ui.row{ gap = 0,
                control("backward.fill", "media previous", 14),
                control(if media.playing then "pause.fill" else "play.fill", "media toggle", 18),
                control("forward.fill", "media next", 14) } }
        -- Liner notes: the current lyric line, handwritten-italic and quoted; each new line drifts in.
        local line = lyric(ctx, media)
        if line then
            rows[#rows + 1] = ui.row{ key = "lyric-" .. line, scroll = true, marquee = true, maxWidth = width,
                appear = { opacity = 0, dy = 8, animate = SPRING },
                ui.text{ text = if PHOSPHOR then "♪ " .. line else "“" .. line .. "”", font = LYRIC_FONT,
                    size = 15, color = WHITE } }
        end
    end
    local chips = { gap = 8 }
    if next then
        chips[#chips + 1] = infoChip(ui.box{ w = 8, h = 8, radius = 4, fill = next.color }, next.title .. " · " .. next.when)
    end
    if d then
        local text = d.total .. " agents" .. (if d.attention > 0 then " · " .. d.attention .. " need you" else "")
        chips[#chips + 1] = infoChip(robot(14, if d.attention > 0 then "#f5a524" else WHITE), text)
    end
    if awake.on(ctx) then
        chips[#chips + 1] = infoChip(ui.symbol{ name = "cup.and.heat.waves.fill", size = 12, color = WHITE },
            awake.remaining(ctx) or "awake")
    end
    if #chips > 0 then rows[#rows + 1] = ui.row(chips) end
    -- The theme pack's tagline signs off the island ("green phosphor, no mercy").
    local pack = theme(ctx)
    if pack and pack.tagline ~= "" then
        rows[#rows + 1] = ui.row{ w = width, gap = 8,
            ui.text{ text = pack.tagline, font = "Monaspace Radon", size = 12, color = DIM, grow = 1, maxWidth = width - 120 },
            ui.text{ text = pack.name, font = "Monaspace Neon", size = 10, color = "#71717a" } }
    end
    return ui.column(rows)
end

-- Root ------------------------------------------------------------------------------------------------

function render(ctx)
    local island = ctx.data.island
    if not island then return ui.box{ w = 0, h = 0 } end
    local notch = island.notch
    local w = if notch then notch.w else PILL_W
    local h = if notch then notch.h else PILL_H
    local media = ctx.data.media
    if media and media.title == "" then media = nil end
    local d, next = agents(ctx), meeting(ctx)
    local peeking = liveMoments(ctx, next)
    local open = ctx.state.open or peeking
    local left, right = wings(ctx, media, next)

    local barH = ctx.data.bar and ctx.data.bar.style and ctx.data.bar.style.height
    local capsule = { key = "capsule", align = "top", radius = h / 2, fill = "#000000", animate = SPRING,
        onClick = function(c)
            if open then c.state.open, c.state.peekUntil = false, nil else c.state.open = true end
        end,
        onOutsidePress = if open then function(c) c.state.open, c.state.peekUntil = false, nil end else nil,
    }
    if not notch then
        capsule.dy = if barH then math.max(0, math.floor((barH - PILL_H) / 2)) else 4
        capsule.border = if PHOSPHOR then "accent/0.35" else "foreground/0.14"
        capsule.borderWidth = 1
    end
    if open then
        local content = expanded(ctx, media, d, next, OPEN_W - 36)
        capsule.w, capsule.radius, capsule.pad = OPEN_W, 30, 18
        capsule[1] = if notch
            then ui.column{ gap = 0, center = false, ui.box{ w = 1, h = notch.h - 10 }, content }
            else content
    elseif left then
        capsule.w, capsule.h = w + 2 * WING, h
        capsule[1] = ui.row{ w = w + 2 * WING, h = h,
            ui.stack{ w = WING, h = h, left }, ui.box{ w = w, h = 1 }, ui.stack{ w = WING, h = h, right } }
    else
        capsule.w, capsule.h = w, h -- nothing to show: just the notch (or compact pill on non-notch displays)
    end
    -- align/dx only position children inside a stack; centre on the notch (or the island window without one).
    capsule.dx = if notch then notch.x + notch.w / 2 - island.size.w / 2 else 0
    return ui.stack{ w = island.size.w, h = island.size.h, ui.box(capsule) }
end
