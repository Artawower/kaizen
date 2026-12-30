local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.runtimepath:prepend(root .. "/dotfiles/dot_config/nvim")
vim.g.mapleader = " "
vim.pack.add = function() end
package.loaded["lz.n"] = { load = function() end, trigger_load = function() end }
local options, copied, hovered
package.loaded["tiny-inline-diagnostic"] = { setup = function(opts) options = opts end }
package.loaded["ts-error-translator"] = { setup = function() end }
package.loaded.snacks = {}
package.loaded.vimoi = { setup = function() end }
vim.lsp.buf.hover = function() hovered = vim.fn.mode() end
vim.fn.setreg = function(register, value)
  assert(register == "+")
  copied = value
end
dofile(root .. "/dotfiles/dot_config/nvim/plugin/40_lsp.lua")
dofile(root .. "/dotfiles/dot_config/nvim/plugin/41_diagnostics.lua")
local config = vim.diagnostic.config()
assert(options.preset == "modern" and not config.virtual_text and not config.virtual_lines)
assert(config.underline and config.severity_sort)
vim.api.nvim_buf_set_lines(0, 0, -1, false, { "line one", "line two" })
vim.diagnostic.set(vim.api.nvim_create_namespace("DiagnosticsTest"), 0, {
  { lnum = 1, col = 0, message = "Second", severity = vim.diagnostic.severity.WARN },
  { lnum = 0, col = 2, message = "First", severity = vim.diagnostic.severity.ERROR },
})
vim.api.nvim_exec_autocmds("CursorHold", { buffer = 0 })
assert(not vim.b.lsp_floating_preview)
local function feed(keys)
  vim.api.nvim_feedkeys(vim.keycode("<Esc>" .. keys .. "<Esc>"), "xt", false)
end
for _, key in ipairs({ "K", " lh", " гр", "v lh", "v гр" }) do
  hovered = nil
  feed(key)
  assert(hovered == "n", key)
end
for _, key in ipairs({ " ec", " лс" }) do
  copied = nil
  feed("gg0" .. key)
  assert(copied == "First")
end
for _, key in ipairs({ " eC", " лС" }) do
  copied = nil
  feed(key)
  assert(copied == "1:3 [ERROR] First\n2:1 [WARN] Second")
end
print("PASS: inline diagnostics, native hover and bilingual copy actions")
