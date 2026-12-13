import QtQuick
import Quickshell
import "lib/Dictation.js" as Dictation

// UI routing only. launcher/tests/integrations_voice.py exercises the real Hex backend.
ShellRoot {
    id: test
    property int step: 0
    QtObject {
        id: voice
        property string daemonState: "idle"
        readonly property bool daemonListening: daemonState === "recording"
        property bool active: false
        property bool osdSuppressed: false
        property real level: 0.3
        property var history: [0.1, 0.3, 0.5]
    }
    readonly property string phase: Dictation.phase(voice)
    readonly property bool popup: Dictation.surface(phase, "pill") === "osd"
    readonly property bool island: Dictation.surface(phase, "island") === "island"
    FloatingWindow {
        implicitWidth: 440
        implicitHeight: 100
        DictationCard {
            id: card
            anchors.fill: parent
            voice: voice
            phase: voice.daemonListening ? "listening" : "transcribing"
            label: test.phase === "listening" ? "Listening…" : "Finishing transcript…"
            shown: test.popup
        }
    }
    function check(value, message) { if (!value) throw new Error(message) }
    function routes(shown, message) {
        check(popup === shown && island === shown, message)
        check(Dictation.surface(phase, "full") === (shown ? "osd" : ""), "full bar routing")
        check(Dictation.surface(phase, "rail") === (shown ? "osd" : ""), "rail routing")
    }
    Timer {
        interval: 25; running: true; repeat: true
        onTriggered: {
            try {
                if (test.step === 0) {
                    test.routes(false, "idle hidden")
                    test.check(Dictation.clock(3400) === "0:03" && Dictation.clock(62000) === "1:02", "elapsed")
                    voice.daemonState = "recording"
                } else if (test.step === 1) {
                    test.routes(true, "desktop recording shown")
                    test.check(card.phase === "listening" && voice.history.length > 0, "waveform data")
                    voice.active = true; voice.osdSuppressed = true
                } else if (test.step === 2) {
                    test.routes(false, "launcher recording has no duplicate overlay")
                    voice.active = false; voice.osdSuppressed = false; voice.daemonState = "transcribing"
                } else if (test.step === 3) {
                    test.routes(true, "desktop transcription shown")
                    test.check(card.label === "Finishing transcript…", "finishing label")
                    voice.daemonState = ""
                } else {
                    test.routes(false, "stopped or unavailable hidden")
                    console.log("DICTATION_OSD_PASS"); Qt.quit()
                }
                test.step++
            } catch (error) { console.error("DICTATION_OSD_FAIL:", error.message); Qt.quit() }
        }
    }
}
