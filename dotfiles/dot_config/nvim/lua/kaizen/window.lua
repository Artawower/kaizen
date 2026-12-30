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

--- Pick a window with labels (nvim-window-picker) and focus it.
function M.pick()
  local win = require("window-picker").pick_window()

  if win then
    vim.api.nvim_set_current_win(win)
  end
end

return M
