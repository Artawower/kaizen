-- Change hunks on top of mini.diff.

local M = {}

local function mini_diff()
  require("lz.n").trigger_load("mini.diff")
  return require("mini.diff")
end

--- Show or hide the inline diff overlay of the current buffer.
function M.toggle_overlay()
  mini_diff().toggle_overlay()
end

--- Jump to the next / previous hunk.
---@param direction "next"|"prev"
function M.goto_hunk(direction)
  mini_diff().goto_hunk(direction)
end

--- Start tracking changes in a buffer.
---@param bufnr integer
function M.enable(bufnr)
  mini_diff().enable(bufnr)
end

--- Ask, then discard the hunk under the cursor.
function M.reset_under_cursor()
  local d = mini_diff()
  local bufnr = vim.api.nvim_get_current_buf()
  local line = vim.api.nvim_win_get_cursor(0)[1]
  local data = d.get_buf_data(bufnr)

  if not data then
    return
  end

  local hunk
  for _, item in ipairs(data.hunks) do
    local first = math.max(item.buf_start, 1)
    local last = first + math.max(item.buf_count, 1) - 1
    if line >= first and line <= last then
      hunk = item
      break
    end
  end

  if not hunk then
    vim.notify("No git hunk under cursor")
    return
  end

  local overlay_was_open = data.overlay
  if not overlay_was_open then
    d.toggle_overlay(bufnr)
  end

  vim.schedule(function()
    vim.ui.select({ "Reset", "Cancel" }, {
      prompt = "Discard this hunk?",
    }, function(choice)
      if choice == "Reset" then
        local first = math.max(hunk.buf_start, 1)
        local last = first + math.max(hunk.buf_count, 1) - 1
        d.do_hunks(bufnr, "reset", {
          line_start = first,
          line_end = last,
        })
      end

      if not overlay_was_open then
        d.toggle_overlay(bufnr)
      end
    end)
  end)
end

return M
