-- SPDX-License-Identifier: GPL-2.0-only
-- Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

return {
    theme = "wayline",
    leading = { "apple-menu", "app-menu", "omniwm", "workspaces", "scratchpads", "active-window" },
    center = { "clock" },
    trailing = {
        "media",
        "notifications",
        "volume",
        "wifi",
        "battery-details",
        "control-center",
        "system-stats",
    },
    workspaceBar = {
        windowLevel = "status",
        position = "overlappingMenuBar",
        height = 40,
        fullWidth = true,
        reserveLayoutSpace = true,
        transparentBackground = false,
        backgroundOpacity = 1,
        showItemBackgrounds = true,
        showAccentHighlights = true,
        solidBlackBackground = false,
        showLabels = true,
        xOffset = 0,
        yOffset = 0,
        barFill = "surface",
    },
    widgets = {
        clock = { icon = true },
    },
}
