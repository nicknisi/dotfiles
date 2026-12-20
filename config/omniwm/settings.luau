--!strict
local settings: OmniWMSettings = {
    appRules = {
        {
            bundleId = "com.openai.codex",
            id = "6A31F08A-4051-4354-B439-42F4C71894A3",
            minHeight = 600,
            minWidth = 800,
        },
        {
            bundleId = "com.eltima.cmd1.pro.mas",
            id = "4BA546DA-2875-4BEF-B13F-1539E833B1A0",
            minHeight = 550,
            minWidth = 950,
        },
        {
            assignToWorkspace = "16",
            bundleId = "com.google.Chrome",
            id = "486CEFA6-69AA-4A3C-AF27-BCD38F4F138B",
            minHeight = 375,
            minWidth = 500,
        },
        {
            bundleId = "dev.zed.Zed",
            id = "979F05F4-FFA2-4EDD-B23F-08A9944C759F",
            minHeight = 240,
            minWidth = 360,
        },
        {
            assignToWorkspace = "16",
            bundleId = "com.apple.Safari",
            id = "81426D13-C1A5-475E-AFBC-00BBA05042D0",
            minHeight = 220,
            minWidth = 574,
        },
        {
            bundleId = "app.zen-browser.zen",
            id = "1CF39647-F30D-4E76-9686-79B551F1B094",
            minHeight = 495,
            minWidth = 500,
        },
        {
            bundleId = "org.mozilla.firefox",
            id = "005C00D3-F665-47F8-BDAE-D80790E9E46B",
            minHeight = 120,
            minWidth = 500,
        },
        {
            bundleId = "company.thebrowser.dia",
            id = "C21156B1-0224-4998-97E3-8F4FA65B9F3B",
            minHeight = 420,
            minWidth = 500,
        },
        {
            bundleId = "com.spotify.client",
            id = "2DE9390B-0DB4-4D0C-9ABA-06F76F1D4EA9",
            minHeight = 600,
            minWidth = 800,
        },
        {
            assignToWorkspace = "12",
            bundleId = "com.hnc.Discord",
            id = "AF752D95-8497-4844-BE20-4C93E73BAEF2",
            minHeight = 500,
            minWidth = 800,
        },
        {
            assignToWorkspace = "13",
            bundleId = "com.mitchellh.ghostty",
            id = "7876C9EF-437E-4D4F-9C27-B1B02F4AABCE",
            minHeight = 48,
            minWidth = 90,
        },
        {
            bundleId = "com.microsoft.Outlook",
            id = "8ECAB78B-BCDD-4245-BC25-1609A49B1C86",
            minHeight = 650,
            minWidth = 930,
        },
        {
            assignToWorkspace = "12",
            bundleId = "com.apple.MobileSMS",
            id = "552FB77D-BF0E-4737-90A6-B5BC6986C579",
            minHeight = 320,
            minWidth = 660,
        },
        {
            assignToWorkspace = "13",
            bundleId = "com.microsoft.VSCode",
            id = "3490FA81-BB8B-44EB-8BCB-26F6A19EF2CD",
        },
        {
            assignToWorkspace = "13",
            bundleId = "com.github.wez.wezterm",
            id = "4CEE2F58-EDB2-4212-9241-146E6ADF3B05",
        },
        {
            assignToWorkspace = "16",
            bundleId = "net.imput.helium",
            id = "6FF27042-385C-4A1E-AE12-2D21F6A1B9B8",
        },
        {
            assignToWorkspace = "16",
            bundleId = "com.brave.Browser.origin",
            id = "DF48DEBA-8C63-492F-9725-F5CD78103F29",
        },
        {
            assignToWorkspace = "16",
            bundleId = "com.google.Chrome.canary",
            id = "962F76CD-FE21-46EA-94DA-18B4FF9661E7",
        },
        {
            assignToWorkspace = "15",
            bundleId = "com.apple.iCal",
            id = "0FEC3930-7778-4E55-A13E-9EC253277680",
        },
        {
            assignToWorkspace = "15",
            bundleId = "notion.id",
            id = "7A37FACF-D33A-498C-AC58-FF45BE431217",
        },
        {
            assignToWorkspace = "15",
            bundleId = "com.mimestream.Mimestream",
            id = "0CCAD862-1473-4F71-89FA-431D33A3B07A",
        },
        {
            assignToWorkspace = "15",
            bundleId = "com.readdle.SparkDesktop",
            id = "74A84B5D-DB69-4DE3-B3D0-2AC9ACCA4811",
        },
        {
            assignToWorkspace = "15",
            bundleId = "com.linear",
            id = "F7C2316E-F5B1-4910-8B77-B7C5E7B6F0E8",
        },
        {
            assignToWorkspace = "15",
            bundleId = "com.tinyspeck.slackmacgap",
            id = "59D789A1-8981-450F-9F98-8106F3AD3210",
        },
        {
            assignToWorkspace = "15",
            bundleId = "md.obsidian",
            id = "53D5A58F-134A-47F3-AECE-8C43882B6558",
        },
        {
            assignToWorkspace = "17",
            bundleId = "com.omnigroup.OmniFocus4",
            id = "93B0A6ED-644D-492D-B97D-D46ED67F932D",
        },
        {
            assignToWorkspace = "18",
            bundleId = "us.zoom.xos",
            id = "30169B8A-E71A-4C27-8DA5-9A9C2EA8F878",
        },
        {
            bundleId = "com.apple.Music",
            id = "6DFF1A2E-2F0F-47F8-B168-CF25905201DB",
            layout = "float",
        },
        {
            bundleId = "ch.protonvpn.mac",
            id = "C0E8796F-8429-490C-9D5D-342127B724D3",
            layout = "float",
        },
        {
            bundleId = "com.apple.finder",
            id = "549307F7-E831-4253-8BFE-F0274084EBD5",
            layout = "float",
        },
        {
            bundleId = "com.cisco.secureclient.gui",
            id = "D2FB4374-811D-420C-BBAD-00B45C3239F6",
            layout = "float",
        },
        {
            bundleId = "com.1password.1password",
            id = "6B7FB136-D1A4-4EF8-B921-6394627CC923",
            layout = "float",
        },
        {
            bundleId = "com.apple.FaceTime",
            id = "F83CFBB6-E603-4A03-BAEA-82F4949AE061",
            layout = "float",
        },
        {
            bundleId = "com.apple.ScreenContinuity",
            id = "E8A931DE-EBB7-42CF-8D4F-7C92922E3D7A",
            layout = "float",
        },
        {
            bundleId = "com.raycast.macos",
            id = "884F63F5-24D6-4D95-A4FA-658861534314",
            layout = "float",
        },
        {
            bundleId = "",
            id = "868B32F5-BD89-4736-9CB8-24C3BFC7FD1A",
            layout = "float",
            titleRegex = "^Picture-in-Picture$",
        },
    },
    appTheming = {
        custom = {},
        ghostty = {
            enabled = true,
        },
        kitty = {
            enabled = false,
        },
        neovim = {
            enabled = false,
        },
        terminalColors = "palette",
    },
    appearance = {
        tabRailAppIcons = false,
    },
    borders = {
        color = {
            alpha = 1,
            blue = 0.8862422704696655,
            green = 0.8470613360404968,
            red = 0.3137369751930237,
        },
        enabled = true,
        glow = {
            enabled = true,
            opacity = 0.30000000000000004,
            radius = 5,
        },
        gradient = {
            direction = "topLeftToBottomRight",
            enabled = false,
            ["end"] = {
                alpha = 1,
                blue = 0.7,
                green = 1,
                red = 0,
            },
            start = {
                alpha = 1,
                blue = 0.6496116518974304,
                green = 0.08994189649820328,
                red = 0.43886440992355347,
            },
        },
        width = 2,
    },
    clipboard = {
        historyEnabled = true,
        ignoredTypes = {},
        maxItemBytes = 8388608,
        maxItems = 200,
        maxTotalBytes = 67108864,
    },
    commandPalette = {
        disabledModes = {},
        openExpanded = false,
        searchedModes = {
            "windows",
            "applications",
            "commands",
            "files",
        },
        unifiedSearch = false,
    },
    dwindle = {
        defaultSplitRatio = 1,
        moveToRootStable = true,
        singleWindowFit = "fill",
        smartSplit = false,
        splitWidthMultiplier = 1,
        useGlobalGaps = true,
    },
    focus = {
        clickFocusWithoutScrolling = false,
        crossesMonitorAtEdge = true,
        edgeNavigationEnabled = true,
        edgeNavigationInterval = 1.5,
        followsMouse = true,
        followsMouseOnlyFullyVisible = false,
        followsWindowToMonitor = true,
        lockModifier = "off",
        moveCrossesMonitorAtEdge = true,
        moveMouseToFocusedWindow = false,
        parkingEdgeMasksEnabled = true,
        raiseOnMouseFocus = false,
    },
    gaps = {
        fullscreenUsesOuterGaps = true,
        outer = {
            bottom = 4,
            left = 12,
            right = 12,
            top = 12,
        },
        size = 8,
    },
    general = {
        animationSpeed = 3,
        animationsEnabled = true,
        defaultLayoutType = "dwindle",
        hotkeysEnabled = true,
        hyperKeyModifiers = "Control+Option+Shift+Command",
        ipcEnabled = true,
        pausePalettePasteDuringSecureInput = true,
        preventSleepEnabled = false,
        restoreReopenedAppWindows = false,
        showSecureInputExplanation = true,
        slideWorkspaceSwitches = false,
        systemHyperTrigger = "None",
        updateChecksEnabled = true,
        workspaceAutoBackAndForth = false,
        workspaceSwitchWrapAround = true,
    },
    gestures = {
        dwindleGroupDragAcrossDisplays = "group",
        fingerCount = 4,
        invertDirection = true,
        mouseWheelSensitivity = 1,
        overviewGestureEnabled = false,
        overviewGestureFingerCount = 4,
        scrollEnabled = true,
        scrollModifierKey = "optionShift",
        scrollSensitivity = 5,
        trackpadScrollStyle = "snap",
        windowGestureSensitivity = 1,
        windowMoveEnabled = false,
        windowMoveFingerCount = 4,
        windowMoveSensitivity = 2,
        windowResizeEnabled = false,
        windowResizeFingerCount = 3,
        workspaceSwipeAxis = "horizontal",
        workspaceSwipeEdgeBehavior = "cycle",
        workspaceSwipeEnabled = true,
        workspaceSwipeFingerCount = 3,
        workspaceSwipeSensitivity = 1,
    },
    hiddenBar = {
        enabled = true,
        hiddenBundleIDs = {},
        rehideIntervalSeconds = 5,
    },
    hotkeys = {
        {
            binding = "Option+M",
            id = "toggleScratchpad.1",
        },
        {
            binding = "Option+Shift+M",
            id = "assignFocusedWindowToScratchpad.1",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.2",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.2",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.3",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.3",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.4",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.4",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.5",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.5",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.6",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.6",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.7",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.7",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.8",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.8",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.9",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.9",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.10",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.10",
        },
        {
            binding = "Option+1",
            id = "switchWorkspace.0",
        },
        {
            binding = "Option+Shift+1",
            id = "moveToWorkspace.0",
        },
        {
            binding = "Option+2",
            id = "switchWorkspace.1",
        },
        {
            binding = "Option+Shift+2",
            id = "moveToWorkspace.1",
        },
        {
            binding = "Option+3",
            id = "switchWorkspace.2",
        },
        {
            binding = "Option+Shift+3",
            id = "moveToWorkspace.2",
        },
        {
            binding = "Option+4",
            id = "switchWorkspace.3",
        },
        {
            binding = "Option+Shift+4",
            id = "moveToWorkspace.3",
        },
        {
            binding = "Option+5",
            id = "switchWorkspace.4",
        },
        {
            binding = "Option+Shift+5",
            id = "moveToWorkspace.4",
        },
        {
            binding = "Option+6",
            id = "switchWorkspace.5",
        },
        {
            binding = "Option+Shift+6",
            id = "moveToWorkspace.5",
        },
        {
            binding = "Option+7",
            id = "switchWorkspace.6",
        },
        {
            binding = "Option+Shift+7",
            id = "moveToWorkspace.6",
        },
        {
            binding = "Option+8",
            id = "switchWorkspace.7",
        },
        {
            binding = "Option+Shift+8",
            id = "moveToWorkspace.7",
        },
        {
            binding = "Option+9",
            id = "switchWorkspace.8",
        },
        {
            binding = "Option+Shift+9",
            id = "moveToWorkspace.8",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.1",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.1",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.2",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.2",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.3",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.3",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.4",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.4",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.5",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.5",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.6",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.6",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.7",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.7",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.8",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.8",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.9",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.9",
        },
        {
            binding = "Control+Option+Tab",
            id = "workspaceBackAndForth",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspace.next",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspace.previous",
        },
        {
            binding = "Option+H",
            id = "focus.left",
        },
        {
            binding = "Option+J",
            id = "focus.down",
        },
        {
            binding = "Option+K",
            id = "focus.up",
        },
        {
            binding = "Option+L",
            id = "focus.right",
        },
        {
            binding = "Option+Tab",
            id = "focusPrevious",
        },
        {
            binding = "Unassigned",
            id = "focusDownOrLeft",
        },
        {
            binding = "Unassigned",
            id = "focusUpOrRight",
        },
        {
            binding = "Unassigned",
            id = "focusWindowTop",
        },
        {
            binding = "Unassigned",
            id = "focusWindowBottom",
        },
        {
            binding = "Unassigned",
            id = "focusWindowDownOrTop",
        },
        {
            binding = "Unassigned",
            id = "focusWindowUpOrBottom",
        },
        {
            binding = "Unassigned",
            id = "focusWindowOrWorkspaceDown",
        },
        {
            binding = "Unassigned",
            id = "focusWindowOrWorkspaceUp",
        },
        {
            binding = "Unassigned",
            id = "centerColumn",
        },
        {
            binding = "Unassigned",
            id = "centerVisibleColumns",
        },
        {
            binding = "Control+Option+Shift+Up Arrow",
            id = "moveWindowToWorkspaceUp",
        },
        {
            binding = "Control+Option+Shift+Down Arrow",
            id = "moveWindowToWorkspaceDown",
        },
        {
            binding = "Control+Option+Shift+Page Up",
            id = "moveColumnToWorkspaceUp",
        },
        {
            binding = "Control+Option+Shift+Page Down",
            id = "moveColumnToWorkspaceDown",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.0",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.1",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.2",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.3",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.4",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.5",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.6",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.7",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.8",
        },
        {
            binding = "Option+Shift+H",
            id = "move.left",
        },
        {
            binding = "Option+Shift+J",
            id = "move.down",
        },
        {
            binding = "Option+Shift+K",
            id = "move.up",
        },
        {
            binding = "Option+Shift+L",
            id = "move.right",
        },
        {
            binding = "Unassigned",
            id = "moveWindowDown",
        },
        {
            binding = "Unassigned",
            id = "moveWindowUp",
        },
        {
            binding = "Unassigned",
            id = "moveWindowDownOrToWorkspaceDown",
        },
        {
            binding = "Unassigned",
            id = "moveWindowUpOrToWorkspaceUp",
        },
        {
            binding = "Unassigned",
            id = "consumeWindowIntoColumn",
        },
        {
            binding = "Unassigned",
            id = "expelWindowFromColumn",
        },
        {
            binding = "Control+Command+Tab",
            id = "focusMonitorNext",
        },
        {
            binding = "Unassigned",
            id = "focusMonitorPrevious",
        },
        {
            binding = "Control+Command+Grave",
            id = "focusMonitorLast",
        },
        {
            binding = "Control+Option+Shift+H",
            id = "moveWorkspaceToMonitor.left",
        },
        {
            binding = "Control+Option+Shift+L",
            id = "moveWorkspaceToMonitor.right",
        },
        {
            binding = "Control+Option+Shift+K",
            id = "moveWorkspaceToMonitor.up",
        },
        {
            binding = "Control+Option+Shift+J",
            id = "moveWorkspaceToMonitor.down",
        },
        {
            binding = "Unassigned",
            id = "moveWindowToMonitor.left",
        },
        {
            binding = "Unassigned",
            id = "moveWindowToMonitor.right",
        },
        {
            binding = "Unassigned",
            id = "moveWindowToMonitor.up",
        },
        {
            binding = "Unassigned",
            id = "moveWindowToMonitor.down",
        },
        {
            binding = "Option+F",
            id = "toggleFullscreen",
        },
        {
            binding = "Option+Shift+F",
            id = "toggleNativeFullscreen",
        },
        {
            binding = "Control+Option+Shift+Left Arrow",
            id = "moveColumn.left",
        },
        {
            binding = "Control+Option+Shift+Right Arrow",
            id = "moveColumn.right",
        },
        {
            binding = "Unassigned",
            id = "moveColumn.up",
        },
        {
            binding = "Unassigned",
            id = "moveColumn.down",
        },
        {
            binding = "Control+Option+Home",
            id = "moveColumnToFirst",
        },
        {
            binding = "Control+Option+End",
            id = "moveColumnToLast",
        },
        {
            binding = "Option+Comma",
            id = "toggleColumnTabbed",
        },
        {
            binding = "Option+Home",
            id = "focusColumnFirst",
        },
        {
            binding = "Option+End",
            id = "focusColumnLast",
        },
        {
            binding = "Control+Option+1",
            id = "focusColumn.0",
        },
        {
            binding = "Control+Option+2",
            id = "focusColumn.1",
        },
        {
            binding = "Control+Option+3",
            id = "focusColumn.2",
        },
        {
            binding = "Control+Option+4",
            id = "focusColumn.3",
        },
        {
            binding = "Control+Option+5",
            id = "focusColumn.4",
        },
        {
            binding = "Control+Option+6",
            id = "focusColumn.5",
        },
        {
            binding = "Control+Option+7",
            id = "focusColumn.6",
        },
        {
            binding = "Control+Option+8",
            id = "focusColumn.7",
        },
        {
            binding = "Control+Option+9",
            id = "focusColumn.8",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.1",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.2",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.3",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.4",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.5",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.6",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.7",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.8",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.9",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.1",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.2",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.3",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.4",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.5",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.6",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.7",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.8",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.9",
        },
        {
            binding = "Option+Period",
            id = "cycleSizeForward",
        },
        {
            binding = "Unassigned",
            id = "cycleSizeBackward",
        },
        {
            binding = "Unassigned",
            id = "cycleWindowPrimarySpanForward",
        },
        {
            binding = "Unassigned",
            id = "cycleWindowPrimarySpanBackward",
        },
        {
            binding = "Unassigned",
            id = "cycleWindowSecondarySpanForward",
        },
        {
            binding = "Unassigned",
            id = "cycleWindowSecondarySpanBackward",
        },
        {
            binding = "Control+Option+Return",
            id = "toggleContainerFullPrimarySpan",
        },
        {
            binding = "Control+Option+F",
            id = "expandContainerToAvailablePrimarySpan",
        },
        {
            binding = "Control+Option+R",
            id = "resetWindowSecondarySpan",
        },
        {
            binding = "Option+Minus",
            id = "resizeContainerPrimarySpan.shrink",
        },
        {
            binding = "Option+Equal",
            id = "resizeContainerPrimarySpan.grow",
        },
        {
            binding = "Unassigned",
            id = "resizeWindowPrimarySpan.shrink",
        },
        {
            binding = "Unassigned",
            id = "resizeWindowPrimarySpan.grow",
        },
        {
            binding = "Control+Option+Shift+Minus",
            id = "resizeWindowSecondarySpan.shrink",
        },
        {
            binding = "Control+Option+Shift+Equal",
            id = "resizeWindowSecondarySpan.grow",
        },
        {
            binding = "Option+Shift+B",
            id = "balanceSizes",
        },
        {
            binding = "Unassigned",
            id = "moveToRoot",
        },
        {
            binding = "Option+Slash",
            id = "toggleSplit",
        },
        {
            binding = "Unassigned",
            id = "swapSplit",
        },
        {
            binding = "Unassigned",
            id = "setVisibleContainers.0",
        },
        {
            binding = "Unassigned",
            id = "setVisibleContainers.1",
        },
        {
            binding = "Unassigned",
            id = "setVisibleContainers.2",
        },
        {
            binding = "Unassigned",
            id = "setVisibleContainers.3",
        },
        {
            binding = "Unassigned",
            id = "setVisibleContainers.4",
        },
        {
            binding = "Unassigned",
            id = "setVisibleContainers.5",
        },
        {
            binding = "Unassigned",
            id = "resizeGrow.horizontal",
        },
        {
            binding = "Unassigned",
            id = "resizeGrow.vertical",
        },
        {
            binding = "Unassigned",
            id = "resizeShrink.horizontal",
        },
        {
            binding = "Unassigned",
            id = "resizeShrink.vertical",
        },
        {
            binding = "Option+Shift+Equal",
            id = "resizeFocusedWindow.grow",
        },
        {
            binding = "Option+Shift+Minus",
            id = "resizeFocusedWindow.shrink",
        },
        {
            binding = "Unassigned",
            id = "resizeInDirection.left",
        },
        {
            binding = "Unassigned",
            id = "resizeInDirection.right",
        },
        {
            binding = "Unassigned",
            id = "resizeInDirection.up",
        },
        {
            binding = "Unassigned",
            id = "resizeInDirection.down",
        },
        {
            binding = "Unassigned",
            id = "preselect.left",
        },
        {
            binding = "Unassigned",
            id = "preselect.right",
        },
        {
            binding = "Unassigned",
            id = "preselect.up",
        },
        {
            binding = "Unassigned",
            id = "preselect.down",
        },
        {
            binding = "Unassigned",
            id = "preselectClear",
        },
        {
            binding = "Unassigned",
            id = "volumeUp",
        },
        {
            binding = "Unassigned",
            id = "volumeDown",
        },
        {
            binding = "Unassigned",
            id = "volumeMute",
        },
        {
            binding = "Unassigned",
            id = "mediaPlayPause",
        },
        {
            binding = "Unassigned",
            id = "mediaNext",
        },
        {
            binding = "Unassigned",
            id = "mediaPrevious",
        },
        {
            binding = "Unassigned",
            id = "toggleShortcutPause",
        },
        {
            binding = "Unassigned",
            id = "beginPrefix",
        },
        {
            binding = "Unassigned",
            id = "toggleWindowMode",
        },
        {
            binding = "Unassigned",
            id = "exitKeyboardMode",
        },
        {
            binding = "Unassigned",
            id = "openShellApp.example",
        },
        {
            binding = "Unassigned",
            id = "newShellAppWindow.example",
        },
        {
            binding = "Option+Command+Z",
            id = "undo",
        },
        {
            binding = "Option+Shift+Command+Z",
            id = "redo",
        },
        {
            binding = "Default",
            id = "palette.mode.windows",
        },
        {
            binding = "Default",
            id = "palette.mode.menu",
        },
        {
            binding = "Default",
            id = "palette.mode.clipboard",
        },
        {
            binding = "Default",
            id = "palette.mode.commands",
        },
        {
            binding = "Default",
            id = "palette.mode.applications",
        },
        {
            binding = "Default",
            id = "palette.mode.files",
        },
        {
            binding = "Default",
            id = "palette.topHit.1",
        },
        {
            binding = "Default",
            id = "palette.topHit.2",
        },
        {
            binding = "Default",
            id = "palette.topHit.3",
        },
        {
            binding = "Default",
            id = "palette.nextGroup",
        },
        {
            binding = "Default",
            id = "palette.previousGroup",
        },
        {
            binding = "Default",
            id = "palette.nextResult",
        },
        {
            binding = "Default",
            id = "palette.previousResult",
        },
        {
            binding = "Default",
            id = "palette.togglePreview",
        },
        {
            binding = "Default",
            id = "palette.quickLook",
        },
        {
            binding = "Default",
            id = "palette.reveal",
        },
        {
            binding = "Default",
            id = "palette.alternate",
        },
        {
            binding = "Default",
            id = "palette.setMark",
        },
        {
            binding = "Default",
            id = "palette.removeMark",
        },
        {
            binding = "Default",
            id = "overview.nextDisplay",
        },
        {
            binding = "Default",
            id = "overview.previousDisplay",
        },
        {
            binding = "Default",
            id = "overview.nextSelection",
        },
        {
            binding = "Default",
            id = "overview.previousSelection",
        },
        {
            binding = "Default",
            id = "overview.closeSelection",
        },
        {
            binding = "Unassigned",
            id = "openCommandPalette",
        },
        {
            binding = "Unassigned",
            id = "openCommandPalette.windows",
        },
        {
            binding = "Unassigned",
            id = "openCommandPalette.menu",
        },
        {
            binding = "Unassigned",
            id = "openCommandPalette.clipboard",
        },
        {
            binding = "Unassigned",
            id = "openCommandPalette.commands",
        },
        {
            binding = "Unassigned",
            id = "openCommandPalette.applications",
        },
        {
            binding = "Unassigned",
            id = "openCommandPalette.files",
        },
        {
            binding = "Option+Shift+R",
            id = "raiseAllFloatingWindows",
        },
        {
            binding = "Unassigned",
            id = "toggleFloatingFocus",
        },
        {
            binding = "Unassigned",
            id = "rescueOffscreenWindows",
        },
        {
            binding = "Option+Shift+Space",
            id = "toggleFocusedWindowFloating",
        },
        {
            binding = "Option+Q",
            id = "closeFocusedWindow",
        },
        {
            binding = "Control+Option+M",
            id = "openMenuAnywhere",
        },
        {
            binding = "Unassigned",
            id = "openSettings",
        },
        {
            binding = "Unassigned",
            id = "setWindowMark",
        },
        {
            binding = "Unassigned",
            id = "removeWindowMark",
        },
        {
            binding = "Unassigned",
            id = "toggleWorkspaceBarVisibility",
        },
        {
            binding = "Unassigned",
            id = "toggleHiddenBarPanel",
        },
        {
            binding = "Option+Grave",
            id = "toggleQuakeTerminal",
        },
        {
            binding = "Control+Option+L",
            id = "toggleWorkspaceLayout",
        },
        {
            binding = "Option+Shift+Tab",
            id = "toggleOverview",
        },
        {
            binding = "Unassigned",
            id = "toggleSystemStats",
        },
        {
            binding = "Option+A",
            id = "switchWorkspace.10",
        },
        {
            binding = "Option+Shift+A",
            id = "moveToWorkspace.10",
        },
        {
            binding = "Option+C",
            id = "switchWorkspace.11",
        },
        {
            binding = "Option+Shift+C",
            id = "moveToWorkspace.11",
        },
        {
            binding = "Option+D",
            id = "switchWorkspace.12",
        },
        {
            binding = "Option+Shift+D",
            id = "moveToWorkspace.12",
        },
        {
            binding = "Option+N",
            id = "switchWorkspace.13",
        },
        {
            binding = "Option+Shift+N",
            id = "moveToWorkspace.13",
        },
        {
            binding = "Option+S",
            id = "switchWorkspace.14",
        },
        {
            binding = "Option+Shift+S",
            id = "moveToWorkspace.14",
        },
        {
            binding = "Option+W",
            id = "switchWorkspace.15",
        },
        {
            binding = "Option+Shift+W",
            id = "moveToWorkspace.15",
        },
        {
            binding = "Option+X",
            id = "switchWorkspace.16",
        },
        {
            binding = "Option+Shift+X",
            id = "moveToWorkspace.16",
        },
        {
            binding = "Option+Z",
            id = "switchWorkspace.17",
        },
        {
            binding = "Option+Shift+Z",
            id = "moveToWorkspace.17",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.10",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.11",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.12",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.13",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.14",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.15",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.16",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.17",
        },
    },
    island = {
        enabled = true,
    },
    keyboardModes = {},
    launcher = {
        appFolders = {},
        cliFolders = {},
        entries = {},
        shell = "system",
        shellExecutable = "",
        terminal = "terminal",
    },
    monitorBarOverrides = {},
    monitorDwindleOverrides = {
        {
            id = "666D0DA0-BDF2-4301-B892-8B47BE8E5F66",
            monitorDisplayUUID = "37D8832A-2D66-02CA-B9F7-8F30A301B230",
            monitorName = "Built-in Retina Display",
            singleWindowFit = "1500x920",
        },
        {
            id = "221B2D24-E23A-4C74-AF3E-1420431315FF",
            monitorDisplayUUID = "2EBFAA40-3303-44D9-8466-01AAB4B286A5",
            monitorName = "Studio Display (1)",
            singleWindowFit = "2660x1440",
        },
        {
            id = "6022ADC6-6F6D-4A42-9D07-AB38504A611C",
            monitorDisplayUUID = "5A4B5238-1F02-409B-B53C-A74391F61800",
            monitorName = "Studio Display (2)",
            singleWindowFit = "2660x1440",
        },
        {
            id = "50E7FA5D-E54A-48F3-9B72-7CD05E80063D",
            monitorDisplayUUID = "982B7801-0561-4638-9D74-36AF14B599F3",
            monitorName = "Studio Display XDR",
            singleWindowFit = "2400x1300",
        },
        {
            id = "9FD4A9E3-736F-4866-AD7A-A004CCA0C9CB",
            monitorDisplayUUID = "B5F2488F-64B8-47CB-898A-6380841F2C4D",
            monitorName = "",
            singleWindowFit = "1600x860",
        },
        {
            id = "99B740F7-D523-4076-9101-D604E9B41B3A",
            monitorDisplayUUID = "5346D07A-0CF1-46F2-92D9-DF5E34A0C0E8",
            monitorName = "Sidecar Display (AirPlay)",
            singleWindowFit = "2800x1150",
        },
        {
            id = "8889F67D-0A32-4E44-A3FD-48CF157DF15E",
            monitorDisplayUUID = "318DBC88-870E-46AC-9F91-13A76495C181",
            monitorName = "Studio Display XDR",
            singleWindowFit = "2130x1150",
        },
        {
            id = "00773898-F626-4DF2-85F0-EED6BC9B64CB",
            monitorDisplayUUID = "C839632D-4C6A-41D2-8DCC-F5B175FE7EAA",
            monitorName = "",
            singleWindowFit = "1600x860",
        },
        {
            id = "C1666C76-2450-4301-BDA4-28161295CEC0",
            monitorDisplayUUID = "8DEDF285-B0B2-49B2-A5B3-46EFC9C0E238",
            monitorName = "Blackmagic",
            singleWindowFit = "1600x860",
        },
        {
            id = "5EBA8C05-4F03-450D-8A5F-852A87A3D751",
            monitorDisplayUUID = "045E2DB0-2674-4E51-A9E8-3F434E68FC5E",
            monitorName = "GSV HDMI2.1",
            singleWindowFit = "1600x860",
        },
        {
            id = "9114F1B5-A36B-4700-8C03-0494090C2028",
            monitorDisplayUUID = "B237D210-2257-433A-AF5E-A859A1C6F7B0",
            monitorName = "ROG PG248Q",
            singleWindowFit = "1600x860",
        },
        {
            id = "A7CC5B57-7802-4970-BCC3-AB22C3FBB29D",
            monitorDisplayUUID = "C3ADD678-A280-46D0-A6B6-617B360CFCD3",
            monitorName = "Beam Stage",
            singleWindowFit = "3410x1840",
        },
        {
            id = "4EB57E77-2C6C-43D8-9444-916794FF19F4",
            monitorDisplayUUID = "0DD09A94-5349-4E00-B7EF-30447A0A10F2",
            monitorName = "Sidecar Display (AirPlay)",
            singleWindowFit = "1130x750",
        },
        {
            id = "FEEF9536-B161-49AA-B543-3426F92BD772",
            monitorDisplayUUID = "886DE5B7-5CD6-41BC-80CF-5BAA92BA0E0F",
            monitorName = "Studio Display",
            singleWindowFit = "2130x1150",
        },
        {
            id = "87B2D1A4-0C19-4435-8699-6A01BF5EC2FE",
            monitorDisplayUUID = "06751CCE-F6B3-4F3B-9585-8020351EB9DF",
            monitorName = "EPSON PJ",
            singleWindowFit = "1600x860",
        },
        {
            id = "FA58AAF9-AEFF-4AA1-9996-1530739A3566",
            monitorDisplayUUID = "186B4738-42DB-4079-9FF4-DAFD07C08236",
            monitorName = "LG TV",
            singleWindowFit = "1600x860",
        },
        {
            id = "9A87A45D-24BC-4521-9197-CF351FD182B1",
            monitorDisplayUUID = "57BEF4BF-36AD-4853-A8A9-BE26D3B504B8",
            monitorName = "Yealink MS",
            singleWindowFit = "1600x860",
        },
        {
            id = "2356D230-2422-4FE6-B452-091A97FC825A",
            monitorDisplayUUID = "21703C09-AC69-4DBE-A6F7-CFCB8E8A987B",
            monitorName = "Studio Display XDR",
            singleWindowFit = "2130x1150",
        },
        {
            id = "830E933C-5548-450D-8617-395841479280",
            monitorDisplayUUID = "6A6FF0D5-BCFA-4793-967E-662CE0EFCF05",
            monitorName = "Studio Display (2)",
            singleWindowFit = "2670x1440",
        },
        {
            id = "5DC021FF-6F7F-4C9C-8D16-03C54908E9C5",
            monitorDisplayUUID = "572941B4-9A19-4C2E-961F-7DE66B4EBB4B",
            monitorName = "Studio Display (1)",
            singleWindowFit = "2670x1440",
        },
    },
    monitorGapOverrides = {
        {
            id = "9C1E6F52-3B7A-4D8E-A1F0-5B2C7D9E4A11",
            monitorDisplayUUID = "2EBFAA40-3303-44D9-8466-01AAB4B286A5",
            monitorName = "Studio Display (1)",
            outerGapTop = 12,
        },
        {
            id = "9C1E6F52-3B7A-4D8E-A1F0-5B2C7D9E4A12",
            monitorDisplayUUID = "5A4B5238-1F02-409B-B53C-A74391F61800",
            monitorName = "Studio Display (2)",
            outerGapTop = 12,
        },
        {
            id = "5B8E28E9-11DB-41B7-BC08-6E3DE2D7FCC5",
            monitorDisplayUUID = "982B7801-0561-4638-9D74-36AF14B599F3",
            monitorName = "Studio Display XDR",
            outerGapTop = 80,
        },
        {
            id = "F926FB11-20B3-4AC4-9874-47671A605FBE",
            monitorDisplayUUID = "B5F2488F-64B8-47CB-898A-6380841F2C4D",
            monitorName = "",
            outerGapTop = 12,
        },
        {
            id = "958302A6-63C0-4B41-8341-A936E8F0BAC7",
            monitorDisplayUUID = "5346D07A-0CF1-46F2-92D9-DF5E34A0C0E8",
            monitorName = "Sidecar Display (AirPlay)",
            outerGapTop = 12,
        },
        {
            id = "F4D4764B-B148-4E84-8CE3-A253C01BFDC8",
            monitorDisplayUUID = "318DBC88-870E-46AC-9F91-13A76495C181",
            monitorName = "Studio Display XDR",
            outerGapTop = 80,
        },
        {
            id = "C1028D6F-43BE-4ADC-9192-FC3BE0E79265",
            monitorDisplayUUID = "C839632D-4C6A-41D2-8DCC-F5B175FE7EAA",
            monitorName = "",
            outerGapTop = 12,
        },
        {
            id = "8054A10D-C99E-42FE-98D8-4E7E3FCCEAFE",
            monitorDisplayUUID = "8DEDF285-B0B2-49B2-A5B3-46EFC9C0E238",
            monitorName = "Blackmagic",
            outerGapTop = 80,
        },
        {
            id = "AC024972-7473-4A7C-BE72-BAE79126E0DC",
            monitorDisplayUUID = "37D8832A-2D66-02CA-B9F7-8F30A301B230",
            monitorName = "Built-in Retina Display",
            outerGapTop = 50,
        },
        {
            id = "F7B01C71-DF14-48E6-A3D5-393CB2E1437C",
            monitorDisplayUUID = "045E2DB0-2674-4E51-A9E8-3F434E68FC5E",
            monitorName = "GSV HDMI2.1",
            outerGapTop = 80,
        },
        {
            id = "312F6305-C999-46C3-9DEF-B14171E962E3",
            monitorDisplayUUID = "B237D210-2257-433A-AF5E-A859A1C6F7B0",
            monitorName = "ROG PG248Q",
            outerGapTop = 80,
        },
        {
            id = "3E29A35E-693F-4A9A-8980-F093FA148C59",
            monitorDisplayUUID = "C3ADD678-A280-46D0-A6B6-617B360CFCD3",
            monitorName = "Beam Stage",
            outerGapTop = 80,
        },
        {
            id = "2A10A239-343D-4C31-9AE2-91F5B517D80E",
            monitorDisplayUUID = "0DD09A94-5349-4E00-B7EF-30447A0A10F2",
            monitorName = "Sidecar Display (AirPlay)",
            outerGapTop = 80,
        },
        {
            id = "D0E6A6C9-9B34-43D7-B666-0EB9A3DB4B4C",
            monitorDisplayUUID = "886DE5B7-5CD6-41BC-80CF-5BAA92BA0E0F",
            monitorName = "Studio Display",
            outerGapTop = 12,
        },
        {
            id = "47A2A328-6BD7-4DC7-A696-546FCA2C67FB",
            monitorDisplayUUID = "57BEF4BF-36AD-4853-A8A9-BE26D3B504B8",
            monitorName = "Yealink MS",
            outerGapTop = 80,
        },
    },
    monitorNiriOverrides = {},
    monitorOrientationOverrides = {},
    mouseWarp = {
        constrainToArrangement = false,
        crossingAlignment = "proportional",
        enabled = true,
        margin = 1,
    },
    niri = {
        allowOverscroll = false,
        alwaysCenterSingleColumn = true,
        centerFocusedColumn = "never",
        containerPrimarySpanPresets = {
            0.3333333333333333,
            0.5,
            0.6666666666666666,
        },
        defaultContainerPrimarySpan = 0.5,
        edgeGaps = true,
        edgePeekPercent = 0,
        fitToVisibleContainerCount = false,
        infiniteLoop = false,
        keepExistingWindowWidth = false,
        keepSizeOnUnstack = false,
        keepSizesOnDisplayMove = false,
        keepSizesOnSettingsChange = false,
        keepStripEndsOnScreen = false,
        moveWindowStacksIntoColumn = true,
        overscrollVisibleStripPercent = 5,
        resizeStepPercent = 5,
        shrinkToFit = false,
        singleWindowFit = "fill",
        visibleContainerCount = 2,
    },
    overview = {
        backdrop = {
            alpha = 0,
            blue = 0.08,
            green = 0.05,
            red = 0.05,
        },
        enabled = true,
        invertScrollDirection = false,
        matchFocusBorder = true,
        mouseScrollSpeed = 1,
        windowBorders = {
            hovered = {
                alpha = 1,
                blue = 1,
                green = 0.6,
                red = 0.4,
            },
            normal = {
                alpha = 0.5,
                blue = 0.35,
                green = 0.3,
                red = 0.3,
            },
            selected = {
                alpha = 1,
                blue = 0.4,
                green = 0.8,
                red = 0.3,
            },
        },
        zoom = 1,
    },
    quakeTerminal = {
        animationDuration = 0.1,
        autoHide = false,
        backgroundBlurRadius = 0,
        backgroundEffect = "glassClear",
        enabled = true,
        heightPercent = 65,
        monitorMode = "focusedWindow",
        opacity = 0.85,
        position = "bottom",
        provider = "ghostty",
        widthPercent = 80,
    },
    routing = {
        arrangements = {},
        mode = "macOS",
    },
    scratchpads = {
        labels = {
            ["1"] = "Comms",
        },
    },
    shellPermissions = {
        programs = {},
        services = {
            lyrics = true,
            weather = true,
        },
        widgets = {},
    },
    statusBar = {
        enabled = true,
        showAppNames = false,
        showIcon = true,
        showLayout = false,
        showWorkspaceName = true,
        useWorkspaceId = false,
    },
    statusMenu = {
        hiddenControls = {},
        hiddenMenuItems = {},
        showControlHelp = true,
        showControls = true,
        showMenuItems = true,
    },
    windowSwitcher = {
        commandTab = "activeWorkspace",
        enabled = false,
        optionTab = "allWorkspaces",
        order = "omniLayout",
        scope = "allWorkspaces",
        showFooter = true,
    },
    workspaceBar = {
        autoHide = true,
        autoHideHideDelayMilliseconds = 0,
        autoHideRevealDelayMilliseconds = 0,
        backgroundOpacity = 0.1,
        deduplicateAppIcons = false,
        edgeReveal = true,
        enabled = true,
        excludedBundleIDs = {},
        fullWidth = false,
        fullWidthIgnoresDock = false,
        fullWidthNotchMode = "rightOfNotch",
        height = 28,
        hideEmptyWorkspaces = true,
        hideInNativeFullscreen = false,
        hoverPreviewsEnabled = true,
        iconOverrides = {},
        notchActiveZoneWidth = 180,
        notchMode = "fillLeftOfNotch",
        notificationBadgeRefreshIntervalSeconds = 5,
        notificationBadges = "off",
        position = "belowMenuBar",
        reserveLayoutSpace = false,
        revealHoldMilliseconds = 200,
        revealModifier = "off",
        showAccentHighlights = true,
        showFloatingWindows = false,
        showItemBackgrounds = true,
        showLabels = true,
        solidBlackBackground = false,
        systemStatsButton = false,
        transparentBackground = false,
        windowLevel = "floating",
        xOffset = 0,
        yOffset = 0,
    },
    workspaces = {
        {
            id = "E5D6C2B4-F906-456D-87E0-44C3E59D39F0",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "1",
        },
        {
            id = "8CA00878-69B1-45B7-9B4F-CF7B0F3FB307",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "2",
        },
        {
            id = "2177B755-89F4-4B65-A668-13A0DA1D1A4D",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "3",
        },
        {
            id = "ABD48896-C98E-4AA4-8337-CCE355D5F197",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "4",
        },
        {
            id = "C488DF6A-4552-4F37-A8BA-5A2B372D882B",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "5",
        },
        {
            id = "B6456373-B48F-47FA-9411-FD31BC6A2592",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "6",
        },
        {
            id = "536CF138-4EBA-41CF-927B-6018AF2041DF",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "7",
        },
        {
            id = "7922CF60-B018-41A7-82E3-695A0E169DF4",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "8",
        },
        {
            id = "8D4D711C-2B2F-4FEC-86BF-FA952037738A",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "9",
        },
        {
            displayName = "A",
            id = "AD36F001-C57E-41A5-AC1D-DF5249D007F0",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "11",
        },
        {
            displayName = "C",
            id = "454CECD4-5E9D-4ED1-95D7-979D48817F5F",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "12",
        },
        {
            displayName = "D",
            id = "BEB842B5-E894-4791-9FD1-397C3CDD3538",
            layoutType = "dwindle",
            monitorAssignment = {
                type = "main",
            },
            name = "13",
        },
        {
            displayName = "N",
            id = "248AA883-2261-4D45-943C-79C0E46A232B",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "14",
        },
        {
            displayName = "S",
            id = "8B8C45D6-CE9E-41D9-BD50-BE4989D5E3DE",
            layoutType = "dwindle",
            monitorAssignment = {
                type = "main",
            },
            name = "15",
        },
        {
            displayName = "W",
            id = "5953F2BF-A378-4266-91B2-287174C4FA4D",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "16",
        },
        {
            displayName = "X",
            id = "A7D5E104-6985-4516-8ED5-07F144F2A33D",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "17",
        },
        {
            displayName = "Z",
            id = "0E18F6B0-345A-4078-8B21-33641F07A861",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "18",
        },
    },
}
return settings
