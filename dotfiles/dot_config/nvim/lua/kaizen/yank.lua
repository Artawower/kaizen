local M = {}

--- Pick an entry from the yanky history and insert it at the cursor, staying in Insert mode
--- (Emacs' consult-yank-pop). Yanky's own picker pastes like `p`, which leaves Insert mode.
function M.insert_from_history()
  local entries = require("yanky.history").all()
  local win = vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_get_current_buf()
  local cursor = vim.api.nvim_win_get_cursor(win)
  local row, col = cursor[1], cursor[2]

  vim.ui.select(entries, {
    prompt = "Ring history> ",
    format_item = function(entry)
      return (entry.regcontents:gsub("\n", "\\n"))
    end,
  }, function(entry)
    if not entry or not vim.api.nvim_buf_is_valid(buf) then
      return
    end

    vim.api.nvim_set_current_win(win)

    local lines = vim.split(entry.regcontents, "\n", { plain = true })
    vim.api.nvim_buf_set_text(buf, row - 1, col, row - 1, col, lines)

    local end_row = row - 1 + #lines - 1
    local end_col = #lines == 1 and col + #lines[1] or #lines[#lines]
    vim.api.nvim_win_set_cursor(win, { end_row + 1, end_col })

    if vim.fn.mode() ~= "i" then
      vim.cmd.startinsert()
    end
  end)
end

return M
