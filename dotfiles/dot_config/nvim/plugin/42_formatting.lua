local pack = require("kaizen.pack")
local bind = require("kaizen.keymap")

local prettier = { "prettierd", "prettier", stop_after_first = true }
local conform = {
  formatters_by_ft = {
    lua = { "stylua" },
    python = { "ruff_format" },
    javascript = prettier,
    typescript = prettier,
    javascriptreact = prettier,
    typescriptreact = prettier,
    html = prettier,
    htmlangular = { "prettier_angular" },
    go = { "gofmt" },
    rust = { "rustfmt" },
  },
  formatters = {
    prettier_angular = {
      inherit = "prettier",
      prepend_args = { "--parser", "angular" },
    },
  },
  format_on_save = {
    timeout_ms = 1000,
    lsp_format = "fallback",
  },
}
pack.add("stevearc/conform.nvim", {
  event = "BufWritePre",
  cmd = "ConformInfo",
  after = pack.setup("conform", conform),
}, { confirm = false })

local function format()
  require("lz.n").trigger_load("conform.nvim")
  require("conform").format({ async = true, lsp_format = "fallback" })
end

bind.nx({ { "\\p", format, "Format" } })

local linters = {
  go = { "golangcilint" },
  css = { "stylelint" },
  scss = { "stylelint" },
  vue = { "stylelint" },
  sh = { "shellcheck" },
}
local filetypes = vim.tbl_keys(linters)
pack.add("mfussenegger/nvim-lint", {
  ft = filetypes,
  after = function() require("lint").linters_by_ft = linters end,
})

local lint_group = vim.api.nvim_create_augroup("KaizenLint", { clear = true })
local try_lint = require("kaizen.lint").try_lint

vim.api.nvim_create_autocmd("FileType", {
  pattern = filetypes,
  group = lint_group,
  callback = function(args)
    require("lz.n").trigger_load("nvim-lint")
    try_lint()
    vim.api.nvim_clear_autocmds({ group = lint_group, buffer = args.buf })
    vim.api.nvim_create_autocmd({ "BufWritePost", "InsertLeave" }, {
      group = lint_group,
      buffer = args.buf,
      callback = try_lint,
    })
  end,
})
