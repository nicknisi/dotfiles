#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
repo="$tmp/checkout"
mkdir -p "$repo/config/omniwm/shell" "$repo/home" "$tmp/home" "$tmp/bin"
cp "$root/mise.toml" "$repo/"
cp -R "$root/config/rex" "$repo/config/"
ln -s "$root/themes" "$repo/themes"
ln -s "$root/bin" "$repo/bin"
touch "$repo/home/.fixture"
printf '#!/bin/sh\necho Darwin\n' >"$tmp/bin/uname"
cat >"$tmp/bin/rex" <<'SH'
#!/bin/sh
set -eu
test -f "$HOME/.config/rex/init.lua"
test -z "${REX_SERVER:-}"
case "$*" in
  '--autostart=false keymap --json')
    exists=false
    if [ -f "$HOME/reloads" ]; then exists=true; fi
    printf '{"config":{"path":"%s/.config/rex/init.lua","exists":%s}}\n' "$HOME" "$exists" ;;
  '--autostart=false config reload') echo reload >>"$HOME/reloads" ;;
  *) exit 1 ;;
esac
SH
chmod +x "$tmp/bin/"*
apply() {
  env -i HOME="$tmp/home" PATH="$tmp/bin:$PATH" REX_SERVER=remote MISE_OFFLINE=1 \
    MISE_TRUSTED_CONFIG_PATHS="$repo" mise -C "$repo" bootstrap dotfiles apply --yes
}

apply
palette="$repo/config/omniwm/shell/themes/dotfiles.luau"
grep -q 'fireside' "$palette"
rm "$palette"
current="$tmp/home/.local/state/theme/current/theme"
mkdir -p "$current"
echo selected >"$current/omniwm.luau"
apply
cmp "$current/omniwm.luau" "$palette"
echo custom >"$palette"
apply
grep -qx custom "$palette"
[[ $(<"$tmp/home/reloads") == reload ]]

echo DOTFILES_APPS_PASS
