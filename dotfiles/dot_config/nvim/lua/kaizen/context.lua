-- "Copy code with context": the selection (or current line) with its file path,
-- line numbers and the diagnostics inside it. Handy for pasting into an AI chat.

local diagnostics = require("kaizen.diagnostics")

local M = {}

local function get_selection()
  local mode = vim.fn.mode()
  if not mode:match("[vV\22]") then
    local line = vim.api.nvim_win_get_cursor(0)[1]
    local text = vim.api.nvim_get_current_line()
    return { text }, line, 1, line, #text
  end

  local start_pos = vim.fn.getpos("v")
  local end_pos = vim.fn.getpos(".")
  local opts = { type = mode, exclusive = vim.o.selection == "exclusive" }
  local lines = vim.fn.getregion(start_pos, end_pos, opts)
  local positions = vim.fn.getregionpos(start_pos, end_pos, opts)
  local first = positions[1][1]
  local last = positions[#positions][2]
  local last_line = vim.api.nvim_buf_get_lines(0, last[2] - 1, last[2], false)[1]

  return lines, first[2], math.max(first[3], 1), last[2], math.min(#last_line, last[3] + last[4])
end

--- Copy the selection (or the current line) with path, line numbers and diagnostics.
function M.copy()
  local lines, start_line, start_col, end_line, end_col = get_selection()

  local name = vim.api.nvim_buf_get_name(0)
  local root = vim.fs.root(name, { ".jj", ".git" }) or vim.fn.getcwd()
  local path = name ~= "" and (vim.fs.relpath(root, name) or name) or "[No Name]"

  local result = string.format("%s, line numbers %d:%d\n\n%s", path, start_line, end_line, table.concat(lines, "\n"))

  local found = diagnostics.in_range(start_line, start_col, end_line, end_col)

  if #found > 0 then
    result = result .. "\n\nDiagnostics:\n" .. table.concat(vim.tbl_map(diagnostics.format, found), "\n")
  end

  vim.fn.setreg("+", result)

  vim.notify(string.format("Selection copied with %d diagnostics", #found))
end

return M
