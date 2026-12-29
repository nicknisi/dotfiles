# Dotfiles

These are my actual dotfiles, not a starter kit. I use them on Apple Silicon macOS and an Arch Linux desktop. The Ubuntu devcontainer checks the portable terminal setup without installing either desktop.

> [!NOTE]
> If you came here from my [vim + tmux](https://www.youtube.com/watch?v=5r6yzFEXajQ) talk, the repository at the time of that recording is [still available](https://github.com/nicknisi/dotfiles/tree/aa72bed5c4ecec540a31192581294818b69b93e2). The current setup is substantially different.


<img width="3600" height="2338" alt="capture_20260822_095935" src="https://github.com/user-attachments/assets/96e69aca-610c-4679-9bb7-b03014cda3b4" />

## What this sets up

| Area | Current choice |
| --- | --- |
| Machine setup | Mise bootstrap and tasks |
| Terminal | Ghostty, with WezTerm and Kitty configs still tracked |
| Shell and prompt | zsh and Starship |
| Multiplexer | tmux |
| Editor | Neovim with lazy.nvim |
| Window management | OmniWM on macOS, Hyprland on Arch |
| CLI agents | Pi and Claude Code |
| Agent orchestration | Fleet |
| Fonts and color | Monaspace, Symbols Nerd Font, Tokyo Night |

## Install

Run this on a Mac:

```bash
curl -fsSL https://raw.githubusercontent.com/nicknisi/dotfiles/main/install.sh | bash
```

The installer checks for Git, clones this repository, installs Mise, and bootstraps the machine, then explicitly applies the dotfile links. On a Mac without the Xcode Command Line Tools, the first run opens Apple's installer and stops. Run the command again after the tools finish installing.

The bootstrap expects:

- on macOS, Apple Silicon Homebrew paths under `/opt/homebrew`
- on my Arch desktop, Git and an AUR helper (`yay` or `paru`) for missing AUR packages
- the [Blood](https://blood-lang.org/) compiler (`>= 0.0.25`, on `PATH` or at `~/.blood/bin/blood`) to build the helpers in `tools/` into `~/.local/bin`
- a working GitHub SSH key for the additional repositories declared in `[bootstrap.repos]`

After the install, open a new login shell and configure the machine-local Git identity:

```bash
mise run setup-git
```

The Git task asks for a name, email, and GitHub username, then writes `~/.gitconfig-local`. That file is included by the tracked Git config but never committed.

### Preview the install

```bash
curl -fsSL https://raw.githubusercontent.com/nicknisi/dotfiles/main/install.sh | bash -s -- --dry-run
```

Set `NO_COLOR=1` for plain output.

### Run it by hand

For an existing checkout, run `bash install.sh` with `DOTFILES_DIR` set to its absolute path. Otherwise the installer uses `~/Developer/dotfiles`. It also links an existing `~/code` or `~/Developer` to the missing name so companion checkouts resolve under `~/Developer`.

These are the equivalent first-run steps for a Mac with the default checkout location:

```bash
xcode-select --install # only when Git is missing

git clone https://github.com/nicknisi/dotfiles.git ~/Developer/dotfiles
curl -fsSL https://mise.run | sh
export PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"

MISE_GLOBAL_CONFIG_FILE=~/Developer/dotfiles/config/mise/config.toml \
  mise bootstrap --yes --skip-dirty
mise trust ~/Developer/dotfiles
mise -C ~/Developer/dotfiles bootstrap dotfiles apply --yes
```

## How bootstrap works

- [`config/mise/config.toml`](config/mise/config.toml) is the global machine configuration. It declares tools, packages, services, system files, companion repositories, the login shell, preferences and tasks. The installer points Mise here before `~/.config/mise` exists.
- [`mise.toml`](mise.toml) at the checkout root declares the symlinks and the macOS post-link hook. Bootstrap can discover it inside a trusted checkout. From elsewhere, the global config alone doesn't include the links. That's why the installer explicitly runs the link step with `-C`.

On macOS the pre-packages hook ensures Homebrew is installed. [`bootstrap-macos.sh`](config/mise/bootstrap-macos.sh) builds the calendar helper and installs OmniWM LaunchAgents. After linking, the root hook seeds a missing palette and reloads a local Rex server that started without its config.

On Arch, Mise installs pacman packages, system services and root-owned files (including the tty1 login setup). [`bootstrap-arch.sh`](config/mise/bootstrap-arch.sh) handles AUR packages and user services. In the [Ubuntu devcontainer](#linux-devcontainer), use `bash install.sh`, not a bare full bootstrap: the installer skips desktop packages, system files and services.

### Verify the setup

Run `bin/dotfiles-doctor` from the checkout or `dotfiles-doctor` from a new login shell. It checks the links, core commands, Git clean filter, local Pi dependencies and the current platform without installing or restarting anything. Failed checks give a nonzero exit status. A stopped Rex server or an Arch session outside Wayland skips the corresponding runtime check.

After changing Pi sources or bootstrap, run these offline checks from the checkout:

```bash
python3 bin/tests/pi-bootstrap.py
bash bin/tests/install.sh
bash bin/tests/bootstrap.sh
bash bin/tests/dotfiles-apps.sh
bash bin/tests/dotfiles-doctor.sh
```

The Pi test uses a temporary home, stand-ins for declared repositories and a local Git origin for Riker. It checks the actual post-tools hook and local paths, not remote access or package installation.

### Mise tasks

```bash
mise tasks
```

| Task | Purpose |
| --- | --- |
| `mise run bootstrap` | Register the `pi-settings` Git clean filter |
| `mise run install-homebrew` | Install Homebrew with the official installer if needed |
| `mise run setup-git` | Write the machine-local Git identity |
| `mise run update:all` | Run every scoped update task in sequence |
| `mise run update:system` | Update Homebrew or pacman/AUR packages |
| `mise run update:tools` | Update mise-managed tools, uv tools, and Pi extensions |
| `mise run update:plugins` | Update Neovim and zsh plugins |
| `mise run update:dotfiles` | Fast-forward this repo on `main`, then run `pi-doctor` |

See [the machine manifest](config/mise/config.toml) for the current tool, package and SSH checkout lists. `mise run bootstrap` just registers the Git filter. It is not the full `mise bootstrap` command.

## Repository layout

| Path | What it contains | Destination |
| --- | --- | --- |
| `config/` | App configuration | `~/.config/*` |
| `home/` | Home-directory configuration | `~/.claude`, `~/.pi`, and `~/.zshenv` |
| `bin/` | Personal commands placed on `PATH` | Used directly from this checkout |
| `tools/` | Larger one-off tools and build helpers | Run from the repository |
| `install.sh` | Bare-machine bootstrap | Run directly or through `curl` |
| `.devcontainer/` | Ubuntu development environment and smoke test | Local Docker container |

Mise links directories rather than copying individual files. The two declarations are intentionally broad:

```toml
[dotfiles]
"~/.config/*" = "config/*"
"~/.??*" = "home/.??*"
```

Sources resolve relative to the declaring `mise.toml`, so the checkout can move. Declaring them in the global config instead would resolve them under `~/.config`, not the checkout.

### Manage dotfile links

Run these inside the trusted checkout or use `mise -C "$DOTFILES_DIR" bootstrap dotfiles …`.

```bash
mise bootstrap dotfiles status
mise bootstrap dotfiles apply --yes
mise bootstrap dotfiles apply --yes ~/.config/nvim
mise bootstrap dotfiles unapply --yes
mise bootstrap dotfiles unapply --yes ~/.config/nvim
```

Unapply a target before deleting or renaming its source. Mise refuses to overwrite a real file with a symlink unless you pass `--force`.

To inspect old dangling links:

```bash
find ~/.config -type l ! -exec test -e {} \; -print
find ~ -maxdepth 1 -type l ! -exec test -e {} \; -print
```

Those commands only print candidates. Check each target before removing it.

## Shell and prompt

`home/.zshenv` establishes the XDG paths, finds the repository through the `~/.zshenv` symlink, and exports `EDITOR=nvim` and `GIT_EDITOR=nvim`. `config/zsh/.zshrc` handles the interactive shell.

The shell config:

- activates Mise for per-directory tool versions
- initializes completion, fzf, and zoxide
- adds the repository's `bin/`, `~/bin`, `~/.local/bin`, Bun, Cargo, pnpm, GNU grep, and `/usr/local/sbin` paths
- sets `CODE_DIR` to `~/code` when it exists, otherwise `~/Developer`
- installs the local zsh plugins with the `zfetch` function
- loads `~/.zshenv.local`, `~/.localrc`, and `~/.zshrc.local` when present

The configured plugins are zsh-async, zsh-syntax-highlighting, zsh-autosuggestions, zsh-npm-scripts-autocomplete, and fzf-tab. `mise run update:plugins` pulls their Git checkouts.

Starship renders a two-line prompt. The left side shows the full directory and a Node version when the directory contains `package.json` or `node_modules`. The right side shows Git state, the branch, and suspended jobs. The prompt symbol is cyan after success and red after failure.

## Terminal

Ghostty is the terminal this tmux config targets. Its config uses Tokyo Night light and dark themes, Monaspace, a translucent blurred background, CSI-u modified keys, and `cmd+s` as a prefix for native splits and tabs.

The bootstrap installs WezTerm too, and a Kitty config remains in the tree.

## Themes

`theme` switches the whole desktop at once, on Linux and macOS:

```bash
theme                 # pick a theme and wallpaper with fzf
theme nord 2          # switch; 2 = second wallpaper
theme next            # cycle (SUPER+0 under Hyprland)
theme bg next         # only the wallpaper (SUPER+CTRL+0)
theme picker          # the grid picker; "Theme" and "Wallpaper" in wofi open it
theme list            # every pack with its swatches and tagline
```

The picker is `config/quickshell/ThemePicker.qml`: a grid of packs (Tab switches to the current pack's wallpapers), type to filter, the arrows move, Enter applies. The focused pack previews live: the island, the bars and the panels take its palette until you press Enter or back out, and nothing is written before Enter. In island mode the island grows into the picker; in the classic bars it is a panel under the bar. `bin/theme _rows` feeds it each pack's rows (mode, background, foreground and palette) as JSON, and `theme thumbs` caches thumbnails under `~/.cache/theme/thumbs`.

A pack is `themes/<name>/colors.toml` plus `backgrounds/`; a theme repo laid out that way drops in unchanged. On a switch, `bin/theme` renders `themes/templates/*.tpl` from the palette into `~/.local/state/theme/current/theme/` and every app reads from there: ghostty, kitty, wezterm, tmux, nvim (aether), btop, LazyGit, Delta, fzf, Starship, Pi, and Claude Code on both platforms; Hyprland borders, hyprlock, wofi, the Quickshell bar, and GTK dark/light on Linux; the system appearance and Slack on macOS. A pack may ship a file under a template's name to hand-tune that one app. `bin/theme-color` resolves a `colors.toml` into the full palette (`--all`, `--json`) and is the renderer. Run `theme <name>` once on a fresh machine: hyprlock and hyprpaper read the state dir and have nothing until then.

## tmux

The prefix is `control-a`. I remap Caps Lock to Control, so this is less awkward than the default `control-b`.

| Key after the prefix | Action |
| --- | --- |
| `h`, `j`, `k`, `l` | Move between panes |
| `H`, `J`, `K`, `L` | Resize a pane by ten cells |
| `|` | Split to the right |
| `-` | Split below |
| `g` | Open lazygit in a popup |
| `s` | Open the `tm` session picker |
| `y` | Open Fleet in a popup |
| `n` | Jump to the next waiting agent pane |
| `f` | Toggle the Fleet sidebar |
| `T` | Toggle the status bar |

The status bar sits at the top. It shows the session on the left, then Fleet state and Git status on the right. The theme follows the macOS light or dark appearance and uses Nerd Font separators.

`tm` is installed as a compiled Mise tool. `bin/tm` is the fallback implementation and uses fzf to switch, create, refresh, and delete sessions.

Set `TMUX_MINIMAL=1` in a local shell file to hide the status bar while a session has one window:

```bash
export TMUX_MINIMAL=1
```

The tmux config also forwards truecolor, italics, undercurl, modified Enter keys, OSC 8 links, and terminal graphics through Ghostty. Those settings are there for Neovim and terminal agents, not decoration.

## Neovim

`config/nvim/init.lua` calls the local `nisi` module. That module bootstraps lazy.nvim, loads the plugin specs under `config/nvim/lua/nisi/plugins/`, and enables the Copilot, Python, and fzf extras.

The active setup uses a transparent background and chooses the Tokyo Night colorscheme after checking the macOS appearance. The first launch needs network access because it clones lazy.nvim and the plugin set.

Useful commands:

```bash
nvim          # Open the editor
vimu          # Run Lazy sync without opening the UI
```

Open `:Lazy` inside Neovim to inspect or update individual plugins.

## Git and worktrees

The tracked Git config lives at `config/git/config`. It sets `main` as the default branch, uses delta for paging, rebases pulls, enables rerere, auto-stashes rebases, and includes the untracked `~/.gitconfig-local` identity file.

The worktree tooling is available through Git's external-command convention:

```bash
git wt create my-feature
git wt create --pr 123
git wt status
git wt go
git wt prune
```

`git wt create` resolves local branches, remote branches, and GitHub pull requests before creating a new branch. New branches default to the prefix from `git config github.user`. `git wt status` shows dirty, merged, closed, and prunable worktrees.

## Pi, Claude Code, and Fleet

Both agent configurations are tracked, but their runtime data is not.

### Pi

`home/.pi/agent/settings.json` mixes npm and Git packages with local sources. Bootstrap clones Karen and personal-workos-skills directly. After tools are installed, the post-tools hook creates a detached `~/Developer/riker-live` worktree from `~/Developer/riker`. Switching branches in the development checkout doesn't change the running extension. Use `riker update` to advance the live checkout.

Because `~/.pi` links into this repository, `.gitignore` excludes auth, sessions, caches and other runtime files. The Git clean filter strips only `lastChangelogVersion` and `extensionChangelogVersions` from settings on the way into Git. Pi keeps them locally. On an existing machine, run `mise run bootstrap` once to refresh the filter after pulling a change to it.

### Claude Code

`home/.claude/settings.json` and `home/.claude/CLAUDE.md` are the only tracked Claude files. The settings configure the status line, SessionEnd cleanup, permissions, plugin marketplaces, and enabled plugins. Sessions, caches, downloaded plugins, and credentials remain untracked.

Three small scripts connect the agent tools to the terminal environment:

- `claude-statusline` renders the Claude status and caches usage for `omniwm-agents`
- `claude-tmux-cleanup` resets pane state when a Claude session ends
- `claude-notify` sends attention notifications through tmux

MCP servers are user-scoped in `~/.claude.json` and are not part of bootstrap. `bin/setup-mcp-servers` is a one-shot mutating script for the GPT-5, Playwright, and Context7 servers. It requires `OPENAI_API_KEY` and `CONTEXT7_API_KEY`, and it runs immediately when invoked.

### Fleet

[Fleet](https://github.com/nicknisi/fleet) is installed by Mise and lives in its own repository. tmux uses it for agent status, the next-waiting-agent jump, the popup, the sidebar, and window titles.

## Commands in `bin/`

`bin/` is on `PATH`. The table calls out the larger standalone commands; many of the remaining files support tmux, Git aliases, or agent status.

| Command | What it does |
| --- | --- |
| `battery` | Print the current macOS battery percentage |
| `brew-why` | Show installed Homebrew formulae and their installed dependents |
| `digest` | Build a bounded text digest of a Git repository for model input |
| `npm-trust-setup` | Bootstrap npm packages and GitHub Actions trusted publishing |
| `wifi-password` | Read a Wi-Fi password from the macOS keychain |
| `thisisfine` | Print the "This is fine" scene in terminal color |

Read a script before running it. Some are one-off commands and do not implement `--help` or a dry run.

## Updating

Run every update in sequence with:

```bash
mise run update:all
```

Run one area with `mise run update:system`, `mise run update:tools`, `mise run update:plugins`, or `mise run update:dotfiles`. `bin/update-all` continues after a failed task, reports the failures and log paths, then exits nonzero if any task failed.

## Linux devcontainer

The devcontainer is a disposable Ubuntu 24.04 environment. With `MISE_ENV=devcontainer`, the installer sets `MISE_CONFIG_DIR` so Mise loads both the machine config and the container override before linking. Docker bind-mounts this checkout at `/home/vscode/Developer/dotfiles`, so source edits persist on the Mac. Installed tools, cloned companion repositories, and editor plugins live in the container and disappear when it is replaced.

### What the files do

| File or service | Purpose |
| --- | --- |
| `.devcontainer/devcontainer.json` | Tells a Dev Container launcher which image, mount, environment, and lifecycle commands to use |
| `mcr.microsoft.com/devcontainers/base:ubuntu24.04` | Supplies the Ubuntu image, Git, zsh, and the non-root `vscode` user |
| `config/mise/config.devcontainer.toml` | Overrides `/bin/zsh` with `/usr/bin/zsh` |
| `.devcontainer/github_known_hosts` | Pins GitHub's published SSH host key |
| `.devcontainer/smoke-test.sh` | Runs the doctor and checks Mise status, SSH, zsh, Git, Neovim and tmux |

There is no custom Dockerfile. The official base image already has the prerequisites that `install.sh` needs, and Mise owns the rest.

### Start and enter it

Install the reference CLI once and start OrbStack or Docker Desktop:

```bash
brew install devcontainer
devcontainer up --workspace-folder .
```

The first `up` creates the container, forwards the macOS SSH agent without copying key files, runs `install.sh`, and runs the smoke test. Unlock 1Password if it asks to approve an SSH operation. Enter the resulting zsh login shell with:

```bash
devcontainer exec --workspace-folder . zsh -l
```

Inside that shell, use `nvim`, `tmux`, Git, and the other installed tools normally. Changes under `~/Developer/dotfiles` are changes to the host checkout.

### Check, rerun, and rebuild

Run the smoke test again:

```bash
devcontainer exec --workspace-folder . .devcontainer/smoke-test.sh
```

Rerun bootstrap after changing the Mise manifest or installer:

```bash
devcontainer exec --workspace-folder . zsh -lc 'NO_COLOR=1 bash install.sh'
```

Replace the container and prove setup works from an empty home directory:

```bash
devcontainer up --workspace-folder . --remove-existing-container
```

Docker is the verified container engine. OrbStack and Docker Desktop both expose the SSH agent at the mounted `/run/host-services/ssh-auth.sock` path. DevPod can read the same `devcontainer.json` with its Docker provider, but adds no value for this local workflow. Podman is not verified because it does not provide this Docker-specific SSH bridge.

## Local changes and forks

Machine-only shell changes belong in one of these ignored files:

- `~/.zshenv.local`
- `~/.localrc`
- `~/.zshrc.local`

Before using this repository as your own, search for `nicknisi`, `/Users/nicknisi`, and `~/Developer`. The Mise manifest, Claude marketplaces, agent package paths, Git aliases, and application rules all contain personal assumptions.

For hardware and software that do not belong in dotfiles, see [nicknisi.com/uses](https://nicknisi.com/uses).

## License and questions

The repository is MIT licensed. For questions, use [GitHub Discussions](https://github.com/nicknisi/dotfiles/discussions/new).
