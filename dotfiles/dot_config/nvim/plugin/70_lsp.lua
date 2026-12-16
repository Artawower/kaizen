local map = require("kaizen.keymap").map

-- Per-server settings live in after/lsp/<server>.lua. They must be in `after/`: Neovim merges
-- lsp/*.lua in runtimepath order, so a file in lsp/ would lose to nvim-lspconfig's
-- own defaults. Here: which servers to enable, and how they attach.

-- LSP attach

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
  "taplo"
  -- "copilot", -- temporarily disabled (ghost-text conflicts with Minuet)
}

vim.pack.add({
  {
    -- Teaches lua_ls about the plugins you `require` (go to definition, completion) and
    -- about the Neovim runtime, so no `workspace.library` is needed in after/lsp/lua_ls.lua.
    src = "https://github.com/folke/lazydev.nvim",
    data = {
      ft = "lua",
      after = function()
        -- A `workspace.library` in a project's .luarc.json overrides what lazydev sends and
        -- breaks go-to-definition for required plugins, so Rex's types are given here instead.
        local rex_types = vim.fn.expand("~/projects/pet/kaizen/types")

        require("lazydev").setup({
          library = vim.uv.fs_stat(rex_types) and { { path = rex_types, words = { "rex" } } } or {},
        })
      end,
    },
  },
  {
    src = "https://github.com/folke/trouble.nvim",
    data = {
      cmd = "Trouble",
      after = function()
        require("trouble").setup()
      end,
    },
  },
  {
    src = "https://github.com/neovim/nvim-lspconfig",
    data = {
      event = { "BufReadPost", "BufNewFile" },
      cmd = { "LspInfo", "LspLog", "LspRestart", "LspStart", "LspStop" },
      after = function()
        vim.lsp.enable(servers)
      end,
    },
  },
  {
    src = "https://github.com/j-hui/fidget.nvim",
    data = {
      event = "LspAttach",
      cmd = "Fidget",
      after = function()
        require("fidget").setup()
      end,
    },
  },
  {
    src = "https://github.com/nvim-treesitter/nvim-treesitter-context",
    data = {
      event = "DeferredUIEnter",
      cmd = "TSContextToggle",
      after = function()
        require("treesitter-context").setup({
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
        })
      end,
    },
  },
  {
    src = "https://github.com/mfussenegger/nvim-lint",
    data = {
      ft = { "go", "css", "scss", "vue", "sh" },
      after = function()
        require("lint").linters_by_ft = {
          go = { "golangcilint" },
          css = { "stylelint" },
          scss = { "stylelint" },
          vue = { "stylelint" },
          sh = { "shellcheck" },
        }
      end,
    },
  },
  {
    src = "https://github.com/stevearc/quicker.nvim",
    data = {
      ft = "qf",
      cmd = { "QuickerToggle", "QuickerOpen" },
      after = function()
        require("quicker").setup({
          keys = {
            {
              ">",
              function()
                require("quicker").expand({
                  before = 2,
                  after = 2,
                  add_to_existing = true,
                })
              end,
              desc = "Expand context",
            },
            {
              "<",
              function()
                require("quicker").collapse()
              end,
              desc = "Collapse context",
            },
          },
        })
      end,
    },
  },
}, { load = require("lz.n").load })

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)

    if not client then
      return
    end

    require("lz.n").trigger_load("fidget.nvim")

    if client.name == "ruff" then
      client.server_capabilities.hoverProvider = false
    end

    if
        client.name == "copilot"
        and client:supports_method(
          vim.lsp.protocol.Methods.textDocument_inlineCompletion,
          args.buf
        )
    then
      vim.lsp.inline_completion.enable(true, {
        bufnr = args.buf,
      })

      map("i", "<C-f>", vim.lsp.inline_completion.get, {
        buffer = args.buf,
        desc = "Accept Copilot completion",
      })
    end
  end,
})

-- LSP keymaps

local function without_selection(fn)
  return function(...)
    if vim.fn.mode():match("[vV\22]") then
      vim.cmd("normal! \27")
    end

    return fn(...)
  end
end

map({ "n", "x" }, "gd", without_selection(vim.lsp.buf.definition), {
  desc = "Go to definition",
})

map({ "n", "x" }, "<leader>la", without_selection(vim.lsp.buf.code_action), {
  desc = "Code action",
})


map({ "n", "x" }, "<leader>lr", without_selection(vim.lsp.buf.rename), {
  desc = "Rename symbol",
})


map({ "n", "x" }, "<leader>lh", without_selection(vim.lsp.buf.hover), {
  desc = "Hover",
})


-- Breadcrumbs

vim.api.nvim_create_autocmd("FileType", {
  callback = function(args)
    local ok, parser = pcall(vim.treesitter.get_parser, args.buf)
    if ok and parser and vim.bo[args.buf].buftype == "" then
      require("lz.n").trigger_load("nvim-treesitter-context")
    end
  end,
})

-- Document highlight

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)

    if not client
        or not client:supports_method(
          "textDocument/documentHighlight",
          args.buf
        )
    then
      return
    end

    local group = vim.api.nvim_create_augroup(
      "LspDocumentHighlight_" .. args.buf,
      { clear = true }
    )

    vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
      group = group,
      buffer = args.buf,
      callback = function()
        for _, c in ipairs(vim.lsp.get_clients({ bufnr = args.buf })) do
          if c:supports_method(
                "textDocument/documentHighlight",
                args.buf
              ) then
            vim.lsp.buf.document_highlight()
            return
          end
        end
      end,
    })

    vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
      group = group,
      buffer = args.buf,
      callback = vim.lsp.buf.clear_references,
    })
  end,
})

-- Diagnostics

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

vim.api.nvim_create_autocmd("CursorHold", {
  callback = function()
    if require("kaizen.diagnostics").has_open_documentation() then
      return
    end

    vim.diagnostic.open_float(nil, {
      scope = "line",
      focus = false,
    })
  end,
})

map("n", "<leader>ec", function()
  require("kaizen.diagnostics").copy_current()
end, {
  desc = "Copy diagnostic",
})

map("n", "<leader>eC", function()
  require("kaizen.diagnostics").copy_all()
end, {
  desc = "Copy all diagnostics",
})

-- Linting

local lint_group = vim.api.nvim_create_augroup("KaizenLint", { clear = true })

vim.api.nvim_create_autocmd("FileType", {
  pattern = { "go", "css", "scss", "vue", "sh" },
  group = lint_group,
  callback = function(args)
    require("lz.n").trigger_load("nvim-lint")
    require("kaizen.lint").try_lint()
    vim.api.nvim_clear_autocmds({ group = lint_group, buffer = args.buf })
    vim.api.nvim_create_autocmd({ "BufWritePost", "InsertLeave" }, {
      group = lint_group,
      buffer = args.buf,
      callback = function()
        require("kaizen.lint").try_lint()
      end,
    })
  end,
})

-- Errors group (`<leader>e`). Deliberately not `<leader>qq`: any longer mapping starting
-- with `<leader>q` makes Neovim wait 'timeoutlen' (1s) before running `<leader>q` (close buffer).
map("n", "<leader>el", function()
  require("lz.n").trigger_load("quicker.nvim")
  require("quicker").toggle()
end, {
  desc = "Quickfix",
})

-- Copy context

map({ "n", "x" }, "<leader>ac", function()
  require("kaizen.context").copy()
end, {
  desc = "Copy code with context",
})

map("x", "N", function()
  require("kaizen.context").copy()
end, {
  desc = "Copy selection with context",
})


-- Compile

vim.api.nvim_create_user_command("Run", function(opts)
  require("kaizen.run").shell(opts.args)
end, {
  nargs = "+",
  complete = "shellcmd",
})

vim.api.nvim_create_user_command("Tasks", function()
  require("kaizen.run").tasks()
end, {})


-- Python
vim.api.nvim_create_autocmd("PackChanged", {
  callback = function(ev)
    local name, kind = ev.data.spec.name, ev.data.kind
    if name == "sniprun" and (kind == "install" or kind == "update") then
      vim.system({ "bash", "./install.sh" }, { cwd = ev.data.path }):wait()
    end
  end,
})

vim.pack.add({
  { src = "https://github.com/michaelb/sniprun" },
})

require("sniprun").setup({
  selected_interpreters = { "Python3_fifo" },
  repl_enable = { "Python3_fifo" },
  display = { "VirtualText" },
  live_mode_toggle = "enable",
  live_display = { "VirtualText" },
  display_options = {
    virtual_text_clear_on_cursor_moved = false,
    notification_timeout = 5,
  },
})
