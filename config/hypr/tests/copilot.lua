-- lua config/hypr/tests/copilot.lua
-- Hex dictation: hold, Space-to-latch, and finishing through the custom UI.
local binds, ran, submap, recording = {}, {}, "reset", false
hl = {
  bind = function(key, fn, opts)
    local o = opts or {}
    local k = key .. (o.release and " (release)" or "")
    binds[k] = { fn = fn, opts = o }
  end,
  define_submap = function(name, fn) fn() end,
  dispatch = function(d)
    if d.cmd then
      ran[#ran + 1] = d.cmd
      if d.cmd == "qs ipc call launcher dictationToggle" then recording = not recording
      elseif d.cmd == "qs ipc call launcher dictationStop" then recording = false
      else error("unexpected dictation command: " .. d.cmd) end
    end
    if d.submap then submap = d.submap end
  end,
  dsp = {
    exec_cmd = function(s) return { cmd = s } end,
    submap = function(name) return { submap = name } end,
  },
}
io.open = function() return nil end -- no /sys reads
dofile("config/hypr/media-keys.lua")

local function press(key)
  ran = {}
  binds[key].fn()
  return ran[#ran]
end

for _, keys in ipairs({
  { "SUPER + SHIFT + code:201", "code:201 (release)" },
  { "Control_R", "Control_R (release)" },
}) do
  local down, up = keys[1], keys[2]
  assert(binds[up].opts.ignore_mods, "release survives modifiers coming up first")
  assert(binds[up].opts.submap_universal, "release works inside the dictation submap")

  assert(press(down) == "qs ipc call launcher dictationToggle")
  assert(recording and submap == "hex_copilot", "hold starts Hex")
  assert(press(up) == "qs ipc call launcher dictationStop")
  assert(not recording and submap == "reset", "release finishes and leaves the submap")

  press(down)
  press("SPACE")
  assert(submap == "reset", "latching releases normal keyboard input")
  assert(press(up) == nil and recording, "a latched session survives release")
  press(down)
  assert(not recording, "the next press finishes a latched recording")
  press(up)
  assert(not recording and submap == "reset", "release after finishing stays idle")

  press(down)
  press("ESCAPE")
  assert(not recording and submap == "reset", "Escape still finishes dictation")
  press(up)

  press(down)
  press("SPACE")
  press(up)
  recording = false -- the custom UI finishes or cancels the latched session.
  press(down)
  assert(recording and submap == "hex_copilot", "the next press starts without a stale latch")
  press(up)
  assert(not recording and submap == "reset")
end
print("COPILOT_PASS")
