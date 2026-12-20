-- hyprland.lua: day-one Hyprland config for the fresh install. A terminal, a
-- browser, workspaces, and the laptop keys, so the real config can be written
-- on the machine itself. Copy this directory to ~/.config/hypr, or point
-- dotfiles' config/hypr at your own version. Nothing here is meant to last.
--
-- Start from the TTY:   uwsm start hyprland.desktop
-- At boot, tty1 autologin and config/zsh/.zprofile run that for you.
-- uwsm runs Hyprland as a user unit and activates graphical-session.target once
-- `uwsm finalize` runs (below), which starts every enabled unit wanted by it:
--   systemctl --user enable hyprpolkitagent hypridle hyprsunset batsignal
-- quickshell ships no unit of its own; ~/.config/systemd/user/quickshell.service
-- is machine-local, since mise's [dotfiles] would symlink a tracked config/systemd
-- and systemctl would then write its .wants links back into the repo.
-- Exit with SUPER+SHIFT+Escape (`uwsm stop`), not by killing Hyprland.
--
-- The hl.* API here (hl.config / hl.bind / hl.dsp.*) is Hyprland 0.56's Lua
-- config. Two things worth knowing:
--   * `hyprctl dispatch` takes Lua too:  hyprctl dispatch 'hl.dsp.dpms({ action = "off" })'
--     The old `hyprctl dispatch dpms off` form is a parse error on 0.56.
--   * Launch apps through `uwsm-app -- <cmd>` so they get their own scope and
--     outlive a compositor restart cleanly.

-- Files next to this one (media-keys.lua) load relative to it, so the config
-- can be verified from a checkout: Hyprland --verify-config -c path/to/hyprland.lua
local hypr = (debug and debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$")) or (os.getenv("HOME") .. "/.config/hypr")
local launcher_bindings = dofile(hypr .. "/launcher-bindings.lua")
launcher_bindings.begin_registration()

-- 2880x1800 OLED at 1.6 = 1800x1125 logical, GDK_SCALE 2.
hl.env("GDK_SCALE", "2")
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1.25 })
local display_state = os.getenv("HOME") .. "/.local/state/display-mode"
local display_files = io.popen("ls " .. display_state .. "/*.lua 2>/dev/null")
if display_files then
  for file in display_files:lines() do
    pcall(dofile, file)
  end
  display_files:close()
end

-- dotfiles/bin (theme and friends) is added to PATH by .zshrc, which only
-- runs for interactive shells. Hyprland is started from a TTY by uwsm and never
-- sources it, so exec_cmd runs with the bare login PATH and cannot find any of
-- them -- silently, since a failed exec reports nothing.
-- Guarded because hyprctl reload re-runs this file and os.getenv("PATH") already
-- reflects the previous hl.env, so an unconditional append grows the variable by
-- one copy per reload.
local dotfiles_bin = os.getenv("HOME") .. "/Developer/dotfiles/bin"
local current_path = os.getenv("PATH") or ""
if not current_path:find(dotfiles_bin, 1, true) then
  hl.env("PATH", current_path .. ":" .. dotfiles_bin)
end

hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
-- qt6-base already ships this plugin: Qt Widgets inherit our GTK palette,
-- fonts, icons and dialogs without qt6ct/Kvantum or a widget-style override.
-- Apps read the generated GTK CSS at startup; restart them after a theme switch.
hl.env("QT_QPA_PLATFORMTHEME", "gtk3")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "wayland")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- Cursor theme. bin/theme writes the pack's cursor.theme (or the mode's
-- default) into the state dir. Hyprland and GTK follow gsettings live
-- (cursor.sync_gsettings_theme), so this env only serves the apps that read
-- XCURSOR_THEME once at startup: Qt, Electron, Chromium. Set only when the set
-- is installed; naming a missing theme leaves Qt with no cursor at all.
local function cursor_theme()
  local home = os.getenv("HOME")
  local f = io.open(home .. "/.local/state/theme/current/theme/cursor.theme")
  if not f then
    return nil
  end
  local name = f:read("*l")
  f:close()
  if not name or name == "" then
    return nil
  end
  for _, dir in ipairs({ "/usr/share/icons/", home .. "/.local/share/icons/", home .. "/.icons/" }) do
    local index = io.open(dir .. name .. "/index.theme")
    if index then
      index:close()
      return name
    end
  end
  return nil
end
local cursor = cursor_theme()
if cursor then
  hl.env("XCURSOR_THEME", cursor)
  hl.env("HYPRCURSOR_THEME", cursor)
end

hl.config({
  input = {
    kb_layout = "us",
    kb_options = "ctrl:nocaps",
    repeat_rate = 40,
    repeat_delay = 250,
    numlock_by_default = true,
    sensitivity = 0.65,
    accel_profile = "adaptive",
    touchpad = {
      natural_scroll = true,
      clickfinger_behavior = true,
      scroll_factor = 0.4,
      disable_while_typing = true,
      drag_3fg = 1,
    },
  },
  -- resize_on_border lets a border or gap be dragged directly to resize, with no
  -- modifier, which is what most people mean by resizing "like a normal window".
  general = {
    gaps_in = 4,
    gaps_out = 8,
    border_size = 2,
    layout = "dwindle",
    resize_on_border = true,
  },

  -- preserve_split is what makes a split direction stick once set. Without it
  -- dwindle recomputes the direction from the container's aspect ratio on every
  -- layout pass, silently undoing togglesplit: SUPER+SLASH appeared to do
  -- nothing, and moving a stacked window sideways with SUPER+SHIFT+L could not
  -- work either because there was never a stack to begin with.
  --
  -- force_split stays at its default 0: a new window splits on whichever half of
  -- the focused window the cursor is over. Set 1 for always left/above, 2 for
  -- always right/below if that is too fiddly.
  dwindle = {
    preserve_split = true,
  },
  -- Per-display single-window gaps below set both dimensions, not just width.
  layout = { single_window_aspect_ratio = { 0, 0 } },
  -- A light dim on unfocused windows; the border already says which one has
  -- focus, this makes it readable at a glance. Set dim_inactive = false to drop it.
  decoration = { blur = { enabled = true }, dim_inactive = true, dim_strength = 0.1 },
  misc = {
    disable_hyprland_logo = true,
    disable_splash_rendering = true,
    -- A GUI app started from a terminal takes the terminal's tile until it
    -- closes, instead of splitting it. Every ghostty, the scratchpad included.
    -- wev is the classic exception: a debug window that belongs beside the
    -- shell it was typed into.
    enable_swallow = true,
    swallow_regex = "^com\\.mitchellh\\.ghostty(\\..*)?$",
    swallow_exception_regex = "^(wev)$",
    -- An app that asks for focus gets it, workspace switch included: Slack
    -- after its tray icon or a notification is clicked, the browser when a
    -- link is opened from elsewhere. Off, Hyprland only marks the window
    -- urgent (the yellow chip) and leaves you where you were.
    focus_on_activate = true,
    -- A lock screen that crashes can be relaunched: bin/shell-lock's watcher
    -- starts a new one, which takes the dead lock over, instead of leaving
    -- the "lockscreen crashed" screen until a TTY login (PLAN DECISION 4).
    -- The cost: any process running as you can also take over a lock, a
    -- live one too (Hyprland admits any new lock while this is on); it can
    -- already end a dead one with hl.clear_crashed_lockscreen().
    allow_session_lock_restore = true,
  },
})

dofile(hypr .. "/single-window.lua")

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace", scale = 0.5 })
hl.gesture({ fingers = 4, direction = "horizontal", action = "scroll_move" })

-- The shell's spatial spring (PLAN M9, main-tokens 1.10): the island's own
-- morph curve, mass 1, stiffness 600, damping 49 (critically damped at
-- 2 * sqrt(600) = 49). Defined, not yet used: how `speed` scales a spring is
-- unsettled, so windows stay on the beziers below until it is tried on the
-- live session (SWITCHOVER.md, "M9": swap bezier = "default" on the global
-- leaf for spring = "shellSpatial").
hl.curve("shellSpatial", { type = "spring", mass = 1, stiffness = 600, damping = 49 })

-- The 8ds default takes 800ms. Keep the motion, but get it out of the way.
hl.animation({ leaf = "global", enabled = true, speed = 2.5, bezier = "default" })
hl.curve("workspaceSettle", { type = "bezier", points = { { 0.5, 0.5 }, { 0.75, 1 } } })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3, bezier = "workspaceSettle" })

hl.device({
  name = "protoarc-xk01-tp-mouse",
  natural_scroll = true,
})

hl.on("hyprland.start", function()
  -- Hand WAYLAND_DISPLAY & co. to the user manager and D-Bus; uwsm then
  -- activates graphical-session.target. Hyprland does not do this by itself.
  hl.exec_cmd("uwsm finalize QT_QPA_PLATFORMTHEME")
  hl.exec_cmd("uwsm-app -- awww-daemon --quiet")
  hl.exec_cmd("uwsm-app -- udiskie --automount --no-notify --no-tray")
end)

local function app(command)
  return hl.dsp.exec_cmd("uwsm-app -- " .. command)
end

-- The launcher already lives inside Quickshell, so this only sends its toggle
-- message. It gives each chosen app its own uwsm scope before disappearing.
--
-- The shell's own keys are global shortcuts: the compositor hands the press to
-- Quickshell's GlobalShortcut (appid "quickshell") over the
-- hyprland-global-shortcuts protocol, in order, with no process started. An
-- exec of `qs ipc call ...` started a qs client per press (a round trip of
-- 64 ms median on milhouse); in the sandbox, key to open fell from 168 to 99 ms
-- median for Super+Space and from 154 to 76 ms for Super+V
-- (.shell-rebuild/specs/shots/keys/keys.sh). The IPC targets stay for
-- scripts. A non-release bind delivers both the press and the release; the
-- shell acts on the press.
--
-- A global bind does nothing until a running shell registers its name, and a
-- shell from before these binds registers none of the launcher, voice,
-- clipboard, control center or calendar ones. When switching over, move the
-- running shell to the commit with these binds first, then this file
-- (Hyprland reloads it on save).
hl.bind("SUPER + SPACE", hl.dsp.global("quickshell:launcher-toggle"))
pcall(dofile, hypr .. "/launcher-voice.lua")
-- Hotkeys set from the launcher (Ctrl+B on a result) live in their own file,
-- written by Quickshell. Sourced inside the registration window so the
-- launcher's Hotkeys screen can run them like any other bind.
pcall(dofile, hypr .. "/launcher-hotkeys.lua")
-- While the launcher records a chord it switches to this empty submap, so the
-- keys reach the palette instead of firing whatever they are bound to. Escape
-- leaves it even if the palette is gone; non_consuming lets the palette see
-- that Escape as well.
hl.define_submap("keystroke-capture", function()
  hl.bind("ESCAPE", hl.dsp.submap("reset"), { non_consuming = true })
end)
-- Global clipboard history. Ctrl+Shift+V remains direct terminal paste. The
-- shell opens it on the focused monitor (Hyprland.focusedMonitor), which the
-- old bind looked up with hyprctl and jq on every press.
hl.bind("SUPER + V", hl.dsp.global("quickshell:clipboard-toggle"))
-- The island's control center and calendar (in the pill, full and rail modes,
-- the panels the bar's status module and clock open).
hl.bind("SUPER + ALT + C", hl.dsp.global("quickshell:control-center-toggle"))
hl.bind("SUPER + ALT + D", hl.dsp.global("quickshell:calendar-toggle"))

-- Capture. The launcher exposes every target; these are the fast paths.
hl.bind("PRINT", hl.dsp.exec_cmd("capture shot region"))
hl.bind("SHIFT + PRINT", hl.dsp.exec_cmd("capture shot screen"))
hl.bind("ALT + PRINT", hl.dsp.exec_cmd("capture annotate region"))
hl.bind("SUPER + PRINT", hl.dsp.exec_cmd("capture record region"))
hl.bind("SUPER + SHIFT + PRINT", hl.dsp.exec_cmd("capture record stop"))

hl.bind("SUPER + RETURN", app("ghostty"))

-- Scratchpad terminal. SUPER+GRAVE drops a ghostty down from under the bar,
-- Guake style, and pulls it back up; it lives on the special workspace "term"
-- and keeps its shell between visits. It runs under its own app id so the rule can tell it
-- from the everyday terminals, which workspaces.lua routes to D (ghostty's
-- class must be a dotted GTK application id, or it is silently ignored). The first
-- press launches it: Hyprland shows a special workspace when a rule sends a
-- new window there, so toggling on top of the launch would hide it again.
local SCRATCHPAD = "com.mitchellh.ghostty.scratchpad"
hl.window_rule({
  name = "scratchpad",
  match = { class = "^com\\.mitchellh\\.ghostty\\.scratchpad$" },
  workspace = "special:term",
  float = true,
})
-- Geometry is set as the window opens rather than by the rule: 0.56's Lua
-- rules take size and move as plain pixels only ("70% 50%" is dropped and
-- ghostty keeps its 100x30 cells), and the pixels depend on the monitor it
-- opens on. 70% wide, half the height, flush under the bar's reserved strip.
-- Both dispatchers take a window selector, so this never touches another
-- window even if focus has not settled on the scratchpad yet.
local function drop_scratchpad(win)
  local m = win.monitor or hl.get_active_monitor()
  if not m then
    return
  end
  local target = "address:" .. win.address
  local mw, mh = m.width / m.scale, m.height / m.scale
  local top = type(m.reserved) == "table" and m.reserved.top or 0
  local w, h = math.floor(mw * 0.7), math.floor((mh - top) * 0.5)
  hl.dispatch(hl.dsp.window.resize({ x = w, y = h, window = target }))
  hl.dispatch(hl.dsp.window.move({ x = m.x + math.floor((mw - w) / 2), y = m.y + top, window = target }))
end
hl.on("window.open", function(win)
  if win and win.class == SCRATCHPAD then
    drop_scratchpad(win)
  end
end)
-- The special workspace slides in from the top edge rather than fading, which
-- is what sells the dropdown. dim_special (default 0.2) shades the rest.
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 4, bezier = "workspaceSettle", style = "slidevert" })
hl.bind("SUPER + GRAVE", function()
  for _, w in ipairs(hl.get_windows()) do
    if w.class == SCRATCHPAD then
      hl.dispatch(hl.dsp.workspace.toggle_special("term"))
      return
    end
  end
  hl.exec_cmd("uwsm-app -- ghostty --class=" .. SCRATCHPAD)
end)

-- Helpers float, centred, instead of taking a tile. Dialogs that declare a
-- parent (GTK and Chromium file dialogs) float on their own; these do not.
hl.window_rule({
  name = "float-helpers",
  match = { class = "^(xdg-desktop-portal-gtk|xdg-desktop-portal-hyprland|hyprpolkitagent|org\\.gnome\\.Seahorse|nm-connection-editor|pavucontrol|blueman-manager)$" },
  float = true,
  center = true,
})
hl.window_rule({
  name = "float-visor-settings",
  match = { class = "^org\\.quickshell$", title = "^System Settings$" },
  float = true,
  center = true,
})
hl.window_rule({
  name = "float-1password-quick-access",
  match = { class = "^1Password$", title = "^Quick Access" },
  float = true,
  center = true,
})
-- Browser picture-in-picture: a plain toplevel to Hyprland, so it would tile.
-- Pinned, it rides along to every workspace, bottom right.
-- Zoom. Everything it opens is a plain toplevel to Hyprland, so meeting
-- controls, the screen-share toolbar, the floating self-view and every
-- settings popup would take a tile. Float the lot, then put the real windows
-- back in the layout; a later matching rule wins.
hl.window_rule({ name = "zoom-float", match = { class = "^zoom$" }, float = true })
hl.window_rule({
  name = "zoom-main",
  match = { class = "^zoom$", title = "^(Zoom Workplace|Zoom Meeting|Zoom Webinar)$" },
  tile = true,
})
hl.window_rule({ name = "zoom-share-toolbar", match = { class = "^zoom$", title = "^as_toolbar$" }, float = true, pin = true })
hl.window_rule({
  name = "pip",
  match = { title = "^Picture-in-Picture$" },
  float = true,
  pin = true,
  move = "monitor_w-w-24 monitor_h-h-24",
})
hl.bind("SUPER + SHIFT + RETURN", hl.dsp.exec_cmd("sh -c 'uwsm-app -- \"$(xdg-settings get default-web-browser)\"'"))
hl.bind("SUPER + Q", hl.dsp.window.close())
hl.bind("SUPER + ESCAPE", hl.dsp.exec_cmd("loginctl lock-session")) -- hypridle runs shell-lock (hyprlock as fallback)
hl.bind("SUPER + SHIFT + ESCAPE", hl.dsp.exec_cmd("uwsm stop"))

-- Native compositor cursor zoom (SUPER+=/- and SUPER+SHIFT+0).
dofile(hypr .. "/zoom.lua")

-- Focus, move and resize. The move and resize halves both need more than a
-- bare dispatcher, so they live in their own file.
dofile(hypr .. "/windows.lua")

-- Window management, from aerospace's [mode.main.binding].
--
-- mode is "fullscreen" or "maximized" ("maximize" is rejected). maximized fills
-- the workspace but keeps gaps and the bar; fullscreen covers everything.
hl.bind("SUPER + SHIFT + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
-- Not SUPER+SHIFT+M: that is "move to workspace M" in workspaces.lua.
hl.bind("SUPER + F", hl.dsp.window.fullscreen({ mode = "maximized" }))

-- aerospace put float toggling behind service mode (alt-shift-semicolon then f).
-- A direct bind is less ceremony for the one service-mode command that has a
-- real dwindle equivalent.
hl.bind("SUPER + SHIFT + SPACE", hl.dsp.window.float({ action = "toggle" }))

-- alt-slash flipped tiles between horizontal and vertical; togglesplit is the
-- dwindle equivalent. alt-comma was `layout accordion`, which dwindle has no
-- form of: a tabbed group is the nearest thing, one window visible at a time.
hl.bind("SUPER + SLASH", hl.dsp.layout("togglesplit"))
hl.bind("SUPER + COMMA", hl.dsp.group.toggle())
-- Explicit tab cycling also works in scrolling; dwindle uses SUPER+J/K too.
hl.bind("SUPER + BRACKETLEFT", hl.dsp.group.prev())
hl.bind("SUPER + BRACKETRIGHT", hl.dsp.group.next())

local function workspace_selector(ws)
  if ws.name and ws.name ~= "" and ws.name ~= tostring(ws.id) then
    if ws.name:match("^name:") or ws.name:match("^special:") then
      return ws.name
    end
    return "name:" .. ws.name
  end
  return tostring(ws.id)
end

local function toggle_workspace_layout()
  local ws = hl.get_active_special_workspace() or hl.get_active_workspace()
  if not ws then
    return
  end

  hl.workspace_rule({
    workspace = workspace_selector(ws),
    layout = ws.tiled_layout == "scrolling" and "dwindle" or "scrolling",
  })
end

hl.bind("SUPER + ALT + L", toggle_workspace_layout)

-- Floating windows. Nothing above moves one: SUPER+SHIFT+hjkl is a tiling
-- operation, and a floating window has no place in the tree to be moved to.
--
-- window.move with x and y is ABSOLUTE positioning, not a nudge. Passing
-- { x = 120, y = 60 } warps the window to that pixel, and a negative value is
-- dropped as an invalid coordinate rather than moving it left. `relative = true`
-- is what turns it into a delta. `exact = false` looks like the right spelling
-- and does nothing.
for key, d in pairs({ H = { -60, 0 }, J = { 0, 60 }, K = { 0, -60 }, L = { 60, 0 } }) do
  hl.bind("SUPER + CTRL + " .. key, hl.dsp.window.move({ x = d[1], y = d[2], relative = true }))
end

hl.bind("SUPER + CTRL + SPACE", hl.dsp.window.center())

-- Drag to move, right-drag to resize. { mouse = true } is what makes these a
-- held drag rather than a one-shot press, and it is required: this is exactly
-- the form the shipped default at /usr/share/hypr/hyprland.lua uses. Note that
-- `hyprctl binds` reports these with "mouse": false either way, so that output
-- is not a way to check whether the option took.
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Theme. bin/theme is on PATH through dotfiles (see the PATH note above).
-- code:19 is the 0 key: alt-0 cycled desktop themes in the aerospace days.
hl.bind("SUPER + code:19", hl.dsp.exec_cmd("theme next"))
hl.bind("SUPER + CTRL + code:19", hl.dsp.exec_cmd("theme bg next"))

-- Border colours come from the active theme: bin/theme renders
-- themes/templates/hyprland.lua.tpl (or the pack's own hyprland.lua) into the
-- state dir and runs `hyprctl reload`. pcall so a machine where theme has never
-- run still gets a working config, with Hyprland's default borders.
pcall(dofile, os.getenv("HOME") .. "/.local/state/theme/current/theme/hyprland.lua")

-- Packs own border colours. Keep shape and depth consistent even when a pack
-- supplies its own decoration settings, including on a full config reload.
hl.config({
  group = { groupbar = { disable_when_only = true, render_titles = false, gradients = false } },
  decoration = {
    rounding = 6,
    rounding_power = 2.0,
    shadow = {
      enabled = true,
      range = 16,
      render_power = 3,
      color = "rgba(00000030)",
      color_inactive = "rgba(00000030)",
    },
  },
})

-- Blur behind the shell. decoration.blur only blurs surfaces that ask for
-- it, and a layer surface asks through a rule. The capsule's window spans the
-- whole edge with the pill drawn in the middle, so ignore_alpha keeps the
-- fully transparent rest of it (and the shadow's faint edge) from smearing
-- the desktop; blur_popups covers the volume feedback, a popup of that
-- layer. Opaque surfaces are unaffected: this only shows once the capsule's
-- translucent mode is on (double-click the pill, or "Toggle Bar Transparency").
-- The island's surfaces (the island, the launcher, the theme picker, the
-- classic modes' notification banners) are opaque with one shadow and no blur
-- (Tokens board), so their namespaces stay out of this rule: a shadow pixel
-- above ignore_alpha would blur (M10).
hl.layer_rule({
  name = "shell-blur",
  match = { namespace = "^(quickshell-capsule|quickshell-dictation-osd)$" },
  blur = true,
  blur_popups = true,
  ignore_alpha = 0.3,
})

-- The sleep fade (quickshell SleepNights.qml): its black layer fades itself
-- over 400 ms before sleep and back up on wake. A layer animation on map
-- would grow or fade a second copy of it over the first frames.
hl.layer_rule({
  name = "shell-sleep",
  match = { namespace = "^quickshell-sleep$" },
  no_anim = true,
})

-- Workspaces: 1-9, the lettered set, and the tab bindings.
dofile(hypr .. "/workspaces.lua")

-- Fn row: brightness, keyboard backlight, volume, mic mute + LED, media keys.
dofile(hypr .. "/media-keys.lua")
launcher_bindings.end_registration()
