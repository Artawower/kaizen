local pack = require("kaizen.pack")
local bind = require("kaizen.keymap")

bind.nx({
  { "j", "gj", "Down" },
  { "k", "gk", "Up" },
})

pack.add("folke/flash.nvim")
local flash = require("flash")
flash.setup({
  label = { uppercase = false },
  modes = {
    char = { enabled = false },
    treesitter = {
      label = { before = true, after = false },
    },
    treesitter_search = {
      label = { before = true, after = false },
    },
  },
  highlight = {
    groups = {
      match = "DiagnosticInfo",
      current = "IncSearch",
      label = "ErrorMsg",
    },
  },
})

local function jump_word()
  flash.jump({ search = { mode = "search" }, pattern = [[\<]], highlight = { backdrop = false } })
end

bind.map({ "n", "x", "o" }, {
  { "f", jump_word, "Navigate to word" },
  { "F", function() flash.jump({ highlight = { backdrop = false } }) end, "Jump to any character" },
  { "mN", function() flash.treesitter({ highlight = { backdrop = false } }) end, "Select treesitter node (hints)" },
  { "mn", function() flash.treesitter_search({ highlight = { backdrop = false } }) end, "Select treesitter node (search)" },
})
