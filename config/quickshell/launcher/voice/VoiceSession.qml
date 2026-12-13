import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// One Hex-owned microphone session shared by launcher queries and desktop dictation.
// API recordings never paste; only the desktop result goes to ClipboardTransfer.
Item {
  id: root
  property var host: null
  property string discoveryPath: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/hex/local-api.json"
  property var endpoint: null
  property var sessionEndpoint: null
  property bool detected: false
  property string version: ""
  property string phase: "idle"
  property string target: "launcher"
  property var focusedWindow: ToplevelManager.activeToplevel
  property var destination: null
  readonly property bool busy: phase !== "idle"
  readonly property bool active: busy && target === "launcher"
  readonly property string daemonState: !detected ? "" : phase === "starting" || phase === "listening" ? "recording" : phase === "transcribing" || phase === "pasting" ? "transcribing" : "idle"
  readonly property bool daemonRunning: detected
  readonly property bool daemonListening: daemonState === "recording"
  readonly property bool osdSuppressed: target !== "desktop"
  property real level: 0
  property real peak: 0
  property var history: []
  property string liveText: ""
  property double sessionId: 0
  property string ownerToken: ""
  property bool stopWhenStarted: false
  property bool cancelWhenStarted: false
  readonly property bool settling: startRequest.running || finishRequest.running || cancelRequest.running || heartbeatRequest.running || levels.running || partials.running || desktopPaste.busy

  signal started()
  signal partial(string text)
  signal transcribed(string text)
  signal nothingHeard()
  signal failed(string message)

  FileView {
    path: root.discoveryPath
    watchChanges: true
    printErrors: false
    onLoaded: {
      try { root.endpoint = JSON.parse(text()) } catch (e) { root.endpoint = null }
      root.refresh()
    }
    onFileChanged: reload()
    onLoadFailed: { root.endpoint = null; root.detected = false; if (root.busy) root.cancel() }
  }
  function refresh() {
    if (!endpoint) { detected = false; return }
    if (!health.running && !capabilities.running) health.start()
  }
  HexRequest {
    id: health
    endpoint: root.endpoint
    onResponse: function(ok, value) {
      root.detected = false
      if (ok && typeof value.version === "string") { root.version = value.version; capabilities.start() }
    }
  }
  HexRequest {
    id: capabilities
    endpoint: root.endpoint
    route: "/capabilities"
    onResponse: function(ok, value) { root.detected = ok && value.serviceCapture === true }
  }

  function start(destination) {
    if (busy || settling) return false
    if (!detected) { refresh(); failed("Hex is not running or its recording API is unavailable"); return false }
    target = destination === "desktop" ? "desktop" : "launcher"
    root.destination = focusedWindow
    sessionEndpoint = endpoint
    stopWhenStarted = false; cancelWhenStarted = false
    history = []; level = 0; peak = 0; liveText = ""
    phase = "starting"
    return startRequest.start()
  }
  HexRequest {
    id: startRequest
    endpoint: root.sessionEndpoint
    route: "/dictations"
    method: "POST"
    body: ({ source: "quickshell-" + root.target, partials: true })
    onResponse: function(ok, value) {
      if (root.phase !== "starting") return
      if (!ok || !Number.isSafeInteger(value.id) || value.id <= 0 || typeof value.ownerToken !== "string" || !/^[A-Za-z0-9_-]+$/.test(value.ownerToken)) {
        root.reset()
        root.failed("Hex could not start recording: " + (value.code || "invalid response"))
        return
      }
      root.sessionId = value.id; root.ownerToken = value.ownerToken
      root.phase = "listening"
      if (root.cancelWhenStarted) { root.cancel(); return }
      root.started()
      if (root.stopWhenStarted) { root.stop(); return }
      levels.start(); partials.start()
    }
  }
  function stop() {
    if (phase === "starting") { stopWhenStarted = true; return }
    if (phase !== "listening") return
    phase = "transcribing"
    levels.running = false; partials.running = false
    finishRequest.start()
  }
  HexRequest {
    id: finishRequest
    endpoint: root.sessionEndpoint
    ownerToken: root.ownerToken
    route: "/dictations/" + root.sessionId + "/finish"
    method: "POST"
    timeoutSeconds: 125
    onResponse: function(ok, value) {
      if (root.phase !== "transcribing") return
      if (!ok || typeof value.transcript !== "string") { root.fail("Hex transcription failed: " + (value.code || "invalid response")); return }
      var text = value.transcript
      var desktop = root.target === "desktop"
      root.reset()
      if (!text.trim()) root.nothingHeard()
      else if (desktop) {
        root.phase = "pasting"
        if (!desktopPaste.submit(text, true)) { root.reset(); root.failed("Could not paste the Hex transcript") }
      } else root.transcribed(text)
    }
  }
  function cancel() {
    if (phase === "starting") { cancelWhenStarted = true; return }
    if (!busy || phase === "cancelling") return
    if (phase === "pasting") { desktopPaste.cancel(); reset(); return }
    phase = "cancelling"
    levels.running = false; partials.running = false; finishRequest.running = false
    cancelRequest.start()
  }
  HexRequest {
    id: cancelRequest
    endpoint: root.sessionEndpoint
    ownerToken: root.ownerToken
    route: "/dictations/" + root.sessionId + "/cancel"
    method: "POST"
    onResponse: function(ok, value) {
      if (root.phase !== "cancelling") return
      root.reset()
      if (!ok && value.code !== "dictation-finishing" && value.code !== "dictation-not-active")
        root.failed("Hex could not confirm cancellation; its recording lease expires within 10 seconds")
    }
  }
  function fail(message) { cancel(); failed(message) }
  function reset() {
    phase = "idle"
    levels.running = false; partials.running = false; heartbeatRequest.running = false
    sessionId = 0; ownerToken = ""
    level = 0; peak = 0; history = []; liveText = ""
  }

  // Bound an unattended recording even if a key release is lost.
  Timer { interval: 300000; running: root.phase === "listening"; onTriggered: root.stop() }
  Timer {
    interval: 2000; repeat: true; running: root.phase === "listening"
    onTriggered: { if (!heartbeatRequest.running) heartbeatRequest.start() }
  }
  HexRequest {
    id: heartbeatRequest
    endpoint: root.sessionEndpoint
    ownerToken: root.ownerToken
    route: "/dictations/" + root.sessionId + "/heartbeat"
    method: "POST"
    onResponse: function(ok, value) {
      if (!ok && root.phase === "listening") root.fail("Lost the connection to Hex")
    }
  }
  HexRequest {
    id: levels
    endpoint: root.sessionEndpoint
    ownerToken: root.ownerToken
    route: "/dictations/" + root.sessionId + "/levels"
    streaming: true
    timeoutSeconds: 0
    onEvent: function(frame) {
      if (root.phase !== "listening" || typeof frame.peakDb !== "number" || !isFinite(frame.peakDb)) return
      var loud = Math.min(1, Math.pow(10, frame.peakDb / 20) * 2.5)
      root.peak = loud; root.level = Math.max(loud, root.level * 0.82)
      root.history = root.history.concat([loud]).slice(-128)
    }
    onResponse: function(ok, value) {
      if (root.phase === "listening") root.fail("Hex stopped recording or disconnected")
    }
  }
  HexRequest {
    id: partials
    endpoint: root.sessionEndpoint
    ownerToken: root.ownerToken
    route: "/dictations/" + root.sessionId + "/partials"
    streaming: true
    timeoutSeconds: 0
    onEvent: function(frame) {
      if (root.phase !== "listening" || typeof frame.stable !== "string" || typeof frame.tentative !== "string") return
      root.liveText = frame.stable + frame.tentative
      if (root.target === "launcher") root.partial(root.liveText)
    }
  }
  ClipboardTransfer {
    id: desktopPaste
    pasteCommand: ["wtype", "-M", "ctrl", "-M", "shift", "-k", "v", "-m", "shift", "-m", "ctrl"]
    pasteDelay: 250
    pasteAllowed: !!root.destination && root.destination === root.focusedWindow && !(root.host && root.host.opened)
    onCompleted: root.reset()
    onFailed: function(message) { root.reset(); root.failed(message) }
  }
  Component.onDestruction: {
    // The API lease also cancels capture if Quickshell crashes or reloads.
    if (root.busy) root.cancel()
  }
}
