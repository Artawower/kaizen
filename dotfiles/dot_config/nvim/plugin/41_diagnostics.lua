local pack = require("kaizen.pack")
local bind = require("kaizen.keymap")
local Snacks = require("snacks")

local diagnostics = require("kaizen.diagnostics")

vim.diagnostic.config({
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = "●",
      [vim.diagnostic.severity.WARN] = "●",
      [vim.diagnostic.severity.INFO] = "●",
      [vim.diagnostic.severity.HINT] = "●",
    },
  },

  underline = true,
  virtual_text = false,
  virtual_lines = false,
  float = {
    border = "rounded",
    source = true,
  },
  severity_sort = true,
})

pack.add("rachartier/tiny-inline-diagnostic.nvim")
require("tiny-inline-diagnostic").setup({ preset = "modern" })

bind.n({
  { { "]d", "<C-j>" }, function() vim.diagnostic.jump({ count = 1 }) end,  "Next diagnostic" },
  { { "[d", "<C-k>" }, function() vim.diagnostic.jump({ count = -1 }) end, "Previous diagnostic" },
  { "<leader>ec",      diagnostics.copy_current,                           "Copy diagnostic" },
  { "<leader>eC",      diagnostics.copy_all,                               "Copy all diagnostics" },
  { "<leader>ld",      function() Snacks.picker.diagnostics_buffer() end,  "Diagnostics" },
})

pack.add("folke/trouble.nvim", { cmd = "Trouble", after = pack.setup("trouble") })

local function expand_context()
  require("quicker").expand({ before = 2, after = 2, add_to_existing = true })
end

local quicker = {
  keys = {
    { ">", expand_context,                               desc = "Expand context" },
    { "<", function() require("quicker").collapse() end, desc = "Collapse context" },
  },
}
pack.add("stevearc/quicker.nvim", {
  ft = "qf",
  cmd = { "QuickerToggle", "QuickerOpen" },
  after = pack.setup("quicker", quicker),
})

local function toggle_quickfix()
  require("lz.n").trigger_load("quicker.nvim")
  require("quicker").toggle()
end

bind.n({ { "<leader>el", toggle_quickfix, "Quickfix" } })

-- Better typescript errors
pack.add({
  "dmmulroy/ts-error-translator.nvim"
})
require("ts-error-translator").setup({
  -- Auto-attach to LSP servers for TypeScript diagnostics (default: true)
  auto_attach = true,

  -- LSP server names to translate diagnostics for (default shown below)
  servers = {
    "astro",
    "svelte",
    "ts_ls",
    "tsserver", -- deprecated, use ts_ls
    "typescript-tools",
    "volar",
    "vtsls",
  },
})
