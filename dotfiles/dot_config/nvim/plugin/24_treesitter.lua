local pack = require("kaizen.pack")

local treesitter_parsers = {
  "lua",
  "python",
  "go",
  "rust",
  "javascript",
  "typescript",
  "tsx",
  "json",
  "html",
  "css",
  "bash",
  "markdown",
  "vue",
}

local treesitter_filetypes = {
  bash = true,
  css = true,
  go = true,
  html = true,
  javascript = true,
  javascriptreact = true,
  json = true,
  jsonc = true,
  lua = true,
  markdown = true,
  markdown_inline = true,
  python = true,
  rust = true,
  scss = true,
  sh = true,
  typescript = true,
  typescriptreact = true,
  vue = true,
  zsh = true,
}

pack.add("nvim-treesitter/nvim-treesitter", {
  event = "DeferredUIEnter",
  cmd = { "TSInstall", "TSUpdate", "TSUpdateSync", "TSUninstall" },
  after = function()
    require("nvim-treesitter").install(treesitter_parsers)
  end,
}, { confirm = false })

vim.api.nvim_create_autocmd("FileType", {
  callback = function(args)
    if treesitter_filetypes[args.match] then
      require("lz.n").trigger_load("nvim-treesitter")
    end
    pcall(vim.treesitter.start, args.buf)
  end,
})

local context = {
  enable = true,
  multiwindow = false,
  max_lines = 0,
  min_window_height = 0,
  line_numbers = true,
  multiline_threshold = 20,
  trim_scope = "outer",
  mode = "cursor",
  separator = nil,
  zindex = 20,
  on_attach = nil,
}
pack.add("nvim-treesitter/nvim-treesitter-context", {
  event = "DeferredUIEnter",
  cmd = "TSContextToggle",
  after = pack.setup("treesitter-context", context),
})

vim.api.nvim_create_autocmd("FileType", {
  callback = function(args)
    local ok, parser = pcall(vim.treesitter.get_parser, args.buf)
    if ok and parser and vim.bo[args.buf].buftype == "" then
      require("lz.n").trigger_load("nvim-treesitter-context")
    end
  end,
})

pack.add("chrisgrieser/nvim-origami")
require("origami").setup({
  autoFold = {
    enabled = false,
  },
})
