-- Bookmarks on top of grapple.nvim.

local M = {}

--- Tag the current file (or Oil directory); untag it when it is already tagged.
function M.toggle()
  require("lz.n").trigger_load("grapple.nvim")
  local grapple = require("grapple")
  local path

  if vim.bo.filetype == "oil" then
    path = require("oil").get_current_dir()
  else
    path = vim.api.nvim_buf_get_name(0)
  end

  if not path or path == "" then
    return
  end

  if grapple.exists({ path = path }) then
    grapple.untag({ path = path })
    return
  end

  vim.ui.input({
    prompt = "Bookmark name: ",
  }, function(name)
    if name == nil then
      return
    end

    grapple.tag({
      path = path,
      name = name ~= "" and name or nil,
    })
  end)
end

--- Open or close the bookmarks panel.
function M.toggle_panel()
  require("lz.n").trigger_load("grapple.nvim")
  require("grapple").toggle_tags()
end

--- Jump to the next / previous bookmark.
---@param direction "next"|"prev"
function M.cycle(direction)
  require("lz.n").trigger_load("grapple.nvim")
  require("grapple").cycle_tags(direction)
end

return M
