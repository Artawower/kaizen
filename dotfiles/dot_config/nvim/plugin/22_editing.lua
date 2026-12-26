local pack = require("kaizen.pack")
local bind = require("kaizen.keymap")

bind.nx({ { "c", '"_c' } })
bind.n({
  { "C", '"_C' },
  { "cc", '"_cc' },
  { "d", "x", "Delete character" },
  { "U", "<C-r>", "Redo" },
})
bind.x({ { "p", '"_dP', "Paste without yanking replaced text" } })
bind.map({ "i", "c" }, { { "<M-BS>", "<C-w>", "Delete previous word" } })

vim.g.emmet_install_only_plug = 1
pack.add("mattn/emmet-vim")
bind.map({ "n", "i" }, {
  { "<D-e>", "<Plug>(emmet-expand-abbr)", "Emmet expand", remap = true },
})
bind.x({ { "<D-e>", function() vim.fn["emmet#expandAbbr"](2, "") end, "Emmet wrap" } })

pack.add("nvim-mini/mini.surround")
require("mini.surround").setup({
  mappings = {
    add = "ms",
    delete = "md",
    replace = "mr",
    find = "mf",
    find_left = "mF",
    highlight = "mh",
    suffix_last = "l",
    suffix_next = "n",
  },
})

pack.add("windwp/nvim-ts-autotag")
require("nvim-ts-autotag").setup()

pack.add("windwp/nvim-autopairs", {
  event = "InsertEnter",
  after = pack.setup("nvim-autopairs", {
    check_ts = true,
    ignored_next_char = "[%w%.]",
    enable_check_bracket_line = true,
    enable_moveright = true,
  }),
}, { confirm = false })

pack.add("Goose97/timber.nvim", {
  after = pack.setup("timber", { keymaps = { insert_log_below = "<C-D-i>" } }),
}, { confirm = false })

pack.add("gbprod/yanky.nvim")
require("yanky").setup()
bind.n({
  { "p", "<Plug>(YankyPutAfter)", "Paste", remap = true },
  { "P", "<Plug>(YankyPutBefore)", "Paste before", remap = true },
})
bind.nx({ { { "<M-y>", "<leader>fy" }, "<cmd>YankyRingHistory<CR>", "Yank history" } })
bind.i({ { "<M-y>", require("kaizen.yank").insert_from_history, "Yank history" } })
