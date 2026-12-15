-- SPDX-License-Identifier: GPL-2.0-only
-- Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

local look = require("../lib/look")

local function matchItem(items: { StatusItem }, bundle: string, ordinal: number, identifier: string): (StatusItem?, boolean)
    local match: StatusItem? = nil
    local running = false
    for _, item in ipairs(items) do
        if item.bundle == bundle then
            running = running or item.running
            local matches = if identifier ~= "" then item.identifier == identifier else item.ordinal == ordinal
            if matches and not match then
                match = item
            end
        end
    end
    return match, running
end

function render(ctx: Context)
    local settings = ctx.data.settings or {}
    local bundle = tostring(settings.bundleID or "")
    local items = ctx.data.statusItems and ctx.data.statusItems.items or {}
    if bundle == "" then
        local scale = look.scale(ctx)
        return look.bar(ctx, {
            help = "Select an app in Bar Settings",
            ui.symbol{ name = "menubar.rectangle", w = 15 * scale, h = 15 * scale, color = "secondaryForeground" },
        })
    end

    local ordinal = math.max(0, math.floor(tonumber(settings.ordinal) or 0))
    local identifier = tostring(settings.identifier or "")
    local item, running = matchItem(items, bundle, ordinal, identifier)
    if not running and settings.hideWhenInactive == true then
        return ui.box{ w = 0, h = 0 }
    end

    local display = tostring(settings.display or "themed")
    local customLabel = tostring(settings.label or "")
    local readout = if customLabel ~= "" then customLabel elseif item and item.title ~= "" then item.title else ""
    local appName = if item and item.name ~= "" then item.name else bundle
    local help = if item and item.detail ~= "" then appName .. " — " .. item.detail
        elseif readout ~= "" then appName .. " — " .. readout
        else appName

    local target = if identifier ~= "" then (bundle .. "~" .. identifier) else (bundle .. "#" .. tostring(ordinal))
    local clickMode = tostring(settings.clickMode or "menu")
    local reanchor = if settings.reanchorPopover == false then "0" else "1"
    local action = "status-item activate " .. target .. " " .. clickMode .. " " .. reanchor
    local scale = look.scale(ctx)

    if display == "mirror" and item and item.image then
        local w = math.max(16, math.ceil(item.w)) * scale
        local h = math.max(16, math.ceil(item.h)) * scale
        return look.bar(ctx, {
            onClick = action,
            onRightClick = "status-item activate " .. target .. " native " .. reanchor,
            help = help,
            ui.image{ image = item.image, w = w, h = h },
        })
    end

    local vertical = ctx.data.bar.style.vertical
    local showText = display ~= "icon_only" and readout ~= "" and not vertical
    local showIcon = display ~= "text_only" or not showText
    local props: { [any]: any } = {
        onClick = action,
        onRightClick = "status-item activate " .. target .. " native " .. reanchor,
        help = help,
    }
    if showIcon then
        props[#props + 1] = ui.icon{
            app = bundle,
            w = 18 * scale,
            h = 18 * scale,
            placeholder = "menubar.rectangle",
            opacity = if running then 1.0 else 0.45,
        }
    end
    if showText then
        props[#props + 1] = look.text{
            text = readout,
            size = 13 * scale,
            weight = "medium",
            color = if running then "foreground" else "secondaryForeground",
        }
    end
    return look.bar(ctx, props)
end
