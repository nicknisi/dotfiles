#!/usr/bin/env bash
# Run the installer from outside a non-default checkout with only harmless tasks.
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
repo="$tmp/my checkout"
config="$repo/config/mise"
settings=home/.pi/agent/settings.json
mkdir -p "$config" "$repo/home/.pi/agent" "$repo/config/nvim"
cp "$root/mise.toml" "$root/.gitattributes" "$repo/"
awk '/^\[tasks.bootstrap\]/{copy=1; print; next} /^\[/{copy=0} copy' \
  "$root/config/mise/config.toml" >"$config/config.toml"
# Fail if the container runs package hooks. Check that its config overlay was read.
cat >"$config/config.devcontainer.toml" <<'EOF'
[bootstrap.hooks.post-tools]
run = 'touch "$HOME/overlay-loaded"'
[bootstrap.hooks.post-packages]
run = 'exit 1'
EOF
printf '%s\n' '{"lastChangelogVersion":"1","extensionChangelogVersions":{"pkg":"2"},"quietStartup":true}' >"$repo/$settings"
git init -q "$repo"
install() {
  mkdir -p "$tmp/$1"
  env -i HOME="$tmp/$1" PATH="$PATH" MISE_OFFLINE=1 MISE_ENV="$2" DOTFILES_DIR="$repo" \
    bash "$root/install.sh" >"$tmp/log"
  [[ $tmp/$1/.config/nvim -ef $repo/config/nvim && $tmp/$1/.pi -ef $repo/home/.pi ]]
  git -C "$repo" add --renormalize -- "$settings"
  git -C "$repo" show ":$settings" | jq -e '. == {quietStartup:true}' >/dev/null
  jq -e '.extensionChangelogVersions.pkg == "2" and .lastChangelogVersion == "1"' "$repo/$settings" >/dev/null
}
git -C "$repo" add -N -- "$settings"
install desktop ''
git -C "$repo" config --unset filter.pi-settings.clean
install ubuntu devcontainer
[[ -e $tmp/ubuntu/overlay-loaded && ! -e $tmp/desktop/overlay-loaded ]]
env -i HOME="$tmp/ubuntu" PATH="$PATH" MISE_OFFLINE=1 MISE_ENV=devcontainer DOTFILES_DIR="$repo" \
  bash "$root/install.sh" --dry-run >"$tmp/plan"
grep -Fq -- '--skip packages,files,services' "$tmp/plan"
git -C "$repo" diff --exit-code -- "$settings"
echo INSTALL_PASS
