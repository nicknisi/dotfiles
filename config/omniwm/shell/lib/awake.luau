-- Keep the Mac awake, Amphetamine-style, via OmniWM's own Prevent Sleep
-- (`session awake on|off|<minutes>`, at most 1440 minutes). Used by the status widget.
local look = require("./look")

local awake = {}

local PANEL = 300
local INNER = PANEL - 24 -- wayline's titled panel pads its body by 12
local DURATIONS = { { "15m", 15 }, { "30m", 30 }, { "1h", 60 }, { "2h", 120 }, { "4h", 240 }, { "8h", 480 } }

function awake.on(ctx): boolean
    return ctx.data.awake ~= nil and ctx.data.awake.on == true
end

-- Time left on a timed run ("1h 05m", "12m"); nil when off or indefinite.
function awake.remaining(ctx): string?
    local ends = ctx.data.awake and ctx.data.awake["until"]
    if not awake.on(ctx) or type(ends) ~= "number" or ends <= ctx.data.seconds then return nil end
    local mins = math.max(1, math.floor((ends - ctx.data.seconds) / 60))
    return if mins >= 60 then string.format("%dh %02dm", mins // 60, mins % 60) else mins .. "m"
end

function awake.toggle(ctx)
    omniwm.run(if awake.on(ctx) then "session awake off" else "session awake on")
end

local function option(label: string, command: string, width: number)
    return ui.stack{ w = width, h = 30, radius = 8, fill = "surface", hover = look.hover, onClick = command,
        look.text{ text = label, size = 13, weight = "medium" } }
end

function awake.popout(ctx)
    local on = awake.on(ctx)
    local left = awake.remaining(ctx)
    local status = if left then "Awake for " .. left .. " more" elseif on then "Awake until turned off" else "Sleep allowed"
    local width = (INNER - 24 - 2 * 8) / 3
    local grid = { w = INNER, gap = 8, fill = "elevatedSurface" }
    for row = 0, 1 do
        local line = { gap = 8 }
        for col = 1, 3 do
            local d = DURATIONS[row * 3 + col]
            line[#line + 1] = option(d[1], "session awake " .. d[2], width)
        end
        grid[#grid + 1] = ui.row(line)
    end
    grid[#grid + 1] = ui.row{ gap = 8,
        option("Indefinitely", "session awake on", (INNER - 24 - 8) / 2),
        option("Off", "session awake off", (INNER - 24 - 8) / 2) }
    return look.panel(ctx, { w = PANEL,
        ui.row{ w = INNER, gap = 8,
            ui.symbol{ name = if on then "cup.and.saucer.fill" else "cup.and.saucer", size = 14, weight = "semibold",
                color = "accent" },
            ui.text{ text = "Keep Awake", size = 14, weight = "bold", grow = 1 },
            look.text{ text = status, size = 12, color = "secondaryForeground" } },
        look.group(grid) })
end

return table.freeze(awake)
