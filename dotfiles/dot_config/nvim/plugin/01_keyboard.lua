local pack = require("kaizen.pack")
local bind = require("kaizen.keymap")

require("kaizen.langmap").setup()

pack.add("folke/which-key.nvim", {
  event = "DeferredUIEnter",
  cmd = "WhichKey",
  after = pack.setup("which-key", { delay = 400 }),
})

local function show_keymaps()
  require("lz.n").trigger_load("which-key.nvim")
  require("which-key").show({ global = false })
end

bind.n({ { "<leader>?", show_keymaps, "Keymaps" } })
