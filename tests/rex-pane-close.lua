local actions, bindings, queued = {}, {}, {}
local view, view_error

rex = {
  action = function(action) actions[action.name] = action.run end,
  bind = function(key, action) bindings[key] = action end,
  unbind = function() end,
  session = { view = function() return view, view_error end },
  client = { queue = function(action) queued[#queued + 1] = action end },
}

local render = assert(io.popen("chezmoi execute-template -f dotfiles/dot_config/rex/init.lua.tmpl"))
local config = render:read("*a")
assert(render:close())
assert(load(config))()

local shortcuts = {
  "cmd+alt+shift+d", "cmd+alt+shift+[KeyG]",
  "ctrl+b>x", "ctrl+[KeyB]>[KeyX]",
  "ctrl+b>t>x", "ctrl+[KeyB]>[KeyF]>[KeyX]",
}

local function check(layers, expected, zoomed)
  view = {
    active_window_id = "active",
    windows = {
      { window_id = "other", layers = { { blocks = { {}, {} } } } },
      { window_id = "active", layers = layers, zoomed_block_id = zoomed },
    },
  }
  for _, key in ipairs(shortcuts) do
    queued = {}
    local action = assert(actions[bindings[key]], "shortcut must use the custom close action: " .. key)
    action({}, {})
    assert(#queued == 1 and queued[1] == expected, key .. " should dispatch " .. expected)
  end
end

check({ { kind = "tiled", blocks = { {} } } }, "client.tab.close")
check({ { kind = "tiled", blocks = { {}, {} } } }, "pane.close")
check({ { kind = "tiled", blocks = { {}, {} } } }, "pane.close", "zoomed")
check({
  { kind = "tiled", blocks = { {} } },
  { kind = "floating", blocks = { {} } },
}, "pane.close")
check({
  { kind = "tiled", blocks = { {} } },
  { kind = "floating", state = "minimized", blocks = { {} } },
}, "pane.close")
check({ { kind = "tiled", blocks = {} }, { kind = "floating", blocks = { {} } } }, "client.tab.close")

queued = {}
view = { windows = {} }
actions[bindings[shortcuts[1]]]({}, {})
assert(#queued == 0, "no active tab should not close anything")

view, view_error = nil, "view unavailable"
local ok, err = pcall(actions[bindings[shortcuts[1]]], {}, {})
assert(not ok and tostring(err):find(view_error, 1, true), "view errors must be propagated")
assert(#queued == 0, "a failed view should not close anything")

print("Rex pane-close shortcuts: last pane, splits, zoom, floating panes, hidden panes and errors passed")
