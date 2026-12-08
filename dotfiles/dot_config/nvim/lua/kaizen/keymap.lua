-- Keymap helpers.

local M = {}

--- Add the Russian-layout twin of every key that has one (see kaizen/langmap.lua).
local function with_cyrillic_twins(keys)
  local result = {}
  local seen = {}

  local function add(key)
    if not seen[key] then
      seen[key] = true
      result[#result + 1] = key
    end
  end

  for _, key in ipairs(type(keys) == "table" and keys or { keys }) do
    add(key)
    local twin = require("kaizen.langmap").to_cyrillic(key)
    if twin then
      add(twin)
    end
  end

  return result
end

--- vim.keymap.set for one key or a list of keys.
--- `<leader>` and `<D-x>` keys also get their Russian-layout twin automatically,
--- so write them in Latin only.
function M.map(mode, keys, action, opts)
  for _, key in ipairs(with_cyrillic_twins(keys)) do
    vim.keymap.set(mode, key, action, opts)
  end
end

return M
