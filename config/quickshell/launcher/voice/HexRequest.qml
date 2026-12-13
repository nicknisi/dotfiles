import QtQuick
import Quickshell.Io

// Hex's authenticated loopback API. Secrets go over stdin, never process argv.
Process {
  id: request
  property var endpoint: null
  property string ownerToken: ""
  property string route: "/health"
  property string method: "GET"
  property var body: null
  property int timeoutSeconds: 5
  property bool streaming: false
  property string input: ""
  property string output: ""
  signal response(bool ok, var value)
  signal event(var value)

  command: ["curl", "--disable", "--noproxy", "*", "--proto", "=http", "--silent", "--show-error",
            "--fail-with-body", "--no-buffer", "--max-time", String(timeoutSeconds), "--config", "-"]

  function start() {
    if (running) return false
    var e = endpoint
    if (!e || !Number.isInteger(e.port) || e.port < 1 || e.port > 65535 ||
        typeof e.token !== "string" || !/^[A-Za-z0-9_-]+$/.test(e.token) ||
        !/^\/[A-Za-z0-9/_-]+$/.test(route) ||
        (ownerToken && !/^[A-Za-z0-9_-]+$/.test(ownerToken))) {
      response(false, { code: "invalid-api-endpoint" })
      return false
    }
    input = "url = " + JSON.stringify("http://127.0.0.1:" + e.port + route) + "\n" +
            "request = " + JSON.stringify(method) + "\n" +
            "header = " + JSON.stringify("Authorization: Bearer " + e.token) + "\n"
    if (ownerToken) input += "header = " + JSON.stringify("X-Hex-Dictation-Token: " + ownerToken) + "\n"
    if (body !== null) input += 'header = "Content-Type: application/json"\n' + "data = " + JSON.stringify(JSON.stringify(body)) + "\n"
    output = ""
    stdinEnabled = true
    running = true
    return true
  }
  onStarted: { write(input); input = ""; stdinEnabled = false }
  stdout: SplitParser {
    onRead: function(line) {
      if (request.streaming) {
        line = line.trim()
        if (!line.startsWith("data: ")) return
        try { request.event(JSON.parse(line.slice(6))) } catch (e) { }
      } else if (request.output.length < 1048576) request.output += line
    }
  }
  stderr: StdioCollector { }
  onExited: function(code) {
    var value = null
    try { value = JSON.parse(output) } catch (e) { }
    response(code === 0, value || { code: code === 28 ? "timeout" : "connection-failed" })
    output = ""
  }
}
