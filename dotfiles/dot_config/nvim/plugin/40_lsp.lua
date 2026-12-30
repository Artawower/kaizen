local pack = require("kaizen.pack")
local bind = require("kaizen.keymap")
local Snacks = require("snacks")

local servers = {
  "ty",
  "ruff",
  "ts_ls",
  "vtsls",
  "angularls",
  "vue_ls",
  "eslint",
  "html",
  "cssls",
  "tailwindcss",
  "jsonls",
  "yamlls",
  "gopls",
  "rust_analyzer",
  "lua_ls",
  "csharp_ls",
  "marksman",
  "codebook",
  "taplo",
}

local function setup_lazydev()
  local rex_types = vim.fn.expand("~/projects/pet/kaizen/types")

  require("lazydev").setup({
    library = vim.uv.fs_stat(rex_types) and { { path = rex_types, words = { "rex" } } } or {},
  })
end

pack.add("folke/lazydev.nvim", { ft = "lua", after = setup_lazydev })
pack.add("neovim/nvim-lspconfig", {
  event = { "BufReadPost", "BufNewFile" },
  cmd = { "LspInfo", "LspLog", "LspRestart", "LspStart", "LspStop" },
  after = function() vim.lsp.enable(servers) end,
})
pack.add("j-hui/fidget.nvim", {
  event = "LspAttach",
  cmd = "Fidget",
  after = pack.setup("fidget"),
})

local function highlight_references(buf)
  local group = vim.api.nvim_create_augroup("LspDocumentHighlight_" .. buf, { clear = true })
  vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
    group = group,
    buffer = buf,
    callback = function()
      local clients = vim.lsp.get_clients({ bufnr = buf, method = "textDocument/documentHighlight" })
      if #clients > 0 then
        vim.lsp.buf.document_highlight()
      end
    end,
  })
  vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
    group = group,
    buffer = buf,
    callback = vim.lsp.buf.clear_references,
  })
end

local function on_attach(args)
  local client = vim.lsp.get_client_by_id(args.data.client_id)
  if not client then
    return
  end

  if client.name == "ruff" then
    client.server_capabilities.hoverProvider = false
  end
  if client.name == "copilot" and client:supports_method("textDocument/inlineCompletion", args.buf) then
    vim.lsp.inline_completion.enable(true, { bufnr = args.buf })
    bind.i({ { "<C-f>", vim.lsp.inline_completion.get, "Accept Copilot completion" } }, { buffer = args.buf })
  end
  if client:supports_method("textDocument/documentHighlight", args.buf) then
    highlight_references(args.buf)
  end
end

vim.api.nvim_create_autocmd("LspAttach", { callback = on_attach })

local function without_selection(fn)
  return function(...)
    if vim.fn.mode():match("[vV\22]") then
      vim.cmd("normal! \27")
    end

    return fn(...)
  end
end

bind.nx({
  { "gd",         without_selection(vim.lsp.buf.definition),  "Go to definition" },
  { "<leader>la", without_selection(vim.lsp.buf.code_action), "Code action" },
  { "<leader>lr", without_selection(vim.lsp.buf.rename),      "Rename symbol" },
  { "<leader>lh", without_selection(vim.lsp.buf.hover),       "Hover" },
})
bind.n({
  { "K",          vim.lsp.buf.hover,                                    "Hover" },
  { "gr",         function() Snacks.picker.lsp_references() end,        "Go to references" },
  { "gi",         function() Snacks.picker.lsp_implementations() end,   "Go to implementation" },
  { "gt",         function() Snacks.picker.lsp_type_definitions() end,  "Go to type definition" },
  { "gD",         require("kaizen.definition").open_right,              "Go to definition in right split" },
  { "<leader>ls", function() Snacks.picker.lsp_symbols() end,           "Document symbols" },
  { "<leader>lS", function() Snacks.picker.lsp_workspace_symbols() end, "Workspace symbols" },
})

vim.filetype.add({
  pattern = {
    [".*/rex/init%.lua%.tmpl"] = "lua",
    [".*/chezmoi/.*%.tmpl"] = "gotmpl",
    [".*/dotfiles/.*%.tmpl"] = "gotmpl",
  },
})

local function format_template(bufnr)
  require("lz.n").trigger_load("conform.nvim")
  local err
  local ran = require("conform").format({ bufnr = bufnr, async = false }, function(message)
    err = message
  end)
  return not ran or err == nil
end

pack.add("dirichy/vimoi.nvim")
require("vimoi").setup({
  keymaps = {
    files = "<leader>cf",
    toggle = "<leader>ct",
    diff = "<leader>cd",
    preview = "<leader>cp",
    refresh = "<leader>cr",
    cancel_command = "<leader>cx",
    format = "<leader>F",
  },
  format = {
    formatter = format_template,
    format_on_save = true,
  },
})

vim.api.nvim_create_autocmd("FileType", {
  pattern = "gotmpl",
  callback = function(ev)
    local lsp = require("vimoi.lsp")
    local opts = { buffer = ev.buf }
    bind.n({
      { "<leader>lh", lsp.hover,           "Hover" },
      { "gd",         lsp.definition,      "Go to definition" },
      { "gD",         lsp.declaration,     "Go to declaration" },
      { "gt",         lsp.type_definition, "Go to type definition" },
      { "gi",         lsp.implementation,  "Go to implementation" },
      { "gr",         lsp.references,      "Go to references" },
      { "<leader>lr", lsp.rename,          "Rename symbol" },
      { "gO",         lsp.document_symbol, "Document symbols" },
    }, opts)
    bind.nx({ { "<leader>la", lsp.code_action, "Code action" } }, opts)
    bind.i({ { "<C-s>", lsp.signature_help, "Signature help" } }, opts)
  end,
})

-- Lsp preview
pack.add("DNLHC/glance.nvim", {
  event = { "Glance definitions", "Glance references", "Glance type_definitions", "Glance implementations" }
})

bind.nx({
  { '<leader>sD', '<CMD>Glance definitions<CR>',      "Glance implementations" },
  { '<leader>sR', '<CMD>Glance references<CR>',       "Glance references" },
  { '<leader>sY', '<CMD>Glance type_definitions<CR>', "Glance type_def" },
  { '<leader>sM', '<CMD>Glance implementations<CR>',  "Glance implementations" },
})
