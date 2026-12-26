local pack = require("kaizen.pack")
local bind = require("kaizen.keymap")

local bookmarks = require("kaizen.bookmarks")

local function open_bookmark(path)
  if vim.fn.isdirectory(path) == 1 then
    vim.cmd.Oil(path)
  else
    vim.cmd.edit(path)
  end
end

pack.add("cbochs/grapple.nvim", {
  cmd = "Grapple",
  after = pack.setup("grapple", { scope = "global", command = open_bookmark }),
})

bind.nx({
  { { "<leader>bm", "<leader>ma" }, bookmarks.toggle, "Toggle bookmark" },
  { { "<leader>bl", "<leader>mm" }, bookmarks.toggle_panel, "Bookmarks" },
})
bind.n({
  { "]m", function() bookmarks.cycle("next") end, "Next bookmark" },
  { "[m", function() bookmarks.cycle("prev") end, "Previous bookmark" },
})
