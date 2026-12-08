-- Go to definition in a split on the right.

local window = require("kaizen.window")

local M = {}

local function open_location(win, item)
  vim.api.nvim_win_call(win, function()
    if item.bufnr and item.bufnr > 0 then
      vim.api.nvim_win_set_buf(win, item.bufnr)
    elseif item.filename then
      vim.cmd.edit(vim.fn.fnameescape(item.filename))
    end

    vim.api.nvim_win_set_cursor(win, {
      item.lnum or 1,
      math.max((item.col or 1) - 1, 0),
    })
  end)
end

--- Jump to the definition in the right window; with several results, list them in a picker.
function M.open_right()
  vim.lsp.buf.definition({
    on_list = function(result)
      if #result.items == 0 then
        vim.notify("Definition not found", vim.log.levels.INFO)
        return
      end

      local target = window.right_split()

      if #result.items == 1 then
        open_location(target, result.items[1])
        vim.api.nvim_set_current_win(target)
        return
      end

      vim.fn.setqflist({}, " ", result)

      vim.api.nvim_set_current_win(target)
      require("snacks").picker.qflist()
    end,
  })
end

return M
