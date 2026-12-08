-- Diagnostic helpers: documentation-window check, copying, range queries.

local M = {}

--- "12:5 [ERROR] message"
function M.format(d)
  local severity = vim.diagnostic.severity[d.severity] or "UNKNOWN"

  return string.format("%d:%d [%s] %s", d.lnum + 1, d.col + 1, severity, d.message)
end

--- True when a hover / signature-help window for the current buffer is open.
function M.has_open_documentation()
  local bufnr = vim.api.nvim_get_current_buf()

  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.w[win]["textDocument/hover"] == bufnr
        or vim.w[win]["textDocument/signatureHelp"] == bufnr then
      return true
    end
  end

  return false
end

--- Copy the message of the diagnostic under the cursor (or the first one on the line).
function M.copy_current()
  local cursor = vim.api.nvim_win_get_cursor(0)
  local line = cursor[1] - 1
  local col = cursor[2]

  local diagnostics = vim.diagnostic.get(0, {
    lnum = line,
  })

  if #diagnostics == 0 then
    vim.notify("No diagnostic under cursor", vim.log.levels.INFO)
    return
  end

  local diagnostic = nil

  for _, d in ipairs(diagnostics) do
    local end_col = d.end_col or d.col

    if col >= d.col and col <= end_col then
      diagnostic = d
      break
    end
  end

  diagnostic = diagnostic or diagnostics[1]

  vim.fn.setreg("+", diagnostic.message)

  vim.notify("Diagnostic copied")
end

local function sort_by_position(diagnostics)
  table.sort(diagnostics, function(a, b)
    if a.lnum == b.lnum then
      return a.col < b.col
    end

    return a.lnum < b.lnum
  end)
end

--- Copy every diagnostic of the current buffer, one per line.
function M.copy_all()
  local diagnostics = vim.diagnostic.get(0)

  if #diagnostics == 0 then
    vim.notify("No diagnostics", vim.log.levels.INFO)
    return
  end

  sort_by_position(diagnostics)

  local lines = vim.tbl_map(M.format, diagnostics)

  vim.fn.setreg("+", table.concat(lines, "\n"))

  vim.notify(string.format("%d diagnostics copied", #diagnostics))
end

local function position_before(line1, col1, line2, col2)
  return line1 < line2 or (line1 == line2 and col1 < col2)
end

--- Diagnostics of the current buffer overlapping the given range
--- (1-based lines, 1-based columns, as returned by kaizen.context).
function M.in_range(start_line, start_col, end_line, end_col)
  local result = {}

  local sel_start_line = start_line - 1
  local sel_start_col = start_col - 1
  local sel_end_line = end_line - 1
  local sel_end_col = end_col

  for _, d in ipairs(vim.diagnostic.get(0)) do
    local diag_end_line = d.end_lnum or d.lnum
    local diag_end_col = d.end_col or (d.col + 1)

    local starts_before_selection_ends = position_before(d.lnum, d.col, sel_end_line, sel_end_col)

    local selection_starts_before_diag_ends =
      position_before(sel_start_line, sel_start_col, diag_end_line, diag_end_col)

    if starts_before_selection_ends and selection_starts_before_diag_ends then
      table.insert(result, d)
    end
  end

  sort_by_position(result)

  return result
end

return M
