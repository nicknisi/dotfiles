-- SPDX-License-Identifier: GPL-2.0-only
-- Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

return {
    options = {
        bundleID = {
            type = "string",
            title = "App bundle identifier",
            default = "",
        },
        ordinal = {
            type = "number",
            title = "Status item index",
            default = 0,
            min = 0,
            max = 32,
            step = 1,
        },
        identifier = {
            type = "string",
            title = "Item identifier (optional)",
            default = "",
        },
        display = {
            type = "choice",
            title = "Show",
            default = "themed",
            choices = { "themed", "mirror", "icon_only", "text_only" },
        },
        label = {
            type = "string",
            title = "Custom label (optional)",
            default = "",
        },
        clickMode = {
            type = "choice",
            title = "On click",
            default = "menu",
            choices = { "menu", "native" },
        },
        reanchorPopover = {
            type = "boolean",
            title = "Anchor app popovers to bar",
            default = true,
        },
        hideWhenInactive = {
            type = "boolean",
            title = "Hide when app is not running",
            default = false,
        },
    },
}
