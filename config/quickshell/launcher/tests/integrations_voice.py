#!/usr/bin/env python3
"""Real Quickshell/curl callbacks against an isolated Hex API; no microphone."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

root = Path(__file__).resolve().parents[1]
token = "hex_fixture_secret"
sessions = {}
calls = []


class Hex(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def reply(self, status, value=None):
        body = json.dumps(value).encode() if value is not None else b""
        self.send_response(status)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        try:
            self.wfile.write(body)
        except (BrokenPipeError, ConnectionResetError):
            pass

    def handle_api(self):
        if self.headers.get("Authorization") != "Bearer " + token:
            return self.reply(401, {"code": "unauthorized"})
        calls.append((self.command, self.path))
        if self.path == "/health":
            return self.reply(200, {"version": "3.6.1", "apiVersion": "2"})
        if self.path == "/capabilities":
            return self.reply(200, {"serviceCapture": True, "dictationPartials": True})
        if self.path == "/dictations":
            body = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
            assert body["source"] in ("quickshell-launcher", "quickshell-desktop")
            assert body["partials"] is True
            if len(sessions) == 8 or any(s["active"] for s in sessions.values()):
                return self.reply(409, {"code": "dictation-busy"})
            ident = len(sessions) + 1
            sessions[ident] = {"active": True, "subscriptions": set(), "heartbeats": 0, "cancelled": False}
            time.sleep(.06)  # A release/cancel can precede the start response.
            return self.reply(201, {"id": ident, "ownerToken": f"owner_{ident}", "sampleRate": 16000})
        _, _, ident, action = self.path.split("/")
        ident = int(ident)
        session = sessions[ident]
        if self.headers.get("X-Hex-Dictation-Token") != f"owner_{ident}":
            return self.reply(403, {"code": "wrong-owner"})
        if action == "heartbeat":
            session["heartbeats"] += 1
            return self.reply(204)
        if action in ("finish", "cancel"):
            session["active"] = False
            if action == "cancel":
                if session.get("finishing"):
                    return self.reply(409, {"code": "dictation-finishing"})
                session["cancelled"] = True
                return self.reply(204)
            session["finishing"] = True
            time.sleep(.25)
            return self.reply(200, {"transcript": f"take-{ident}", "durationMs": 800})
        assert action in ("levels", "partials")
        assert action not in session["subscriptions"], "SSE must not reconnect"
        session["subscriptions"].add(action)
        self.send_response(200)
        self.send_header("Content-Type", "text/event-stream")
        self.end_headers()
        frames = ([{"peakDb": -12, "rmsDb": -24}] if action == "levels" else
                  [{"stable": "Hello", "tentative": " world"}, {"stable": "Hello ", "tentative": "there"}])
        try:
            for frame in frames:
                self.wfile.write(("data: " + json.dumps(frame) + "\n\n").encode())
                self.wfile.flush()
            while session["active"]:
                time.sleep(.03)
        except (BrokenPipeError, ConnectionResetError):
            pass

    do_GET = handle_api
    do_POST = handle_api


server = ThreadingHTTPServer(("127.0.0.1", 0), Hex)
threading.Thread(target=server.serve_forever, daemon=True).start()
try:
    with tempfile.TemporaryDirectory(prefix="keystroke-hex-") as work:
        directory = Path(work)
        runtime = directory / "runtime"
        runtime.mkdir(mode=0o700)
        api = directory / "data/hex/local-api.json"
        api.parent.mkdir(parents=True)
        api.write_text(json.dumps({"port": server.server_port, "token": token}))
        binary = directory / "bin"
        binary.mkdir()
        (binary / "wl-copy").write_text('#!/bin/sh\n/bin/cat > "$HOME/copied"\n')
        (binary / "wtype").write_text('#!/bin/sh\nprintf "%s\\n" "$*" >> "$HOME/pasted"\n')
        for path in binary.iterdir():
            path.chmod(0o700)
        config = directory / "shell.qml"
        config.write_text('''import QtQuick
import Quickshell
import %s
import %s as Dictation
ShellRoot {
    id: test
    property int stage: 0
    property double readyAt: 0
    property var results: []
    property var errors: []
    property var focusWindow: ({ id: "original" })
    VoiceSession {
        id: voice
        focusedWindow: test.focusWindow
        onTranscribed: function(text) { test.results = test.results.concat([text]) }
        onFailed: function(message) { test.errors = test.errors.concat([message]) }
    }
    function check(ok, message) { if (!ok) throw new Error(message) }
    Timer {
        interval: 20; running: true; repeat: true
        onTriggered: {
            try {
                if (test.errors.length && test.stage < 13) throw new Error(JSON.stringify(test.errors))
                if (test.stage === 0 && voice.detected) {
                    test.check(voice.start(), "start launcher")
                    test.check(!voice.start("desktop"), "reject overlapping desktop capture")
                    test.stage = 1
                } else if (test.stage === 1 && voice.history.length && voice.liveText === "Hello there") {
                    test.check(voice.active && voice.peak > 0, "real levels and launcher ownership")
                    test.check(Dictation.phase(voice) === "", "launcher has no duplicate overlay")
                    voice.stop(); test.stage = 2
                } else if (test.stage === 2 && voice.phase === "transcribing") {
                    voice.cancel()
                    test.check(!voice.start(), "cancel must settle before another recording")
                    test.stage = 3
                } else if (test.stage === 3 && !voice.busy && !voice.settling) {
                    test.check(voice.start(), "second launcher start"); test.stage = 4
                } else if (test.stage === 4 && voice.phase === "listening") {
                    voice.stop(); test.stage = 5
                } else if (test.stage === 5 && !voice.busy && !voice.settling) {
                    test.check(JSON.stringify(test.results) === '["take-2"]', "cancelled result never leaks")
                    test.check(voice.start("desktop"), "desktop start"); test.stage = 6
                } else if (test.stage === 6 && voice.history.length) {
                    test.check(!voice.active && Dictation.phase(voice) === "listening", "desktop uses the custom overlay")
                    voice.stop()
                    test.check(Dictation.phase(voice) === "transcribing", "overlay follows finish")
                    test.stage = 7
                } else if (test.stage === 7 && !voice.busy && !voice.settling) {
                    test.check(test.results.length === 1, "desktop text never becomes a launcher query")
                    test.check(Dictation.phase(voice) === "", "finished desktop hides overlay")
                    test.check(voice.start(), "quick-release start"); voice.stop(); test.stage = 8
                } else if (test.stage === 8 && !voice.busy && !voice.settling) {
                    test.check(JSON.stringify(test.results) === '["take-2","take-4"]', "release during startup finishes")
                    test.check(voice.start(), "quick-cancel start"); voice.cancel(); test.stage = 9
                } else if (test.stage === 9 && !voice.busy && !voice.settling) {
                    test.check(test.results.length === 2, "cancel during startup never returns text")
                    test.check(voice.start(), "heartbeat start"); test.readyAt = Date.now() + 2300; test.stage = 10
                } else if (test.stage === 10 && Date.now() >= test.readyAt) {
                    voice.stop(); test.stage = 11
                } else if (test.stage === 11 && !voice.busy && !voice.settling) {
                    test.check(JSON.stringify(test.results) === '["take-2","take-4","take-6"]', "final transcript routing")
                    test.check(voice.start("desktop"), "focus-change start"); test.stage = 12
                } else if (test.stage === 12 && voice.phase === "listening") {
                    test.focusWindow = { id: "changed" }
                    voice.stop(); test.stage = 13
                } else if (test.stage === 13 && !voice.busy && !voice.settling) {
                    test.check(test.errors.length === 1 && test.errors[0].indexOf("focus changed") >= 0, "focus change copies without pasting")
                    test.errors = []
                    test.check(voice.start("desktop"), "paste-cancel start"); test.stage = 14
                } else if (test.stage === 14 && voice.phase === "listening") {
                    voice.stop(); test.stage = 15
                } else if (test.stage === 15 && voice.phase === "pasting") {
                    voice.cancel(); test.stage = 16
                } else if (test.stage === 16 && !voice.busy && !voice.settling) {
                    test.check(test.errors.length === 0, "pending paste cancelled cleanly")
                    test.check(voice.start(), "server busy probe starts asynchronously"); test.stage = 17
                } else if (test.stage === 17 && !voice.busy && !voice.settling) {
                    test.check(test.errors.length === 1 && test.errors[0].indexOf("dictation-busy") >= 0, "server busy response is respected")
                    voice.endpoint = { port: "not-a-port", token: "bad\\nheader" }
                    test.check(!voice.start(), "invalid discovery rejected before curl starts")
                    test.check(test.errors.length === 2 && test.errors[1].indexOf("invalid-api-endpoint") >= 0, "invalid endpoint fails visibly")
                    console.log("HEX_VOICE_PASS"); Qt.quit()
                }
            } catch (error) { console.error("HEX_VOICE_FAIL stage " + test.stage + ": " + error.message); Qt.quit() }
        }
    }
    Timer { interval: 10000; running: true; onTriggered: { console.error("HEX_VOICE_FAIL timeout stage " + test.stage + " phase " + voice.phase + " levels " + voice.history.length + " text " + voice.liveText); Qt.quit() } }
}
''' % (json.dumps((root / "voice").as_uri()), json.dumps((root.parent / "lib/Dictation.js").as_uri())))
        env = os.environ.copy()
        for key in ("DISPLAY", "WAYLAND_DISPLAY", "HYPRLAND_INSTANCE_SIGNATURE"):
            env.pop(key, None)
        env.update(HOME=str(directory), PATH=str(binary) + os.pathsep + env["PATH"],
                   XDG_RUNTIME_DIR=str(runtime), XDG_CONFIG_HOME=str(directory / "config"),
                   XDG_DATA_HOME=str(directory / "data"), QT_QPA_PLATFORM="offscreen",
                   QT_QPA_PLATFORMTHEME="generic", QT_QUICK_BACKEND="software")
        run = subprocess.run(["quickshell", "-p", str(config)], env=env,
                             capture_output=True, text=True, timeout=15)
        output = run.stdout + run.stderr
        if run.returncode or "HEX_VOICE_PASS" not in output or "HEX_VOICE_FAIL" in output:
            raise SystemExit(output + "\nAPI calls: " + repr(calls))
        assert ("POST", "/dictations/1/cancel") in calls and sessions[5]["cancelled"]
        assert sessions[6]["heartbeats"] >= 1
        assert not any(s["active"] for s in sessions.values())
        assert (directory / "copied").read_text() in ("take-7", "take-8")
        assert (directory / "pasted").read_text() == "-M ctrl -M shift -k v -m shift -m ctrl\n"
        print("HEX_VOICE_PASS: levels, partial snapshots, query/paste isolation, heartbeat, cancellation/startup races, safe focus changes, pending-paste cancellation, busy rejection and endpoint validation")
finally:
    server.shutdown()
    server.server_close()
