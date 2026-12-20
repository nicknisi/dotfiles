pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "lib/NightLight.js" as Rules
import qs.Kit as Kit
import qs.Panels.Sheets

// A regular toplevel shared by every screen and bar mode. Only navigation
// belongs to this window. Device pages use the same services as Control Center.
FloatingWindow {
    id: win

    required property var shellServices
    property int page: 0
    readonly property var pages: [
        { title: "Bar & island", icon: "barPill" },
        { title: "Screen & motion", icon: "monitor" },
        { title: "Night light", icon: "moon" },
        { title: "Session", icon: "shield" },
        { title: "Profile picture", icon: "user", sheet: "Face" },
        { title: "Wi-Fi", icon: "wifi", sheet: "Wifi", separator: true },
        { title: "Bluetooth", icon: "bt", sheet: "Bluetooth" },
        { title: "Tailscale", icon: "tailscale", sheet: "Tailscale" },
        { title: "Sound & mic", icon: "vol", sheet: "Sound" },
        { title: "Display", icon: "sun", sheet: "Display" },
        { title: "Battery", icon: "battery", sheet: "Battery" },
        { title: "Keep awake", icon: "coffee", sheet: "KeepAwake" }
    ]
    readonly property string sheet: pages[page].sheet ?? ""
    readonly property bool island: Prefs.barMode === "island"
    readonly property bool compact: width < 680

    title: "System Settings"
    // A compositor close hides the backing window without clearing the visibility request.
    onClosed: win.visible = false
    visible: false
    implicitWidth: 804
    implicitHeight: 520
    minimumSize: Qt.size(610, 365)
    color: Tokens.surface

    Connections {
        target: VisorSettings
        function onRequested() {
            if (win.shellServices?.polkitFlow) return;
            if (win.visible) {
                win.minimized = false;
                // Wayland activation also raises a window on another workspace.
                const existing = ToplevelManager.toplevels.values.find(t => t.appId === "org.quickshell" && t.title === win.title);
                if (existing) existing.activate();
                else win.contentItem.Window.window?.requestActivate();
            } else {
                win.visible = true;
            }
        }
    }

    function titleCase(value: string): string {
        return value.charAt(0).toUpperCase() + value.slice(1);
    }

    component Label: Text {
        textFormat: Text.PlainText
        font.family: "Adwaita Sans"
        font.pixelSize: 13
        color: Tokens.fg
    }
    component Caption: Label {
        font.pixelSize: 12
        color: Tokens.inkDim
        wrapMode: Text.WordWrap
        Layout.fillWidth: true
    }
    component Section: Caption {
        font.pixelSize: 11
        font.weight: Font.Medium
        font.letterSpacing: 0.66
        font.capitalization: Font.AllUppercase
        Layout.topMargin: 7
    }
    component Setting: RowLayout {
        id: setting
        required property string title
        property string hint: ""
        Layout.fillWidth: true
        Layout.minimumHeight: 42
        spacing: 12
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Label { text: setting.title }
            Caption { visible: text !== ""; text: setting.hint }
        }
    }
    component Rule: Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: Tokens.hairline
    }

    // The selection comes from the service, never the last button pressed.
    component Choices: GridLayout {
        id: group
        required property string key
        required property var options
        required property string selected
        property var labels: ({})
        property var icons: []
        signal picked(string value)

        columns: options.length
        rowSpacing: 6
        columnSpacing: 6
        uniformCellWidths: true
        Layout.fillWidth: true
        Repeater {
            model: group.options
            Kit.PillButton {
                required property string modelData
                required property int index
                readonly property bool current: group.selected === modelData
                objectName: group.key + "-" + modelData
                Layout.fillWidth: true
                size: 35
                padX: 4
                radius: 9
                text: group.labels[modelData] ?? win.titleCase(modelData)
                icon: group.icons[index] ?? ""
                color: current ? Tokens.accentTint : Tokens.fillLow
                ink: current ? Tokens.accent : Tokens.fg
                border.width: current ? 1 : 0
                border.color: Tokens.accentA35
                Accessible.role: Accessible.RadioButton
                Accessible.checkable: true
                Accessible.checked: current
                onClicked: group.picked(modelData)
            }
        }
    }

    component TimeSetting: Setting {
        id: clock
        required property string field
        readonly property string saved: field === "from" ? NightLight.from : NightLight.to
        property string error: ""
        title: field === "from" ? "From" : "To"
        hint: error
        Layout.fillWidth: true
        function step(delta: int): void {
            clock.error = "";
            NightLight.stepTime(field, delta);
        }

        Kit.PillButton {
            icon: "minus"
            size: 30
            padX: 7
            Accessible.name: clock.title + ", 30 minutes earlier"
            onClicked: clock.step(-1)
        }
        Controls.TextField {
            id: timeInput
            objectName: "time-" + clock.field
            Accessible.name: clock.title + " time, HH:MM"
            Layout.preferredWidth: 82
            horizontalAlignment: TextInput.AlignHCenter
            font.family: "Monaspace Argon"
            font.pixelSize: 13
            color: Tokens.fg
            selectionColor: Tokens.accent
            selectedTextColor: Tokens.onAccent
            background: Rectangle {
                radius: 8
                color: Tokens.fillLow
                border.color: timeInput.activeFocus ? Tokens.accent : Tokens.hairline
            }
            text: clock.saved
            maximumLength: 5
            selectByMouse: true
            onTextEdited: clock.error = ""
            onEditingFinished: {
                if (text === clock.saved) return;
                const result = text === "" ? "Use HH:MM"
                    : NightLight.setSchedule("custom", clock.field === "from" ? text : "", clock.field === "to" ? text : "");
                clock.error = result === "ok" ? "" : result.replace(/^error: /, "");
                text = Qt.binding(() => clock.saved);
            }
            Keys.onUpPressed: clock.step(1)
            Keys.onDownPressed: clock.step(-1)
        }
        Kit.PillButton {
            icon: "plus"
            size: 30
            padX: 7
            Accessible.name: clock.title + ", 30 minutes later"
            onClicked: clock.step(1)
        }
    }

    component SettingsNightLight: ColumnLayout {
        property bool active: false
        onActiveChanged: if (active) NightLight.refresh()
        spacing: 10

        Setting {
            title: "Night light"
            hint: !NightLight.available ? NightLight.refusal().replace(/^error: /, "")
                : NightLight.overridden ? "Override ends at " + Rules.clock(Prefs.nightLightUntil)
                : NightLight.schedule === "custom" ? "Following schedule" : "Manual"
            Kit.Switch {
                objectName: "nightLight"
                label: "Night light"
                checked: NightLight.active
                enabled: NightLight.available
                onToggled: on => NightLight.setOn(on)
            }
        }
        Kit.PillButton {
            visible: NightLight.reason === "stopped" && NightLight.live
            text: "Start hyprsunset"
            onClicked: NightLight.startDaemon()
        }
        Kit.PillButton {
            objectName: "resumeSchedule"
            visible: NightLight.overridden
            text: "Resume schedule"
            onClicked: NightLight.setSchedule("custom", "", "")
        }
        Setting {
            title: "Warmth"
            hint: "Warmer to the right"
            Kit.Slider {
                objectName: "warmth"
                label: "Warmth"
                Layout.preferredWidth: win.compact ? 118 : 170
                value: Rules.fraction(NightLight.temperature)
                stepSize: Rules.FRACTION_STEP
                onMoved: v => NightLight.setTemperature(Rules.fromFraction(v))
            }
            Label { text: NightLight.temperature + " K"; Layout.preferredWidth: 55 }
        }
        Rule {}
        Setting {
            title: "Schedule"
            hint: "Local time"
            Choices {
                key: "schedule"
                options: Rules.SCHEDULES
                Layout.fillWidth: false
                Layout.preferredWidth: 168
                selected: NightLight.schedule
                onPicked: value => NightLight.setSchedule(value, "", "")
            }
        }
        TimeSetting { field: "from"; visible: NightLight.schedule === "custom" }
        TimeSetting { field: "to"; visible: NightLight.schedule === "custom" }
        Caption {
            text: NightLight.schedule === "custom"
                ? "The switch overrides the schedule until the next boundary. Changing times clears the override."
                : "Choose Custom to turn Night light on and off at set times."
        }
    }

    component SettingsSession: ColumnLayout {
        id: session
        required property var services
        property bool active: false
        property bool confirming: false
        readonly property bool blocked: Fixture.dryRun || !services || !!services.polkitFlow
        spacing: 10

        // Never replace the session's authentication agent automatically.
        // Check the packaged agent on entry and again before opting in.
        onActiveChanged: {
            confirming = false;
            if (active && !blocked && !Prefs.polkitAgent) agentCheck.running = true;
        }
        onBlockedChanged: confirming = false
        Connections {
            target: Prefs
            function onPolkitAgentChanged() { session.confirming = false }
        }
        Process {
            id: agentCheck
            property bool ready: false
            command: ["systemctl", "--user", "show", "hyprpolkitagent.service", "-p", "ActiveState", "-p", "UnitFileState", "-p", "LoadState"]
            stdout: StdioCollector { id: agentStatus }
            onExited: code => {
                const state = agentStatus.text;
                ready = code === 0 && /^ActiveState=inactive$/m.test(state)
                    && /^(UnitFileState=(disabled|masked)|LoadState=not-found)$/m.test(state);
                if (ready && session.active && session.confirming && !session.blocked)
                    Prefs.setPolkitAgent(true);
                session.confirming = false;
            }
        }

        Section { text: "Notifications" }
        Setting {
            title: "Do not disturb"
            hint: "Silence notification banners."
            Kit.Switch {
                objectName: "dnd"
                label: "Do not disturb"
                checked: NotificationState.dnd
                onToggled: on => NotificationState.dnd = on
            }
        }
        Rule {}
        Section { text: "Advanced · Authentication" }
        Setting {
            title: "Use Visor for polkit prompts"
            hint: session.blocked ? "Unavailable in a dry run or during authentication."
                : agentCheck.running ? "Checking the current agent…"
                : Prefs.polkitAgent ? (session.services?.polkitAgent?.isRegistered ? "Registered" : "Not registered. Check for another agent.")
                : agentCheck.ready ? "Only one authentication agent can be registered."
                : "Check that hyprpolkitagent is stopped and disabled, then reopen this page."
            Kit.Switch {
                objectName: "polkitAgent"
                label: "Use Visor for polkit prompts"
                checked: Prefs.polkitAgent
                enabled: !session.blocked && !agentCheck.running && (checked || agentCheck.ready)
                onToggled: session.confirming = !session.confirming
            }
        }
        Caption {
            visible: session.confirming
            text: Prefs.polkitAgent ? "You will need another agent for authentication prompts. Turn Visor’s agent off?"
                : "Only continue if no other polkit agent is running. Enable Visor’s agent?"
        }
        RowLayout {
            visible: session.confirming
            Kit.PillButton {
                text: "Cancel"
                onClicked: session.confirming = false
            }
            Kit.PillButton {
                text: Prefs.polkitAgent ? "Turn off" : "Enable"
                enabled: !session.blocked && !agentCheck.running
                onClicked: {
                    if (Prefs.polkitAgent) Prefs.setPolkitAgent(false);
                    else agentCheck.running = true;
                }
            }
        }
    }

    Item {
        id: body
        anchors.fill: parent
        enabled: Prefs.loaded
        Shortcut {
            sequences: [StandardKey.Close]
            enabled: win.visible
            onActivated: win.visible = false
        }

        RowLayout {
            id: titleBar
            anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 16; rightMargin: 12 }
            height: 46
            spacing: 9
            Kit.Icon { name: "settings"; size: 16; color: Tokens.fg }
            Label { text: win.title; font.weight: Font.DemiBold; Layout.fillWidth: true }
            Kit.PillButton {
                id: closeButton
                objectName: "closeSettings"
                icon: "x"
                size: 28
                padX: 6
                tone: "quiet"
                Accessible.name: "Close Settings"
                onClicked: win.visible = false
            }
        }
        MouseArea {
            anchors { left: parent.left; right: parent.right; top: parent.top; rightMargin: closeButton.width + 20 }
            height: titleBar.height
            onPressed: win.startSystemMove()
        }
        Rectangle { anchors.top: titleBar.bottom; width: parent.width; height: 1; color: Tokens.hairline }

        Flickable {
            id: nav
            anchors { left: parent.left; top: titleBar.bottom; bottom: parent.bottom; margins: 8 }
            width: win.compact ? 140 : 164
            contentHeight: tabs.implicitHeight + 8
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick
            Controls.ScrollBar.vertical: Controls.ScrollBar {
                policy: nav.contentHeight > nav.height ? Controls.ScrollBar.AlwaysOn : Controls.ScrollBar.AlwaysOff
            }

            function reveal(tab) {
                if (tab.y < contentY) contentY = tab.y;
                else if (tab.y + tab.height + 8 > contentY + height)
                    contentY = tab.y + tab.height + 8 - height;
            }
            onHeightChanged: if (navTabs.itemAt(win.page)) reveal(navTabs.itemAt(win.page))

            ColumnLayout {
                id: tabs
                x: 4
                y: 4
                width: nav.width - 8
                spacing: 2
                Repeater {
                    id: navTabs
                    model: win.pages
                    BarChip {
                        id: tab
                        required property int index
                        required property var modelData
                        text: modelData.title
                        objectName: "settingsPage-" + index
                        Layout.fillWidth: true
                        implicitHeight: 34
                        Layout.topMargin: modelData.separator ? 12 : 0
                        onActiveFocusChanged: if (activeFocus) nav.reveal(tab)
                        onScrolled: delta => nav.contentY = Math.max(0, Math.min(nav.contentHeight - nav.height, nav.contentY - delta * 0.35))
                        Rectangle {
                            parent: tab.background
                            visible: tab.modelData.separator === true
                            width: parent.width
                            y: -7
                            height: 1
                            color: Tokens.hairline
                        }
                        highlighted: win.page === index
                        Accessible.role: Accessible.PageTab
                        Accessible.selected: highlighted
                        onClicked: win.page = index
                        Kit.Icon {
                            name: tab.modelData.icon
                            size: 16
                            color: tab.highlighted ? Tokens.accent : Tokens.fg
                        }
                        Label {
                            text: tab.text
                            font.pixelSize: win.compact ? 12 : 13
                            font.weight: Font.Medium
                            color: tab.highlighted ? Tokens.accent : Tokens.fg
                            Layout.fillWidth: true
                        }
                    }
                }
            }
        }
        Rectangle {
            id: divider
            anchors { top: titleBar.bottom; bottom: parent.bottom; left: nav.right; leftMargin: 8 }
            width: 1
            color: Tokens.hairline
        }
        // Only the selected page needs a scanner, a pairing agent or a password field.
        Loader {
            id: device
            anchors { left: divider.right; right: parent.right; top: titleBar.bottom; bottom: parent.bottom; margins: 16 }
            anchors.leftMargin: content.x
            anchors.rightMargin: content.x
            active: win.visible && !win.minimized && win.sheet !== ""
            source: win.sheet ? Qt.resolvedUrl("Panels/Sheets/" + win.sheet + "Sheet.qml") : ""
            onLoaded: {
                item.inSettings = true;
                item.monitor = Qt.binding(() => win.screen);
                item.shown = true;
                item.forceActiveFocus();
            }
            Connections {
                target: device.item
                function onBack() { navTabs.itemAt(win.page).forceActiveFocus(Qt.BacktabFocusReason) }
            }
        }
        Flickable {
            id: scroll
            visible: win.sheet === ""
            anchors { left: divider.right; right: parent.right; top: titleBar.bottom; bottom: parent.bottom }
            contentHeight: content.implicitHeight + 32
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick
            Controls.ScrollBar.vertical: Controls.ScrollBar {}
            // Keep tab stops reachable even at minimum height.
            readonly property Item focused: Window.activeFocusItem
            onFocusedChanged: {
                let ancestor = focused;
                while (ancestor && ancestor !== content) ancestor = ancestor.parent;
                if (!ancestor) return;
                const y = focused.mapToItem(contentItem, 0, 0).y;
                if (y < contentY + 5) contentY = Math.max(0, y - 5);
                else if (y + focused.height + 5 > contentY + height) contentY = y + focused.height + 5 - height;
            }

            ColumnLayout {
                id: content
                x: win.compact ? 15 : 23
                y: 16
                width: scroll.width - 2 * x
                spacing: 8
                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        text: win.pages[win.page].title
                        font.pixelSize: 19
                        font.weight: Font.DemiBold
                        Layout.fillWidth: true
                    }
                    Kit.Chip {
                        visible: win.page === 0
                        text: win.island ? "Top centre · " + win.titleCase(Prefs.islandForm) : win.titleCase(Prefs.barMode) + " · " + win.titleCase(Prefs.edge)
                    }
                }

                ColumnLayout {
                    visible: win.page === 0
                    Layout.fillWidth: true
                    spacing: 7
                    Section { text: "Bar layout" }
                    Choices {
                        key: "mode"
                        options: Prefs.barModes
                        labels: ({ full: "Full bar" })
                        icons: win.compact ? [] : ["barPill", "barFull", "barRail", "sparkle"]
                        selected: Prefs.barMode
                        onPicked: value => Prefs.setBarMode(value)
                    }
                    Section { text: win.island ? "Return edge for Pill" : "Screen edge" }
                    Choices {
                        key: "edge"
                        options: ["top", "bottom", "left", "right"]
                        selected: win.island ? Prefs.storedEdge : Prefs.edge
                        onPicked: value => Prefs.setEdge(value)
                    }
                    Caption {
                        text: {
                            if (win.island) return "Island stays top centre. Pill will return to the " + Prefs.storedEdge + " edge.";
                            if (Prefs.barMode === "pill") return "Move the pill to any screen edge.";
                            const saved = Prefs.edge === Prefs.storedEdge ? "" : "Remembered: " + Prefs.storedEdge + ". ";
                            return saved + (Prefs.barMode === "full" ? "Moving to a side switches to Rail." : "Moving to Top or Bottom switches to Full bar.");
                        }
                    }
                    Setting {
                        title: "Translucent bar"
                        hint: "Applies to Pill, Full bar and Rail."
                        Kit.Switch {
                            objectName: "translucent"
                            label: "Translucent bar"
                            checked: Prefs.translucent
                            onToggled: on => { if (on !== Prefs.translucent) Prefs.toggleTranslucent(); }
                        }
                    }
                    Rule {}
                    Setting {
                        title: "Island form"
                        hint: !win.island ? "Saved for the next time you use Island." : Prefs.islandForm === "float" ? "8 px below the top" : "Flush with the top"
                        Choices {
                            key: "form"
                            Layout.fillWidth: false
                            Layout.preferredWidth: 168
                            options: Prefs.islandForms
                            selected: Prefs.islandForm
                            onPicked: value => Prefs.setIslandForm(value)
                        }
                    }
                    Section { text: "Island look" }
                    Choices {
                        key: "look"
                        columns: 3
                        options: Look.names
                        labels: ({ liner: "Liner Notes" })
                        icons: ["sparkle", "terminal", "window", "gamepad", "pen", "music"]
                        selected: Prefs.look
                        onPicked: value => Look.set(value)
                    }
                    Caption {
                        visible: Look.current !== Prefs.look
                        text: "This look needs a dark theme. Showing Crew instead."
                    }
                }

                ColumnLayout {
                    visible: win.page === 1
                    Layout.fillWidth: true
                    spacing: 10
                    Section { text: "Screen corners" }
                    Setting {
                        title: "Round screen corners"
                        hint: "A black edge on every screen."
                        Kit.Switch {
                            objectName: "screenCorners"
                            label: "Round screen corners"
                            checked: Prefs.screenCorners
                            onToggled: on => Prefs.setScreenCorners(on)
                        }
                    }
                    Setting {
                        title: "Corner radius"
                        hint: Prefs.screenCornerRadii.join(" to ") + " logical pixels"
                        Kit.Slider {
                            objectName: "cornerRadius"
                            label: "Corner radius"
                            Layout.preferredWidth: win.compact ? 118 : 170
                            enabled: Prefs.screenCorners
                            opacity: enabled ? 1 : 0.45
                            readonly property int low: Prefs.screenCornerRadii[0]
                            readonly property int span: Prefs.screenCornerRadii[1] - low
                            stepSize: 1 / span
                            value: (Prefs.screenCornerRadius - low) / span
                            onMoved: v => Prefs.setScreenCornerRadius(low + Math.round(v * span))
                        }
                        Label { text: Prefs.screenCornerRadius + " px"; Layout.preferredWidth: 44 }
                    }
                    Rule {}
                    Section { text: "Motion profile" }
                    Choices {
                        key: "motion"
                        options: Prefs.motions
                        selected: Prefs.motion
                        onPicked: value => Prefs.setMotion(value)
                    }
                    Setting {
                        title: "Reduce motion"
                        hint: "Pause animations without changing the selected profile."
                        Kit.Switch {
                            objectName: "reducedMotion"
                            label: "Reduce motion"
                            checked: Prefs.reducedMotion
                            onToggled: on => Prefs.setReducedMotion(on)
                        }
                    }
                    Caption {
                        text: Motion.reduced ? "Morphs and ambient loops are off." : "Morph duration: " + Motion.spatial + " ms"
                    }
                }

                SettingsNightLight {
                    visible: win.page === 2
                    Layout.fillWidth: true
                    active: win.visible && visible
                }
                SettingsSession {
                    visible: win.page === 3
                    Layout.fillWidth: true
                    active: win.visible && visible
                    services: win.shellServices
                }
            }
        }

        // Hand resizing to the compositor, including the four corners.
        Repeater {
            model: [Qt.LeftEdge, Qt.RightEdge, Qt.TopEdge, Qt.BottomEdge,
                Qt.TopEdge | Qt.LeftEdge, Qt.BottomEdge | Qt.RightEdge,
                Qt.TopEdge | Qt.RightEdge, Qt.BottomEdge | Qt.LeftEdge]
            MouseArea {
                required property int modelData
                required property int index
                readonly property bool corner: index >= 4
                width: corner ? 10 : modelData & (Qt.LeftEdge | Qt.RightEdge) ? 5 : body.width
                height: corner ? 10 : modelData & (Qt.TopEdge | Qt.BottomEdge) ? 5 : body.height
                x: modelData & Qt.RightEdge ? body.width - width : 0
                y: modelData & Qt.BottomEdge ? body.height - height : 0
                cursorShape: [Qt.SizeHorCursor, Qt.SizeVerCursor, Qt.SizeFDiagCursor, Qt.SizeBDiagCursor][Math.floor(index / 2)]
                onPressed: win.startSystemResize(modelData)
            }
        }
    }
    onPageChanged: scroll.contentY = 0
}
