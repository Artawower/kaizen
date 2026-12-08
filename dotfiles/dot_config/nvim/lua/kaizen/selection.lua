-- Selection helpers: Helix-style insert/append around a selection, search for
-- the selected text, treesitter node picking.

local M = {}

--- Insert before / append after the current Visual selection.
---@param side "start"|"end"
local function insert_around(side)
  return function()
    local mode = vim.fn.mode()

    -- Blockwise selection: Vim's own block insert / append on every line.
    if mode == "\22" then
      vim.api.nvim_feedkeys(side == "start" and "I" or "A", "ni", false)
      return
    end

    -- `getpos("v")` is the selection anchor, `getpos(".")` the cursor; either can be first.
    local first, last = vim.fn.getpos("v"), vim.fn.getpos(".")
    if first[2] > last[2] or (first[2] == last[2] and first[3] > last[3]) then
      first, last = last, first
    end

    vim.cmd("normal! \27")

    -- Linewise selection: start of the first line / end of the last line.
    if mode == "V" then
      if side == "start" then
        vim.api.nvim_win_set_cursor(0, { first[2], 0 })
        vim.cmd.startinsert()
      else
        vim.api.nvim_win_set_cursor(0, { last[2], 0 })
        vim.cmd.startinsert({ bang = true })
      end
      return
    end

    -- Characterwise selection: before the first character / after the last one.
    local edge = side == "start" and first or last
    local line = vim.api.nvim_buf_get_lines(0, edge[2] - 1, edge[2], false)[1] or ""
    local col = math.min(math.max(edge[3] - 1, 0), #line)

    if side == "end" and col < #line then
      -- step over the whole (possibly multibyte) last character
      col = col + #vim.fn.strcharpart(line:sub(col + 1), 0, 1)
    end

    vim.api.nvim_win_set_cursor(0, { edge[2], col })
    vim.cmd.startinsert()
  end
end

M.insert_before = insert_around("start")
M.append_after = insert_around("end")

--- Search for the text of the current Visual selection (literally) and jump to the next match.
function M.search()
  local lines = vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = vim.fn.mode() })

  if #lines == 0 then
    return
  end

  for i, line in ipairs(lines) do
    lines[i] = vim.fn.escape(line, "\\")
  end

  local pattern = "\\V" .. table.concat(lines, "\\n")

  vim.cmd("normal! \27")

  vim.fn.setreg("/", pattern)
  vim.o.hlsearch = true

  vim.cmd("normal! n")
end

--- Label the treesitter node under the cursor and its parents (nvim-treehopper);
--- pressing a label selects that node. Also works as an operator target.
function M.pick_node()
  require("lz.n").trigger_load("nvim-treehopper")

  -- treehopper starts its own selection with `v`, which would toggle an active one off
  if vim.fn.mode():match("^[vV\22]") then
    vim.cmd("normal! \27")
  end

  require("tsht").nodes()
end

return M
