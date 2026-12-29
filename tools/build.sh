#!/bin/sh
# Build and install Blood tools from tools/ into ~/.local/bin.
# Rebuilds a binary only when missing or older than its sources (pass --force to rebuild all).
set -eu

FORCE=0
[ "${1:-}" = "--force" ] && FORCE=1

TOOLS_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
OUT_DIR="${LOCAL_BIN:-$HOME/.local/bin}"
mkdir -p "$OUT_DIR"

BLOOD="${BLOOD_BIN:-}"
if [ -z "$BLOOD" ]; then
  if command -v blood >/dev/null 2>&1; then
    BLOOD=$(command -v blood)
  elif [ -x "$HOME/.blood/bin/blood" ]; then
    BLOOD="$HOME/.blood/bin/blood"
  fi
fi

if [ -z "$BLOOD" ] || [ ! -x "$BLOOD" ]; then
  echo "tools/build.sh: blood compiler (>= 0.0.25) not found on PATH or at ~/.blood/bin/blood; install Blood before bootstrapping" >&2
  exit 1
fi

needs_build() {
  bin=$1
  dir=$2
  [ "$FORCE" = 1 ] && return 0
  [ ! -x "$bin" ] && return 0
  [ "$TOOLS_DIR/workspace.blood" -nt "$bin" ] && return 0
  for src in "$dir"/*.blood "$dir"/*.c; do
    [ -e "$src" ] || continue
    [ "$src" -nt "$bin" ] && return 0
  done
  return 1
}

build_one() {
  bin_name=$1
  pkg_entry=$2
  pkg_dir="$TOOLS_DIR/$bin_name"
  dest="$OUT_DIR/$bin_name"
  if needs_build "$dest" "$pkg_dir"; then
    tmp="$dest.new.$$"
    if ! (cd "$TOOLS_DIR" && "$BLOOD" build "$pkg_entry" -o "$tmp"); then
      rm -f "$tmp"
      exit 1
    fi
    mv "$tmp" "$dest"
    chmod 755 "$dest"
    printf 'built %s\n' "$dest"
  fi
}

build_one omniwm-agents   omniwm_agents.main
build_one omniwm-monitors omniwm_monitors.main
build_one crew-jump       crew_jump.main
build_one taildrop        taildrop.main
build_one shell-lock      shell_lock.main
