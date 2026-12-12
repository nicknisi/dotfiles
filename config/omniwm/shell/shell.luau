return {
    profile = "bridge",
    profiles = {
        celestial = {
            center = {
                "active-window",
                "media",
            },
            leading = {
                "apple-menu",
                "app-menu",
                "omniwm",
                "workspaces",
                "scratchpads",
            },
            theme = "wallpaper",
            trailing = {
                "notifications",
                "volume",
                "wifi",
                "battery-details",
                "control-center",
                "system-stats",
                "clock",
                "power",
            },
        },
        default = {
            center = {
                "active-window",
            },
            hiddenBar = {
                enabled = true,
            },
            leading = {
                "apple-menu",
                "omniwm",
                "app-menu",
                "workspaces",
                "scratchpads",
            },
            theme = "monolith",
            trailing = {
                "media",
                "notifications",
                "volume",
                "wifi",
                "battery-details",
                "control-center",
                "system-stats",
                "clock",
            },
            workspaceBar = {
                autoHide = false,
                fullWidthNotchMode = "splitAroundNotch",
                height = 40.0,
                hoverPreviewsEnabled = true,
                showFloatingWindows = true,
            },
        },
        liner = {
            hiddenBar = {
                enabled = true,
            },
            island = {
                displays = "all",
                fullscreen = "hide",
            },
            center = {},
            leading = {
                "apple-menu",
                "app-menu",
                "workspaces",
                "scratchpads",
                "active-window",
            },
            trailing = {
                "prairie",
                "agents",
                "omniwm",
                "status",
                "notifications",
                "fantastical",
                "control-center",
            },
        },
        wayline = {
            center = {},
            hiddenBar = {
                enabled = true,
            },
            island = {
                displays = "all",
                fullscreen = "hide",
                height = 260,
                root = "notch-island",
                width = 560,
            },
            leading = {
                "apple-menu",
                "app-menu",
                "omniwm",
                "workspaces",
                "scratchpads",
                "active-window",
            },
            theme = "dotfiles",
            trailing = {
                "prairie",
                "agents",
                "status",
                "notifications",
                "fantastical",
                "control-center",
            },
            widgets = {
                ["active-window"] = {
                    maxWidth = 110,
                },
            },
            workspaceBar = {
                autoHide = false,
                backgroundOpacity = 1.0,
                fullWidth = true,
                fullWidthNotchMode = "splitAroundNotch",
                inactiveIconOpacity = 0.15000000000000002,
                notificationBadges = "dot",
                position = "overlappingMenuBar",
                reserveLayoutSpace = true,
                showItemBackgrounds = true,
                solidBlackBackground = false,
                systemStatsButton = false,
                transparentBackground = false,
                windowLevel = "normal",
            },
        },
        phosphor = {
            hiddenBar = {
                enabled = false,
            },
        },
        arcade = {
            workspaceBar = {
                position = "overlappingMenuBar",
                hoverPreviewsEnabled = true,
                edgeReveal = false,
                autoHide = false,
            },
            island = {
                displays = "all",
            },
        },
    },
    weather = {
        city = "Omaha",
        units = "fahrenheit",
    },
}
