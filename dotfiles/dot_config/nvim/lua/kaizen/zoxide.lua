local M = {}

--- Directory of the current buffer: the listed directory in Oil, the file's directory otherwise.
---@return string
local function current_dir()
  if vim.bo.filetype == "oil" then
    local dir = require("oil").get_current_dir()

    if dir then
      return dir
    end
  end

  local file = vim.api.nvim_buf_get_name(0)

  if file ~= "" and not file:find("^%a[%w+.-]*://") then
    return vim.fs.dirname(file)
  end

  return vim.fn.getcwd()
end

--- Add the current buffer's directory to the zoxide database (or raise its rank).
function M.add_current_dir()
  local dir = current_dir()
  local result = vim.system({ "zoxide", "add", dir }):wait()

  if result.code ~= 0 then
    vim.notify("zoxide add failed: " .. vim.trim(result.stderr), vim.log.levels.ERROR)
    return
  end

  vim.notify("zoxide: added " .. vim.fn.fnamemodify(dir, ":~"))
end

return M
