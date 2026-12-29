local command_shell = vim.fn.exepath("dash")
if command_shell == "" then
  command_shell = vim.fn.exepath("sh")
end
vim.opt.shell = command_shell

vim.opt.clipboard = "unnamedplus"

vim.opt.ignorecase = true
vim.opt.smartcase = false

vim.opt.virtualedit = "onemore"
vim.opt.tabstop = 2
vim.opt.shiftwidth = 2
vim.opt.softtabstop = 2
vim.opt.expandtab = true
vim.opt.smartindent = true

vim.opt.signcolumn = "yes"
vim.opt.updatetime = 300

vim.opt.undofile = true
vim.opt.autoread = true

vim.opt.foldmethod = "expr"
vim.opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.opt.foldtext = ""
vim.opt.foldcolumn = "0"
vim.opt.foldlevel = 99
vim.opt.foldlevelstart = 99
vim.opt.fillchars = { fold = " ", foldopen = "", foldclose = "", foldsep = " ", eob = " " }
vim.o.winborder = "rounded"
