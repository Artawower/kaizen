local bind = require("kaizen.keymap")

local selection = require("kaizen.selection")

for _, lhs in ipairs({ "an", "in" }) do
  pcall(vim.keymap.del, { "x", "o" }, lhs)
end

vim.api.nvim_create_autocmd("VimEnter", {
  callback = function()
    pcall(vim.keymap.del, "x", "a%")
    bind.n({ { "<D-a>", "ggVG", "Select entire buffer" } })
  end,
})

bind.n({
  { "mi", "vi", "Select inside text object" },
  { "ma", "va", "Select around text object" },
  { "x", "V", "Select line" },
  { "mm", "<Plug>(MatchitNormalForward)", "Matching bracket" },
})
bind.x({
  { "mi", "i", "Select inside text object" },
  { "ma", "a", "Select around text object" },
  { "i", selection.insert_before, "Insert before selection" },
  { "a", selection.append_after, "Append after selection" },
  { "x", "j", "Select next line" },
  { "X", "k", "Select previous line" },
  { "/", selection.search, "Search selection" },
  { "-", function() vim.treesitter.select("child") end, "Shrink selection" },
})
bind.nx({ { "+", function() vim.treesitter.select("parent") end, "Expand selection" } })
