local langmap = require("kaizen.langmap")
local M = {}

function M.aliases(keys)
  local result = {}
  for _, key in ipairs(type(keys) == "table" and keys or { keys }) do
    for _, lhs in ipairs({ key, langmap.to_cyrillic(key) }) do
      if not vim.list_contains(result, lhs) then
        result[#result + 1] = lhs
      end
    end
  end
  return result
end

function M.map(mode, bindings, defaults)
  for _, binding in ipairs(bindings) do
    local opts = vim.tbl_extend("force", defaults or {}, { desc = binding[3] })
    for k, value in pairs(binding) do
      if type(k) == "string" then
        opts[k] = value
      end
    end
    for _, lhs in ipairs(M.aliases(binding[1])) do
      vim.keymap.set(mode, lhs, binding[2], opts)
      langmap.map_control_alias(mode, lhs, opts.buffer)
    end
  end
end

for name, mode in pairs({ n = "n", x = "x", i = "i", nx = { "n", "x" } }) do
  M[name] = function(bindings, opts)
    M.map(mode, bindings, opts)
  end
end

function M.commands(mode, commands)
  local bindings = {}
  for command, binding in pairs(commands) do
    bindings[#bindings + 1] = { binding[1], "<Cmd>" .. command .. "<CR>", binding[2] }
  end
  M.map(mode, bindings)
end

return M
