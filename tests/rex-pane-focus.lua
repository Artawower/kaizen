local actions, bindings, calls = {}, {}, {}
local zoomed = false

rex = {
  action = function(action) actions[action.name] = action.run end,
  bind = function(key, action, args)
    assert(not bindings[key], "duplicate binding: " .. key)
    bindings[key] = { action = action, args = args }
  end,
  unbind = function() end,
  session = {
    view = function()
      return {
        active_window_id = "active",
        windows = { { window_id = "active", focused_block_id = "current", zoomed_block_id = zoomed or nil } },
      }
    end,
    focus_next_pane = function(args) calls.next = args end,
    zoom_block = function(args) calls.zoom = args end,
  },
}

local render = assert(io.popen("chezmoi execute-template -f dotfiles/dot_config/rex/init.lua.tmpl"))
local config = render:read("*a")
assert(render:close())
assert(load(config))()

for _, key in ipairs({ "cmd+alt+shift+.", "cmd+alt+shift+[Period]" }) do
  local binding = assert(bindings[key], "missing shortcut: " .. key)
  assert(binding.action == "focus_keep_zoom")
  assert(binding.args.direction == "next" and binding.args.wrap == true)
  for _, zoom in ipairs({ false, "current" }) do
    zoomed, calls = zoom, {}
    actions[binding.action]({ block_id = "current" }, binding.args)
    assert(calls.next and calls.next.wrap == true, "pane cycling must wrap")
    assert((calls.zoom ~= nil) == (zoom ~= false), "pane cycling must preserve zoom")
  end
end

for _, key in ipairs({ "ctrl+b>h", "ctrl+[KeyB]>[KeyH]" }) do
  local binding = assert(bindings[key], "missing shortcut: " .. key)
  assert(binding.action == "pane.split" and binding.args.direction == "down")
end
assert(not bindings["ctrl+b>-"])

assert(type(bindings["cmd+."]) == "table" and type(bindings["cmd+."].action) == "function")
print("Rex pane-focus shortcuts: Latin/Russian aliases, wrapping, zoom and plain Cmd+. preserved")
