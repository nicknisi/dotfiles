#!/usr/bin/env python3
"""End-to-end tests for the Blood `crew-jump` binary against fake tmux, hyprctl and /proc.

  python3 -B bin/tests/crew-jump.py [path/to/crew-jump]
"""

import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

BIN = (Path(sys.argv[1]) if len(sys.argv) > 1 else (
    Path(os.environ["CREW_JUMP_BIN"]) if os.environ.get("CREW_JUMP_BIN")
    else Path.home() / ".local/bin/crew-jump"
)).resolve()
TITLE = "✳ Hypr launcher text color - dotfiles"

failures = []


def check(cond, message):
    if not cond:
        failures.append(message)
        print("FAIL", message)


TREE = {2309: 1303, 1303: 1, 2554: 2309, 2792: 2554, 2599: 1303, 4990: 2309, 5000: 4990,
        7000: 1303, 7001: 7000, 7002: 7001}


def make_proc(root):
    for pid, ppid in TREE.items():
        d = root / str(pid)
        d.mkdir()
        (d / "stat").write_text("%d (tmux: client) S %d 0 0 0 -1 0\n" % (pid, ppid))


def make_world(fdir, clients=None, windows=None, titles_on=True, panes=None):
    fdir.mkdir(parents=True, exist_ok=True)
    clients = clients if clients is not None else [("/dev/pts/0", 2792, "projects", 100)]
    windows = windows if windows is not None else [("0x5603affa7120", 2309, TITLE)]
    panes = panes if panes is not None else {"%0": ["projects", "@0"], "%2": ["projects", "@1"], "%5": ["scratch", "@4"]}
    state = {"clients": clients, "windows": windows, "titles_on": titles_on, "panes": panes, "title": TITLE}
    (fdir / "state.json").write_text(json.dumps(state))
    log = fdir / "calls.log"
    log.unlink(missing_ok=True)

    shim = f"""#!{sys.executable}
import json, pathlib, sys
name = pathlib.Path(sys.argv[0]).name
fdir = pathlib.Path(sys.argv[0]).parent
cmd = [name, *sys.argv[1:]]
with (fdir / "calls.log").open("a") as f:
    f.write(json.dumps(cmd) + "\\n")
st = json.loads((fdir / "state.json").read_text())
if name == "tmux":
    if sys.argv[1:2] == ["display-message"] and "-t" in sys.argv:
        pane = sys.argv[sys.argv.index("-t") + 1]
        if pane not in st["panes"]:
            sys.exit(1)
        s, w = st["panes"][pane]
        sys.stdout.write(f"{{s}}\\t{{w}}\\n")
    elif sys.argv[1:2] == ["list-clients"]:
        for c in st["clients"]:
            sys.stdout.write(f"{{c[0]}}\\t{{c[1]}}\\t{{c[2]}}\\t{{c[3]}}\\n")
    elif sys.argv[1:2] == ["show-options"]:
        sys.stdout.write("on\\n" if st["titles_on"] else "off\\n")
    elif sys.argv[1:2] == ["display-message"] and "-c" in sys.argv:
        sys.stdout.write(st["title"] + "\\n")
elif name == "hyprctl":
    if sys.argv[1:3] == ["clients", "-j"]:
        sys.stdout.write(json.dumps([{{"address": a, "pid": p, "title": t, "class": "x"}} for a, p, t in st["windows"]]))
"""
    for tool in ("tmux", "hyprctl"):
        p = fdir / tool
        p.write_text(shim)
        p.chmod(0o755)
    return log


def run_jump(fdir, proc_root, *args):
    env = {"PATH": str(fdir) + ":/usr/bin:/bin", "CREW_JUMP_PROC": str(proc_root)}
    return subprocess.run([str(BIN), *args], capture_output=True, text=True, env=env)


def plan_of(fdir, proc_root, *args):
    r = run_jump(fdir, proc_root, *args, "--dry-run", "--json")
    return json.loads(r.stdout), r.returncode


def read_calls(log):
    if not log.exists():
        return []
    return [json.loads(line) for line in log.read_text().splitlines() if line.strip()]


def focused(plan):
    cmds = [c for c in plan["commands"] if c[0] == "hyprctl"]
    return cmds[0][2] if cmds else None


def main():
    if not BIN.exists():
        print("FAIL binary missing:", BIN)
        return 1
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp) / "proc"
        root.mkdir()
        make_proc(root)
        fdir = Path(tmp) / "bin"

        # One Ghostty window: pid alone decides.
        log = make_world(fdir)
        plan, rc = plan_of(fdir, root, "--pane", "%2")
        calls = read_calls(log)
        check(rc == 0 and plan["code"] == 0, "one window: ok (%s)" % plan["message"])
        check(plan["commands"][:3] == [["tmux", "switch-client", "-c", "/dev/pts/0", "-t", "projects"],
                                      ["tmux", "select-window", "-t", "@1"], ["tmux", "select-pane", "-t", "%2"]],
              "switch, select window, select pane: %r" % plan["commands"])
        check(focused(plan) == 'hl.dsp.focus({ window = "address:0x5603affa7120" })', "focus by address: %r" % focused(plan))
        check(not any(c[:2] in (["tmux", "switch-client"], ["hyprctl", "dispatch"]) for c in calls),
              "planning runs no tmux switch and no dispatch")

        # Two Ghostty windows, one wearing the client's title.
        make_world(fdir, windows=[("0xa1", 2309, "zsh"), ("0xb2", 2309, TITLE)])
        plan, _ = plan_of(fdir, root, "--pane", "%2")
        check(focused(plan) == 'hl.dsp.focus({ window = "address:0xb2" })', "title picks window: %r" % plan["message"])

        # Two windows with same title: ambiguous.
        make_world(fdir, windows=[("0xa1", 2309, TITLE), ("0xb2", 2309, TITLE)])
        plan, _ = plan_of(fdir, root, "--pane", "%2")
        check(plan["code"] == 0 and focused(plan) is None and "not focused" in plan["message"], "two same titles: no focus (%s)" % plan["message"])
        check(any(c[:2] == ["tmux", "select-pane"] for c in plan["commands"]), "pane still selected")

        # Titles off.
        make_world(fdir, windows=[("0xa1", 2309, "zsh"), ("0xb2", 2309, TITLE)], titles_on=False)
        plan, _ = plan_of(fdir, root, "--pane", "%2")
        check(focused(plan) is None and "no title" in plan["message"], "titles off: no focus (%s)" % plan["message"])

        # Several clients: latest on session wins.
        make_world(fdir, clients=[("/dev/pts/0", 2792, "projects", 100), ("/dev/pts/3", 2792, "scratch", 50),
                                  ("/dev/pts/4", 2792, "scratch", 90)])
        plan, _ = plan_of(fdir, root, "--pane", "%5")
        check(plan["commands"][0] == ["tmux", "switch-client", "-c", "/dev/pts/4", "-t", "scratch"],
              "latest client on session: %r" % plan["commands"][0])
        plan, _ = plan_of(fdir, root, "--pane", "%2")
        check(plan["commands"][0][3] == "/dev/pts/0", "session with one client uses it")

        # No client, gone pane, bad pane id.
        make_world(fdir, clients=[])
        plan, rc = plan_of(fdir, root, "--pane", "%2")
        check(rc == 1 and plan["code"] == 1, "no attached client is error")
        make_world(fdir)
        plan, rc = plan_of(fdir, root, "--pane", "%9")
        check(rc == 1 and plan["code"] == 1, "gone pane is error")
        plan, rc = plan_of(fdir, root, "--pane", "2; rm -rf /")
        check(rc == 2 and plan["code"] == 2, "bad pane id rejected")

        # Non-hex address never dispatched.
        make_world(fdir, windows=[('0x1" }) hl.dsp.exit() --', 2309, TITLE)])
        plan, _ = plan_of(fdir, root, "--pane", "%2")
        check(focused(plan) is None, "strange address never dispatched")

        # Outside tmux: bare Ghostty agent.
        make_world(fdir)
        plan, rc = plan_of(fdir, root, "--pid", "5000")
        check(rc == 0 and focused(plan) == 'hl.dsp.focus({ window = "address:0x5603affa7120" })', "bare agent in only window: %s" % plan["message"])
        make_world(fdir, windows=[("0xa1", 2309, "zsh"), ("0xb2", 2309, TITLE)])
        plan, rc = plan_of(fdir, root, "--pid", "5000")
        check(rc == 3 and plan["code"] == 3 and plan["commands"] == [], "two Ghostty windows no title: do nothing (%s)" % plan["message"])
        make_world(fdir, windows=[("0xa1", 2309, "zsh"), ("0xc3", 7000, "pi")])
        plan, _ = plan_of(fdir, root, "--pid", "7002")
        check(focused(plan) == 'hl.dsp.focus({ window = "address:0xc3" })', "foot own window")
        make_world(fdir)
        plan, rc = plan_of(fdir, root, "--pid", "424242")
        check(rc == 1 and plan["code"] == 1, "gone pid is error")

        # Argument parsing & dry run.
        for argv, code in [([], 2), (["--pane", "%2", "--pid", "1"], 2), (["--pid", "x"], 2), (["--bogus"], 2)]:
            r = run_jump(fdir, root, *argv)
            check(r.returncode == code, "argv %r exits %d (got %d)" % (argv, code, r.returncode))
        log = make_world(fdir)
        r = run_jump(fdir, root, "--pane", "%2", "--dry-run")
        check(r.returncode == 0, "dry run exits 0")
        check(not any(c[:2] == ["tmux", "switch-client"] for c in read_calls(log)), "dry run switches nothing")

    if failures:
        print("CREW_JUMP_TEST_FAIL: %d check(s) failed" % len(failures))
        return 1
    print("CREW_JUMP_TEST_PASS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
