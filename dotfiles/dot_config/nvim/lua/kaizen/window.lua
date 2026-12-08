-- Window helpers.

local M = {}

--- Return the window to the right of the current one, creating it if there is none.
--- The current window stays focused.
function M.right_split()
  local current = vim.api.nvim_get_current_win()

  vim.cmd("wincmd l")

  local right = vim.api.nvim_get_current_win()

  if right == current then
    vim.cmd("rightbelow vsplit")
    right = vim.api.nvim_get_current_win()
  end

  vim.api.nvim_set_current_win(current)

  return right
end

--- Maximize the current window, or restore the previous layout when already maximized.
function M.toggle_maximize()
  if vim.t.maximize_restore then
    vim.cmd(vim.t.maximize_restore)
    vim.t.maximize_restore = nil
    return
  end

  vim.t.maximize_restore = vim.fn.winrestcmd()

  vim.cmd("wincmd _")
  vim.cmd("wincmd |")
end

--- Pick a window with labels (nvim-window-picker) and focus it.
function M.pick()
  require("lz.n").trigger_load("nvim-window-picker")
  local win = require("window-picker").pick_window()

  if win then
    vim.api.nvim_set_current_win(win)
  end
end

return M
