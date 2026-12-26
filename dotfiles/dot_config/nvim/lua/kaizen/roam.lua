local M = {}

local function roam_picker(on_confirm)
  require("lz.n").trigger_load("org-roam.nvim")
  local roam = require("org-roam")
  local snacks = require("snacks")
  local db = roam.database:internal_sync()
  local items = {}

  for _, id in ipairs(db:ids()) do
    local node = db:get(id)
    items[#items + 1] = {
      text = table.concat({
        node.title,
        table.concat(node.aliases, " "),
        table.concat(node.tags, " "),
      }, " "),
      node = node,
      file = node.file,
      pos = {
        node.range.start.row + 1,
        node.range.start.column,
      },
    }
  end

  snacks.picker.pick({
    title = "Org Roam",
    items = items,
    format = function(item)
      return {
        { item.node.title },
      }
    end,
    confirm = function(picker, item)
      picker:close()
      if item then
        on_confirm(item.node)
      end
    end,
  })
end

function M.find()
  roam_picker(function(node)
    require("org-roam.utils").goto_node({
      node = node,
    })
  end)
end

function M.insert()
  local win = vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_get_current_buf()
  local cursor = vim.api.nvim_win_get_cursor(win)

  roam_picker(function(node)
    local link = ("[[id:%s][%s]]"):format(node.id, node.title)
    vim.api.nvim_buf_set_text(
      buf,
      cursor[1] - 1,
      cursor[2],
      cursor[1] - 1,
      cursor[2],
      { link }
    )
  end)
end

return M
