#!/usr/bin/env python3
"""End-to-end tests for the Blood `omniwm-agents` binary against fake process trees.

  python3 -B bin/tests/omniwm-agents.py [path/to/omniwm-agents]
"""

import json
import os
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

BIN = (Path(sys.argv[1]) if len(sys.argv) > 1 else (
    Path(os.environ["OMNIWM_AGENTS_BIN"]) if os.environ.get("OMNIWM_AGENTS_BIN")
    else Path.home() / ".local/bin/omniwm-agents"
)).resolve()
HZ = 100
UPTIME = 1000000.0

failures = []


def check(cond, message):
    if not cond:
        failures.append(message)
        print("FAIL", message)


def make_tree(home):
    return {
        1: (0, "systemd", "/sbin/init", "/", 99990),
        1303: (1, "systemd", "/usr/lib/systemd/systemd --user", home, 99000),
        2309: (1303, "ghostty", "/usr/bin/ghostty", home, 90000),
        2554: (2309, "zsh", "-zsh", home, 89990),
        2792: (2554, "tmux: client", "tmux attach", home, 89980),
        2599: (1303, "tmux: server", "tmux", home, 89985),
        2790: (2599, "zsh", "-zsh", home + "/Developer/dotfiles", 89000),
        3157: (2790, "claude", "claude", home + "/Developer/dotfiles", 7200),
        3200: (3157, "claude", "claude --subagent", home + "/Developer/dotfiles", 60),
        11240: (2599, "zsh", "-zsh", home + "/Developer", 80000),
        11818: (11240, "pi", "pi", home + "/Developer", 300),
        4990: (2309, "zsh", "-zsh", home + "/Developer/notes", 5000),
        5000: (4990, "2.1.220", "claude", home + "/Developer/notes", 2 * 86400 + 5),
        6000: (1303, "bun", "bun run /opt/riker/riker.ts worker", home, 4000),
        6010: (6000, "pi", "pi --worker", home + "/Developer/dotfiles/.riker/worktrees/12", 1500),
        2: (0, "kthreadd", "", "/", 99990),
        7000: (1303, "a) b (c", "weird", home, 10),
    }


def etime(secs):
    days, rest = divmod(int(secs), 86400)
    hours, rest = divmod(rest, 3600)
    mins, secs = divmod(rest, 60)
    clock = "%02d:%02d:%02d" % (hours, mins, secs) if days or hours else "%02d:%02d" % (mins, secs)
    return "%d-%s" % (days, clock) if days else clock


def make_proc(root, tree):
    (root / "uptime").write_text("%.2f 12345.00\n" % UPTIME)
    (root / "self").mkdir()
    for pid, (ppid, comm, cmdline, cwd, alive) in tree.items():
        d = root / str(pid)
        d.mkdir()
        start = int((UPTIME - alive) * HZ)
        rest = " ".join(["0"] * 12)
        (d / "stat").write_text("%d (%s) S %d %d %d 0 -1 4194560 %s %d 0 0\n" % (pid, comm, ppid, pid, pid, rest, start))
        (d / "cmdline").write_bytes(cmdline.replace(" ", "\0").encode() + (b"\0" if cmdline else b""))
        os.symlink(cwd, str(d / "cwd"))
    (root / "9999").mkdir()


def make_fakes(fbindir, home, tree, fleet_json=None):
    fbindir.mkdir(parents=True, exist_ok=True)
    log = fbindir / "calls.log"
    panes = "\n".join([
        "2790\t%0\tprojects\t@0\t" + home + "/Developer/dotfiles",
        "11240\t%2\tprojects\t@1\t" + home + "/Developer",
        "",
    ])
    fleet = fleet_json if fleet_json is not None else json.dumps({"agents": [
        {"pane": "%0", "label": "Hypr launcher text color", "project": "~/Developer/dotfiles", "status": "IDLE",
         "needsAttention": False, "session": "projects", "windowId": "@0"},
        {"pane": "%2", "label": "Make a detailed artifact", "project": "~/Developer", "status": "QUESTION",
         "needsAttention": True, "session": "projects", "windowId": "@1"},
    ]})
    riker = json.dumps([{"id": 12, "goal": "Rebuild the crew"}])

    ps_cmd_lines = []
    ps_full_lines = []
    for pid, (ppid, comm, cmdline, _cwd, alive) in sorted(tree.items()):
        if pid in (2, 7000):
            continue
        mac_comm = "tmux" if comm.startswith("tmux") else comm
        ps_cmd_lines.append("%5d %s" % (pid, cmdline or mac_comm))
        path = "/Applications/Ghostty.app/Contents/MacOS/ghostty" if comm == "ghostty" else mac_comm
        ps_full_lines.append("%5d %5d %11s %s" % (pid, ppid, etime(alive), path))

    (fbindir / "state.json").write_text(json.dumps({
        "panes": panes,
        "fleet": fleet,
        "riker": riker,
        "ps_cmd": "\n".join(ps_cmd_lines) + "\n",
        "ps_full": "\n".join(ps_full_lines) + "\n",
        "cwds": {str(pid): vals[3] for pid, vals in tree.items()},
    }))

    shim = f"""#!{sys.executable}
import json, os, pathlib, sys
name = pathlib.Path(sys.argv[0]).name
fdir = pathlib.Path(sys.argv[0]).parent
with (fdir / "calls.log").open("a") as f:
    f.write(json.dumps([name, *sys.argv[1:]]) + "\\n")
st = json.loads((fdir / "state.json").read_text())
if name == "tmux":
    if sys.argv[1:4] != ["list-panes", "-a", "-F"] or len(sys.argv) != 5:
        sys.exit(2)
    sys.stdout.write(st["panes"])
elif name == "fleet":
    if sys.argv[1:] != ["list", "--json"]:
        sys.exit(2)
    sys.stdout.write(st["fleet"])
elif name == "riker":
    if sys.argv[1:] != ["jobs"]:
        sys.exit(2)
    sys.stdout.write(st["riker"])
elif name == "ps":
    sys.stdout.write(st["ps_cmd"] if sys.argv[-1] == "pid=,command=" else st["ps_full"])
elif name == "lsof":
    pid = sys.argv[sys.argv.index("-p") + 1]
    sys.stdout.write("p%s\\nfcwd\\nn%s\\n" % (pid, st["cwds"].get(pid, "")))
elif name == "sessions":
    mode = os.environ.get("FAKE_SESSIONS_MODE", "ok")
    if mode == "fail":
        sys.exit(1)
    sys.stdout.write(json.dumps({{"summary": {{"totalCostUSD": 4.371, "sessions": 6}}, "byTool": [], "byModel": []}}))
"""
    for tool in ("tmux", "fleet", "riker", "ps", "lsof", "sessions"):
        p = fbindir / tool
        p.write_text(shim)
        p.chmod(0o755)
    return log


def write_fresh_spend(home_path):
    cache = home_path / ".cache/omniwm-agents"
    cache.mkdir(parents=True, exist_ok=True)
    (cache / "spend.json").write_text(json.dumps({
        "summary": {"totalCostUSD": 4.37, "sessions": 3},
        "byTool": [],
        "byModel": [],
    }))


def run_bin(args, home, fbindir, extra_env=None):
    env = {
        "PATH": str(fbindir) + ":/usr/bin:/bin",
        "HOME": str(home),
        "OMNIWM_AGENTS_KEEP_PATH": "1",
    }
    if extra_env:
        env.update(extra_env)
    return subprocess.run([str(BIN), *args], capture_output=True, text=True, env=env)


def by_pid(payload):
    return {a.get("pid"): a for a in payload["agents"]}


def read_calls(log):
    if not log.exists():
        return []
    return [json.loads(line) for line in log.read_text().splitlines() if line.strip()]


MAC_GOLDEN = {
    "total": 4, "subagents": 1, "attention": 1, "hosts": {"tmux": 2, "ghostty": 1, "riker": 1},
    "agents": [
        {"kind": "pi", "host": "tmux", "age": "5m", "state": "question", "label": "Make a detailed artifact",
         "where": "~/Developer", "attention": True},
        {"kind": "claude", "host": "ghostty", "age": "2d", "state": "running", "label": "notes",
         "where": "~/Developer/notes"},
        {"kind": "pi", "host": "riker", "age": "25m", "state": "running", "label": "#12 Rebuild the crew",
         "where": "~/Developer/dotfiles/.riker/worktrees/12"},
        {"kind": "claude", "host": "tmux", "age": "2h", "state": "idle", "label": "Hypr launcher text color",
         "where": "~/Developer/dotfiles", "attention": False},
    ],
    "spend": {"today": 4.37, "sessions": 3, "tools": [], "models": []}, "claude5h": None,
}

MAC_GOLDEN_NO_FLEET = {
    "total": 4, "subagents": 1, "attention": 0, "hosts": {"tmux": 2, "ghostty": 1, "riker": 1},
    "agents": [
        {"kind": "claude", "host": "ghostty", "age": "2d", "state": "running", "label": "notes",
         "where": "~/Developer/notes"},
        {"kind": "pi", "host": "riker", "age": "25m", "state": "running", "label": "#12 Rebuild the crew",
         "where": "~/Developer/dotfiles/.riker/worktrees/12"},
        {"kind": "claude", "host": "tmux", "age": "2h", "state": "running", "label": "", "where": "",
         "attention": False},
        {"kind": "pi", "host": "tmux", "age": "5m", "state": "running", "label": "", "where": "",
         "attention": False},
    ],
    "spend": {"today": 4.37, "sessions": 3, "tools": [], "models": []}, "claude5h": None,
}
JUMP_FIELDS = {"pid", "pane", "session", "windowId"}


def test_linux():
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp) / "proc"
        root.mkdir()
        home = Path(tmp) / "home"
        home.mkdir()
        write_fresh_spend(home)
        tree = make_tree(str(home))
        make_proc(root, tree)
        log = make_fakes(Path(tmp) / "bin", str(home), tree)

        r = run_bin(["--print"], home, Path(tmp) / "bin", {
            "OMNIWM_AGENTS_LINUX": "1",
            "OMNIWM_AGENTS_PROC": str(root),
            "OMNIWM_AGENTS_HZ": str(HZ),
        })
        check(r.returncode == 0, "linux --print exits 0: %s" % r.stderr)
        out = json.loads(r.stdout)
        agents = by_pid(out)
        check(out["total"] == 4 and out["subagents"] == 1, "four top-level agents, one subagent: %r" % ((out["total"], out["subagents"]),))
        check(out["attention"] == 1 and out["hosts"] == {"tmux": 2, "ghostty": 1, "riker": 1}, "attention and hosts: %r" % (out["hosts"],))
        claude = agents.get(3157, {})
        check(claude.get("host") == "tmux" and claude.get("pane") == "%0" and claude.get("session") == "projects"
              and claude.get("windowId") == "@0", "tmux claude gets pane, session and windowId: %r" % claude)
        check(claude.get("label") == "Hypr launcher text color" and claude.get("state") == "idle"
              and claude.get("where") == "~/Developer/dotfiles", "fleet label, state and project")
        pi = agents.get(11818, {})
        check(pi.get("attention") is True and pi.get("state") == "question" and pi.get("pane") == "%2", "fleet attention: %r" % pi)
        bare = agents.get(5000, {})
        check(bare.get("kind") == "claude" and bare.get("host") == "ghostty" and bare.get("label") == "notes"
              and bare.get("where") == "~/Developer/notes" and bare.get("pane") == "" and bare.get("age") == "2d",
              "bare Ghostty claude: %r" % bare)
        riker = agents.get(6010, {})
        check(riker.get("host") == "riker" and riker.get("label") == "#12 Rebuild the crew"
              and riker.get("where") == "~/Developer/dotfiles/.riker/worktrees/12", "riker job: %r" % riker)
        check([a["pid"] for a in out["agents"]][0] == 11818, "the agent that needs you sorts first")
        check(all(set(a) >= JUMP_FIELDS for a in out["agents"]), "every agent has jump fields")
        check(out["spend"]["today"] == 4.37, "spend passes through")
        tools = sorted({c[0] for c in read_calls(log)})
        check("ps" not in tools and "lsof" not in tools, "Linux never runs ps or lsof: %r" % tools)
        check(tools == ["fleet", "riker", "tmux"], "only tmux, fleet and riker are asked: %r" % tools)

        # --crew
        log.unlink(missing_ok=True)
        r2 = run_bin(["--print", "--crew"], home, Path(tmp) / "bin", {
            "OMNIWM_AGENTS_LINUX": "1",
            "OMNIWM_AGENTS_PROC": str(root),
            "OMNIWM_AGENTS_HZ": str(HZ),
        })
        check(r2.returncode == 0, "--crew exits 0")
        crew = json.loads(r2.stdout)
        tools = sorted({c[0] for c in read_calls(log)})
        check(tools == ["tmux"], "--crew asks tmux only: %r" % tools)
        agents = by_pid(crew)
        check(crew["total"] == 4 and crew["attention"] == 0, "--crew sees all agents without fleet attention")
        check(agents[3157]["where"] == "~/Developer/dotfiles" and agents[3157]["pane"] == "%0"
              and agents[3157]["state"] == "running", "--crew tmux agent fields: %r" % agents[3157])
        check(agents[6010]["label"] == "#12", "--crew keeps riker job id without goal: %r" % agents[6010]["label"])


def test_macos():
    with tempfile.TemporaryDirectory() as tmp:
        home = Path(tmp) / "home"
        home.mkdir()
        write_fresh_spend(home)
        tree = make_tree(str(home))
        log = make_fakes(Path(tmp) / "bin", str(home), tree)
        r = run_bin(["--print"], home, Path(tmp) / "bin", {
            "OMNIWM_AGENTS_LINUX": "0",
            "OMNIWM_AGENTS_PS_MODE": "1",
        })
        check(r.returncode == 0, "macOS --print exits 0: %s" % r.stderr)
        out = json.loads(r.stdout)
        out.pop("t", None)
        check(out == MAC_GOLDEN, "macOS output matches golden:\n%s" % json.dumps(out, indent=1))
        check([list(a) for a in out["agents"]] == [list(a) for a in MAC_GOLDEN["agents"]], "macOS agents keep key order")
        check(not any(JUMP_FIELDS & set(a) for a in out["agents"]), "macOS agents carry no jump fields")

        # No fleet match
        log2 = make_fakes(Path(tmp) / "bin2", str(home), tree, fleet_json='{"agents": []}')
        r2 = run_bin(["--print"], home, Path(tmp) / "bin2", {
            "OMNIWM_AGENTS_LINUX": "0",
            "OMNIWM_AGENTS_PS_MODE": "1",
        })
        empty = json.loads(r2.stdout)
        empty.pop("t", None)
        check(empty == MAC_GOLDEN_NO_FLEET, "macOS no-fleet output matches golden:\n%s" % json.dumps(empty, indent=1))


def test_spend():
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp) / "proc"
        root.mkdir()
        (root / "uptime").write_text("100.0 0.0\n")
        home = Path(tmp) / "home"
        home.mkdir()
        fdir = Path(tmp) / "bin"
        log = make_fakes(fdir, str(home), {})

        # Linux: failing refresh writes spend.failed and backs off
        r = run_bin(["--print", "--crew"], home, fdir, {
            "OMNIWM_AGENTS_LINUX": "1",
            "OMNIWM_AGENTS_PROC": str(root),
            "FAKE_SESSIONS_MODE": "fail",
        })
        check(r.returncode == 0, "linux spend refresh exits 0")
        cache = home / ".cache/omniwm-agents"
        deadline = time.monotonic() + 3
        while (not (cache / "spend.failed").exists() or (cache / "spend.lock").exists()) and time.monotonic() < deadline:
            time.sleep(0.05)
        check((cache / "spend.failed").exists(), "Linux failed refresh leaves spend.failed")
        calls_before = sum(1 for c in read_calls(log) if c[0] == "sessions")
        check(calls_before == 1, "one refresh started: %d" % calls_before)

        # Backoff holds off next scan
        run_bin(["--print", "--crew"], home, fdir, {
            "OMNIWM_AGENTS_LINUX": "1",
            "OMNIWM_AGENTS_PROC": str(root),
            "FAKE_SESSIONS_MODE": "ok",
        })
        time.sleep(0.2)
        calls_during = sum(1 for c in read_calls(log) if c[0] == "sessions")
        check(calls_during == 1, "failed refresh backs off instead of retrying: %d" % calls_during)

        # Expire spend.failed -> next scan succeeds and writes spend.json
        old = time.time() - 605
        os.utime(str(cache / "spend.failed"), (old, old))
        run_bin(["--print", "--crew"], home, fdir, {
            "OMNIWM_AGENTS_LINUX": "1",
            "OMNIWM_AGENTS_PROC": str(root),
            "FAKE_SESSIONS_MODE": "ok",
        })
        deadline = time.monotonic() + 3
        while (not (cache / "spend.json").exists() or (cache / "spend.failed").exists() or (cache / "spend.lock").exists()) and time.monotonic() < deadline:
            time.sleep(0.05)
        check((cache / "spend.json").exists() and not (cache / "spend.failed").exists(),
              "after backoff expiry, refresh succeeds and clears spend.failed")

        # Fresh cache writes nothing and triggers no refresh
        calls_after = sum(1 for c in read_calls(log) if c[0] == "sessions")
        r_fresh = run_bin(["--print", "--crew"], home, fdir, {
            "OMNIWM_AGENTS_LINUX": "1",
            "OMNIWM_AGENTS_PROC": str(root),
        })
        out = json.loads(r_fresh.stdout)
        check(out["spend"] and out["spend"]["today"] == 4.37, "fresh cache is read: %r" % out["spend"])
        check(sum(1 for c in read_calls(log) if c[0] == "sessions") == calls_after, "fresh cache triggers no refresh")


if __name__ == "__main__":
    if not BIN.exists():
        print("FAIL binary missing:", BIN)
        sys.exit(1)
    test_linux()
    test_macos()
    test_spend()
    if failures:
        print("OMNIWM_AGENTS_TEST_FAIL: %d check(s) failed" % len(failures))
        sys.exit(1)
    print("OMNIWM_AGENTS_TEST_PASS")
