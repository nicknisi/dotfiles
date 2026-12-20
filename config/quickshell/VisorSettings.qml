pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// One request path from both Control Center hosts, Appearance and the launcher.
// Complete the click and release the popup's keyboard grab before showing.
Singleton {
    id: root
    signal requested()
    // A mode or scale change should refresh every open view of that output.
    signal displayChanged(string output)

    function open(): void { Qt.callLater(root.requested) }

    IpcHandler {
        target: "settings"
        function open(): void { root.open() }
    }
}
