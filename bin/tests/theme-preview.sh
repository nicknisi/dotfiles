#!/usr/bin/env bash
# theme asks the terminal whether it can draw images, inside and outside tmux.
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
awk '/^case "\$\{1:-\}" in$/ { exit } { print }' "$ROOT/bin/theme" >"$TMP/theme"
python3 - "$TMP/theme" <<'PY'
import os, pty, select, sys, time
YES = b"\x1b_Gi=31;OK\x1b\\"
def run(tmux, reply):
    """Play the terminal: collect what theme asks, answer with `reply`."""
    pid, fd = pty.fork()
    if pid == 0:
        env = {k: v for k, v in os.environ.items() if k != "TMUX"}
        if tmux: env["TMUX"] = "/fake,1,0"
        os.execvpe("bash", ["bash", "-c", 'source "$0"; echo "format=$(image_format)"; stty -a | grep -qw -- -echo && echo "echo left off" || true', sys.argv[1]], env)
    out, sent, end = b"", False, time.time() + 5
    while time.time() < end:
        if not select.select([fd], [], [], 0.1)[0]: continue
        try: chunk = os.read(fd, 4096)
        except OSError: break
        if not chunk: break
        out += chunk
        if not sent and b"a=q" in out and out.endswith(b"\x1b\\"):
            sent = True
            if reply: os.write(fd, reply)
    os.waitpid(pid, 0)
    return out
for tmux, reply, want in ((False, YES, b"kitty"), (True, YES, b"kitty"), (False, b"", b"symbols"), (True, b"", b"symbols")):
    out = run(tmux, reply); case = f"tmux={tmux} reply={reply!r}: {out!r}"
    assert b"format=" + want in out, case
    assert b"echo left off" not in out, case
    assert (b"\x1bPtmux;\x1b\x1b_Gi=31" in out) == tmux, case
PY
printf 'THEME_PREVIEW_PASS\n'
