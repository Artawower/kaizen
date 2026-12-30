local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
local config = root .. "/dotfiles/dot_config/nvim"
vim.opt.runtimepath:prepend(config)
vim.opt.runtimepath:append(vim.fn.stdpath("data") .. "/site/pack/core/opt/lz.n")
vim.g.mapleader = " "
require("kaizen.langmap").setup()

local lz = require("lz.n")
local loaded, configured, calls = {}, {}, {}
vim.pack.add = function(specs, opts)
  for _, spec in ipairs(specs) do
    spec.name = spec.src:match("^https://github.com/[^/]+/(.+)$")
    if spec.name == "vimoi.nvim" then return end
    assert(spec.name and opts.load == lz.load)
    opts.load({ spec = spec })
  end
end
vim.g.lz_n = {
  load = function(name)
    assert(not loaded[name], "Loaded twice: " .. name)
    loaded[name] = true
    if name == "glance.nvim" then return vim.cmd.packadd(name) end
    local commands = {
      ["postilla.nvim"] = { "PostillaStart", "PostillaComment", "PostillaDone" },
      ["nvim-dap"] = { "DapToggleBreakpoint", "DapContinue" },
    }
    for _, cmd in ipairs(commands[name] or {}) do
      vim.api.nvim_create_user_command(cmd, function() calls[#calls + 1] = cmd end, {})
    end
  end,
}
for _, module in ipairs({ "postilla", "dap-view", "dap-go", "dap-python" }) do
  package.loaded[module] = { setup = function(opts) configured[module] = opts or true end }
end

package.loaded.snacks = {}
package.loaded.vimoi = { setup = function() end }
dofile(config .. "/plugin/40_lsp.lua")
dofile(config .. "/plugin/51_debug.lua")
dofile(config .. "/plugin/70_ai.lua")
assert(not next(loaded) and not next(configured))
local function feed(keys)
  vim.api.nvim_feedkeys(vim.keycode("<Esc>" .. keys .. "<Esc>"), "xt", false)
end
feed("v ыс")
assert(configured.postilla.context_lines == 5 and not loaded["nvim-dap"])
feed(" rs")
feed(" пи")
feed("v dc")
assert(vim.deep_equal(calls, { "PostillaComment", "PostillaStart", "DapToggleBreakpoint", "DapContinue" }))
assert(configured["dap-view"].auto_toggle and configured["dap-python"] == "debugpy-adapter" and configured["dap-go"])
assert(loaded["nvim-dap-view"] and loaded["nvim-dap-python"] and loaded["nvim-dap-go"])
assert(not loaded["minuet-ai.nvim"])
print("PASS: first lazy command in either layout, setup options and DAP adapters")

local method
vim.lsp.buf_request = function(_, request) method = request end
vim.cmd("Glance implementations")
assert(method == "textDocument/implementation")
for _, case in ipairs({
  { " sD", " вП", "definition" },
  { " sR", " вЫ", "references" },
  { " sY", " вЩ", "typeDefinition" },
  { " sM", " вЬ", "implementation" },
}) do
  for _, keys in ipairs({ case[1], case[2] }) do
    method = nil
    feed(keys)
    assert(method == "textDocument/" .. case[3], keys)
  end
end
print("PASS: first Glance command and Latin/Russian LSP previews")
