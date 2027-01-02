#!/usr/bin/env bash
# Blood `shell-lock` against a fake qs and a fake hyprlock on PATH (PLAN M8):
# it exits 0 once the lock answers secure, falls back to hyprlock when the
# lock never does (stopping it first) or dies early, and starts nothing when a
# lock already answers. Two runs at once start one lock and no fallback. Its
# watcher relaunches a lock that died locked, leaves one that marked its
# unlock, and gives up to hyprlock after 3 relaunches. No real Quickshell,
# compositor or lock is involved.
set -euo pipefail

BIN="${SHELL_LOCK_BIN:-$HOME/.local/bin/shell-lock}"
[ -x "$BIN" ] || { echo "SHELL_LOCK_TEST_FAIL: missing binary $BIN" >&2; exit 1; }

ALLOW_NON_LINUX=""
if [ "$(uname -s)" != Linux ]; then
  ALLOW_NON_LINUX="SHELL_LOCK_ALLOW_NON_LINUX=1"
fi

TMP=$(mktemp -d)
# Watchers first (killing a lock under a watcher relaunches it), then locks.
stop_all() {
  pkill -f "shell-lock --watch [0-9]+ $TMP/" 2>/dev/null || true
  pkill -f "$TMP/bin/qs" 2>/dev/null || true
  sleep 0.2
}
cleanup() {
  stop_all
  rm -rf -- "$TMP"
}
trap cleanup EXIT
mkdir -p "$TMP/bin" "$TMP/state" "$TMP/rt"

cat >"$TMP/bin/qs" <<'EOF'
#!/usr/bin/env bash
state=$FAKE_QS_STATE
if [ "${1:-}" = ipc ]; then
  echo "$*" >>"$state/ipc"
  case "$*" in
    *"call lock inspect"*)
      [ -f "$state/noipc" ] && exit 0
      if [ -f "$state/running" ]; then
        if [ -f "$state/unlocked" ]; then echo '{"locked":false}'; else echo '{"locked":true}'; fi
      fi
      exit 0 ;;
  esac
  n=$(cat "$state/polls" 2>/dev/null || echo 0)
  n=$((n + 1))
  echo "$n" >"$state/polls"
  if [ -f "$state/presecure" ]; then echo true; exit 0; fi
  if [ -f "$state/running" ] && [ -n "${FAKE_QS_SECURE_AT:-}" ] && [ "$n" -ge "$FAKE_QS_SECURE_AT" ]; then
    echo true
  else
    echo false
  fi
  exit 0
fi
echo "$*" >"$state/args"
echo start >>"$state/starts"
echo "${SHELL_LOCK_DONE:-}" >"$state/done-path"
[ "${FAKE_QS_MODE:-}" = die ] && exit 1
[ -f "$state/running" ] && exit 1
touch "$state/running"
trap 'rm -f "$state/running"; echo TERM >"$state/signal"; exit 0' TERM
while :; do sleep 0.05; done
EOF
cat >"$TMP/bin/hyprlock" <<'EOF'
#!/usr/bin/env bash
echo "hyprlock $*" >"$FAKE_QS_STATE/hyprlock"
EOF
chmod +x "$TMP/bin/qs" "$TMP/bin/hyprlock"
touch "$TMP/lock.qml"

fail() { echo "SHELL_LOCK_TEST_FAIL: $*" >&2; exit 1; }

run_bg_qs() {
  if command -v setsid >/dev/null 2>&1; then
    FAKE_QS_STATE="$TMP/state" setsid "$TMP/bin/qs" -n -p "$TMP/lock.qml" --no-color >/dev/null 2>&1 &
  else
    FAKE_QS_STATE="$TMP/state" "$TMP/bin/qs" -n -p "$TMP/lock.qml" --no-color >/dev/null 2>&1 &
  fi
}

# run NAME [ENV=VAL...]: shell-lock with the fakes, from a clean state.
run() {
  local name=$1
  shift
  rm -rf "$TMP/state"
  mkdir -p "$TMP/state"
  [ "${PRESECURE:-0}" = 1 ] && touch "$TMP/state/presecure"
  set +e
  env PATH="$TMP/bin:/usr/bin:/bin" HOME="$TMP" FAKE_QS_STATE="$TMP/state" XDG_RUNTIME_DIR="$TMP/rt" \
    SHELL_LOCK_QML="$TMP/lock.qml" SHELL_LOCK_WAIT=6 SHELL_LOCK_WATCH=0.1 SHELL_LOCK_LOG="$TMP/watch.log" \
    ${ALLOW_NON_LINUX:+$ALLOW_NON_LINUX} "$@" \
    "$BIN" >"$TMP/out" 2>&1
  code=$?
  set -e
  echo "-- $name: exit $code"
}

# Non-Linux guard when override is absent.
if [ "$(uname -s)" != Linux ]; then
  set +e
  out=$("$BIN" 2>&1)
  rc=$?
  set -e
  [ "$rc" = 1 ] || fail "non-Linux without override should exit 1 (got $rc)"
  grep -q "Linux only" <<<"$out" || fail "non-Linux should say Linux only: $out"
fi

# Locks: the instance answers secure on the third poll.
run "secure" FAKE_QS_SECURE_AT=3
[ "$code" = 0 ] || fail "secure lock should exit 0 ($(cat "$TMP/out"))"
[ ! -f "$TMP/state/hyprlock" ] || fail "no fallback when the lock is secure"
grep -q -- "-n -p $TMP/lock.qml" "$TMP/state/args" || fail "starts qs -n -p <lock.qml>: $(cat "$TMP/state/args")"
grep -q "ipc -p $TMP/lock.qml call lock secure" "$TMP/state/ipc" || fail "asks lock secure"
[ -f "$TMP/state/running" ] || fail "the lock keeps running after shell-lock exits"
done_path=$(cat "$TMP/state/done-path")
case "$done_path" in "$TMP/rt/shell-lock."*.unlocked) ;; *) fail "the lock gets an unlock mark under XDG_RUNTIME_DIR: $done_path" ;; esac
[ ! -e "$done_path" ] || fail "the unlock mark does not exist before an unlock"
pgrep -f "shell-lock --watch [0-9]+ $done_path" >/dev/null || fail "a watcher stays behind"

wait_for() {
  local n=0
  while [ "$n" -lt $(($2 * 10)) ]; do
    eval "$1" && return 0
    sleep 0.1
    n=$((n + 1))
  done
  return 1
}
starts() { wc -l <"$TMP/state/starts" | tr -d ' '; }

# The lock dies locked (no unlock mark): the watcher starts a new one.
pkill -TERM -f "$TMP/bin/qs -n" 2>/dev/null || true
wait_for '[ "$(starts)" = 2 ] && [ -f "$TMP/state/running" ]' 4 || fail "the watcher relaunches a lock that died locked (starts $(starts))"
grep -q "died while locked; starting a new one" "$TMP/watch.log" || fail "the watcher says why: $(cat "$TMP/watch.log")"
[ ! -f "$TMP/state/hyprlock" ] || fail "a relaunch, not the fallback"
done2=$(cat "$TMP/state/done-path")
[ "$done2" != "$done_path" ] || fail "each lock gets its own unlock mark"
wait_for 'pgrep -f "shell-lock --watch [0-9]+ $done2" >/dev/null' 3 || fail "the relaunched lock has its own watcher"

# A real unlock: lock.qml creates the mark, then ends. Nothing relaunches.
touch "$done2"
pkill -TERM -f "$TMP/bin/qs -n" 2>/dev/null || true
sleep 1.2
[ "$(starts)" = 2 ] || fail "no relaunch after a marked unlock (starts $(starts))"
[ ! -e "$done2" ] || fail "the watcher removes the mark"
pgrep -f "shell-lock --watch [0-9]+ $TMP/" >/dev/null && fail "the watcher ends with the lock"
stop_all

# The third relaunch in a row: hyprlock instead.
: >"$TMP/watch.log"
run "relaunch cap" FAKE_QS_SECURE_AT=3 SHELL_LOCK_RELAUNCH=3
[ "$code" = 0 ] || fail "the capped chain still locks first ($(cat "$TMP/out"))"
pkill -TERM -f "$TMP/bin/qs -n" 2>/dev/null || true
wait_for '[ -f "$TMP/state/hyprlock" ]' 3 || fail "after 3 relaunches the watcher runs hyprlock"
[ "$(starts)" = 1 ] || fail "and starts no fourth lock (starts $(starts))"
grep -q "died while locked 3 times" "$TMP/watch.log" || fail "says why: $(cat "$TMP/watch.log")"
stop_all

# Two runs at once: second waits for first, no fallback.
rm -rf "$TMP/state"
mkdir -p "$TMP/state"
both() {
  env PATH="$TMP/bin:/usr/bin:/bin" HOME="$TMP" FAKE_QS_STATE="$TMP/state" XDG_RUNTIME_DIR="$TMP/rt" \
    SHELL_LOCK_QML="$TMP/lock.qml" SHELL_LOCK_WAIT=20 SHELL_LOCK_WATCH=0.1 SHELL_LOCK_LOG="$TMP/watch.log" FAKE_QS_SECURE_AT=10 \
    ${ALLOW_NON_LINUX:+$ALLOW_NON_LINUX} "$BIN"
}
both >"$TMP/out1" 2>&1 &
first=$!
sleep 0.3
set +e
both >"$TMP/out2" 2>&1
code2=$?
wait "$first"
code1=$?
set -e
echo "-- overlap: exit $code1 and $code2"
[ "$code1" = 0 ] && [ "$code2" = 0 ] || fail "both runs exit 0 ($code1 $code2): $(cat "$TMP/out1" "$TMP/out2")"
[ ! -f "$TMP/state/hyprlock" ] || fail "no fallback races the lock: $(cat "$TMP/out2")"
[ "$(starts)" = 2 ] || fail "the second run tried once and was refused (starts $(starts))"
pgrep_count() {
  local n
  n=$(pgrep -f "$1" 2>/dev/null | wc -l | tr -d ' ')
  echo "${n:-0}"
}
[ "$(pgrep_count "$TMP/bin/qs -n")" = 1 ] || fail "one lock instance"
[ "$(pgrep_count "shell-lock --watch [0-9]+ $TMP/")" = 1 ] || fail "one watcher, the first run's"
stop_all

# Leftover unlocked instance -> fallback immediately.
rm -rf "$TMP/state"
mkdir -p "$TMP/state"
touch "$TMP/state/unlocked"
run_bg_qs
sleep 0.3
set +e
env PATH="$TMP/bin:/usr/bin:/bin" HOME="$TMP" FAKE_QS_STATE="$TMP/state" XDG_RUNTIME_DIR="$TMP/rt" \
  SHELL_LOCK_QML="$TMP/lock.qml" SHELL_LOCK_WAIT=6 SHELL_LOCK_WATCH=0.1 SHELL_LOCK_LOG="$TMP/watch.log" \
  ${ALLOW_NON_LINUX:+$ALLOW_NON_LINUX} "$BIN" >"$TMP/out" 2>&1
code=$?
set -e
echo "-- leftover unlocked instance: exit $code"
[ -f "$TMP/state/hyprlock" ] || fail "a leftover unlocked instance is not a lock: falls back ($(cat "$TMP/out"))"
grep -q "exited before locking" "$TMP/out" || fail "says why: $(cat "$TMP/out")"
stop_all

# Silent pending instance -> waits out polls, falls back.
rm -rf "$TMP/state"
mkdir -p "$TMP/state"
touch "$TMP/state/noipc"
run_bg_qs
sleep 0.3
set +e
env PATH="$TMP/bin:/usr/bin:/bin" HOME="$TMP" FAKE_QS_STATE="$TMP/state" XDG_RUNTIME_DIR="$TMP/rt" \
  SHELL_LOCK_QML="$TMP/lock.qml" SHELL_LOCK_WAIT=6 SHELL_LOCK_WATCH=0.1 SHELL_LOCK_LOG="$TMP/watch.log" \
  ${ALLOW_NON_LINUX:+$ALLOW_NON_LINUX} "$BIN" >"$TMP/out" 2>&1
code=$?
set -e
echo "-- silent pending instance: exit $code"
[ -f "$TMP/state/hyprlock" ] || fail "a lock that never commits is no lock: falls back ($(cat "$TMP/out"))"
grep -q "other lock screen did not report a committed lock" "$TMP/out" || fail "says why: $(cat "$TMP/out")"
stop_all

# Planted symlink unlock mark -> watcher still relaunches.
run "planted mark" FAKE_QS_SECURE_AT=3
[ "$code" = 0 ] || fail "locks first ($(cat "$TMP/out"))"
planted=$(cat "$TMP/state/done-path")
ln -s "$TMP/lock.qml" "$planted"
pkill -TERM -f "$TMP/bin/qs -n" 2>/dev/null || true
wait_for '[ "$(starts)" = 2 ] && [ -f "$TMP/state/running" ]' 4 || fail "a symlinked mark does not stop the relaunch (starts $(starts))"
rm -f "$planted"
stop_all

# Displaced lock -> --unlocked ends it without relaunch, next request locks fresh.
run "displaced" FAKE_QS_SECURE_AT=1
[ "$code" = 0 ] || fail "locks first ($(cat "$TMP/out"))"
displaced=$(cat "$TMP/state/done-path")
wait_for 'pgrep -f "shell-lock --watch [0-9]+ $displaced" >/dev/null' 3 || fail "a watcher stays behind"
lockenv() {
  env PATH="$TMP/bin:/usr/bin:/bin" HOME="$TMP" FAKE_QS_STATE="$TMP/state" XDG_RUNTIME_DIR="$TMP/rt" \
    SHELL_LOCK_QML="$TMP/lock.qml" SHELL_LOCK_WAIT=6 SHELL_LOCK_WATCH=0.1 SHELL_LOCK_LOG="$TMP/watch.log" FAKE_QS_SECURE_AT=1 \
    ${ALLOW_NON_LINUX:+$ALLOW_NON_LINUX} "$@"
}
lockenv "$BIN" --unlocked || fail "--unlocked exits 0"
wait_for '[ ! -f "$TMP/state/running" ]' 3 || fail "--unlocked ends the displaced lock instance"
wait_for '! pgrep -f "shell-lock --watch [0-9]+ $TMP/" >/dev/null' 3 || fail "its watcher ends"
sleep 1.5
[ "$(starts)" = 1 ] || fail "no relaunch after --unlocked (starts $(starts))"
[ ! -f "$TMP/state/running" ] || fail "no lock instance after --unlocked"
[ ! -f "$TMP/state/hyprlock" ] || fail "no fallback after --unlocked"
lockenv "$BIN" >"$TMP/out" 2>&1 || fail "the next lock request locks ($(cat "$TMP/out"))"
[ "$(starts)" = 2 ] || fail "the next request starts a new lock, not a no-op (starts $(starts))"
stop_all
lockenv "$BIN" --unlocked || fail "--unlocked with no lock exits 0"

# No usable XDG_RUNTIME_DIR -> straight to hyprlock.
run "no runtime dir" XDG_RUNTIME_DIR=
[ -f "$TMP/state/hyprlock" ] || fail "falls back without XDG_RUNTIME_DIR"
[ ! -f "$TMP/state/args" ] || fail "starts no lock without a private runtime dir"
grep -q "XDG_RUNTIME_DIR is not a directory" "$TMP/out" || fail "says why: $(cat "$TMP/out")"

# Never secure -> TERM then hyprlock.
run "never secure"
[ "$code" = 0 ] || fail "the fallback's exit status ($code)"
[ -f "$TMP/state/hyprlock" ] || fail "falls back to hyprlock when the lock is never secure"
[ "$(cat "$TMP/state/signal" 2>/dev/null)" = TERM ] || fail "stops the lock before falling back"
[ "$(cat "$TMP/state/polls")" -ge 7 ] || fail "polls SHELL_LOCK_WAIT times plus the first check"
grep -q "did not report a committed lock" "$TMP/out" || fail "says why it fell back"
pgrep -f "shell-lock --watch [0-9]+ $TMP/" >/dev/null && fail "no watcher for a lock that never locked"
stop_all

# Dies at once -> falls back without waiting out polls.
run "dies" FAKE_QS_MODE=die
[ -f "$TMP/state/hyprlock" ] || fail "falls back when the lock exits"
grep -q "exited before locking" "$TMP/out" || fail "says the lock exited"

# Already secure -> nothing starts.
PRESECURE=1 run "already secure"
PRESECURE=0
[ "$code" = 0 ] || fail "already locked exits 0"
[ ! -f "$TMP/state/args" ] || fail "starts no second lock"
[ ! -f "$TMP/state/hyprlock" ] || fail "no fallback when already locked"

# No lock config -> straight to hyprlock.
run "no config" SHELL_LOCK_QML="$TMP/missing.qml"
[ -f "$TMP/state/hyprlock" ] || fail "falls back with no lock.qml"
[ ! -f "$TMP/state/args" ] || fail "starts no qs without a config"

# Custom fallback with args.
run "fallback args" SHELL_LOCK_FALLBACK="hyprlock --immediate"
grep -q "hyprlock --immediate" "$TMP/state/hyprlock" || fail "runs SHELL_LOCK_FALLBACK with its arguments"

# Usage.
"$BIN" --help | grep -q "clear_crashed_lockscreen" || fail "--help documents TTY recovery"
"$BIN" --help | grep -q "Testing real PAM" || fail "--help has the real-PAM steps"
set +e
"$BIN" --bogus >/dev/null 2>&1
code=$?
set -e
[ "$code" = 2 ] || fail "unknown argument exits 2"

echo SHELL_LOCK_TEST_PASS
