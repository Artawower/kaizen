-- Editing: treesitter, text helpers, formatting, completion, file explorer, buffer
-- switcher, developer tools. One section per feature, each with its plugin(s) and keys.

local map = require("kaizen.keymap").map

-- Lua helpers that other plugins (octo, timber, ...) depend on.
vim.pack.add({ "https://github.com/nvim-lua/plenary.nvim" })

-- Treesitter -----------------------------------------------------------------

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

vim.pack.add({
  {
    src = "https://github.com/nvim-treesitter/nvim-treesitter",
    data = {
      event = "DeferredUIEnter",
      cmd = { "TSInstall", "TSUpdate", "TSUpdateSync", "TSUninstall" },
      after = function()
        require("nvim-treesitter").install(treesitter_parsers)
      end,
    },
  },
}, { load = require("lz.n").load, confirm = false })

vim.api.nvim_create_autocmd("FileType", {
  callback = function(args)
    if treesitter_filetypes[args.match] then
      require("lz.n").trigger_load("nvim-treesitter")
      pcall(vim.treesitter.start, args.buf)
      return
    end

    pcall(vim.treesitter.start, args.buf)
  end,
})

-- Text helpers: emmet, tags, surround, pairs, logging ----------------------------

vim.g.emmet_install_only_plug = 1

vim.pack.add({
  "https://github.com/mattn/emmet-vim",
  "https://github.com/nvim-mini/mini.surround",
  "https://github.com/windwp/nvim-ts-autotag",
})

vim.pack.add({
  {
    src = "https://github.com/windwp/nvim-autopairs",
    data = {
      event = "InsertEnter",
      after = function()
        require("nvim-autopairs").setup({
          check_ts = true,
          ignored_next_char = "[%w%.]",
          enable_check_bracket_line = true,
          enable_moveright = true,
        })
      end,
    },
  },
  {
    src = "https://github.com/Goose97/timber.nvim",
    data = {
      after = function()
        require("timber").setup({
          keymaps = {
            insert_log_below = "<C-D-i>",
          },
        })
      end,
    },
  },
}, { load = require("lz.n").load, confirm = false })

require("nvim-ts-autotag").setup()

map({ "n", "i" }, "<D-e>", "<Plug>(emmet-expand-abbr)", {
  remap = true,
  desc = "Emmet expand",
})

map("x", "<D-e>", function()
  vim.fn["emmet#expandAbbr"](2, "")
end, {
  desc = "Emmet wrap",
})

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

-- Yank ring (yanky.nvim): history of yanks and deletes, like Emacs' kill ring -----

-- Loaded eagerly: it records yanks through TextYankPost, so a lazy load would miss the
-- ones before first use. The history is kept in ShaDa across restarts.
vim.pack.add({ "https://github.com/gbprod/yanky.nvim" })

require("yanky").setup()

-- `remap` is needed for <Plug> targets. Visual `p` stays "_dP (20_keymaps.lua).
map("n", "p", "<Plug>(YankyPutAfter)", { remap = true, desc = "Paste" })
map("n", "P", "<Plug>(YankyPutBefore)", { remap = true, desc = "Paste before" })

-- Emacs' consult-yank-pop: a picker over the yank history, Enter pastes the entry.
map({ "n", "x" }, { "<M-y>", "<leader>fy" }, "<cmd>YankyRingHistory<CR>", { desc = "Yank history" })

map("i", "<M-y>", function()
  require("kaizen.yank").insert_from_history()
end, { desc = "Yank history" })

-- Formatting (conform.nvim) --------------------------------------------------

vim.pack.add({
  {
    src = "https://github.com/stevearc/conform.nvim",
    data = {
      event = "BufWritePre",
      cmd = "ConformInfo",
      after = function()
        require("conform").setup({
          formatters_by_ft = {
            lua = { "stylua" },
            python = { "ruff_format" },
            javascript = { "prettierd", "prettier", stop_after_first = true },
            typescript = { "prettierd", "prettier", stop_after_first = true },
            javascriptreact = { "prettierd", "prettier", stop_after_first = true },
            typescriptreact = { "prettierd", "prettier", stop_after_first = true },
            html = { "prettierd", "prettier", stop_after_first = true },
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
        })
      end,
    },
  },
}, { load = require("lz.n").load, confirm = false })

map({ "n", "x" }, "\\p", function()
  require("lz.n").trigger_load("conform.nvim")
  require("conform").format({
    async = true,
    lsp_format = "fallback",
  })
end, {
  desc = "Format",
})

-- Completion (blink.cmp, friendly-snippets) ------------------------------------

vim.pack.add({
  "https://github.com/rafamadriz/friendly-snippets",
  {
    src = "https://github.com/saghen/blink.cmp",
    version = vim.version.range("2.*"),
  },
})

require("blink.cmp").setup({
  sources = {
    default = {
      "lsp",
      "path",
      "snippets",
      "buffer",
    },
    providers = {
      minuet = {
        name = "minuet",
        module = "minuet.blink",
        async = true,
        timeout_ms = 3000,
        score_offset = 50,
      },
    },
  },
  keymap = {
    preset = "enter",
    ["<C-n>"] = { "select_next", "fallback" },
    ["<C-p>"] = { "select_prev", "fallback" },
    ["<C-j>"] = { "select_next", "fallback" },
    ["<C-k>"] = { "select_prev", "fallback" },
    ["<C-S-Space>"] = {
      function(cmp)
        require("lz.n").trigger_load("minuet-ai.nvim")
        return require("minuet").make_blink_map()(cmp)
      end,
    },
    ["<CR>"] = {
      function(cmp)
        return cmp.accept({
          callback = function()
            vim.schedule(function()
              cmp.show_signature()
            end)
          end,
        })
      end,
      "fallback",
    },
    ["<Tab>"] = {
      function(cmp)
        return cmp.accept({
          callback = function()
            vim.schedule(function()
              cmp.show_signature()
            end)
          end,
        })
      end,
      "snippet_forward",
      "fallback",
    },
    ["<S-Tab>"] = {
      "snippet_backward",
      "fallback",
    },
  },
  completion = {
    documentation = {
      auto_show = true,
      auto_show_delay_ms = 200,
    },
  },
  signature = {
    enabled = true,
    window = {
      show_documentation = false,
    },
  },
  cmdline = {
    keymap = {
      preset = "inherit",
      -- No "fallback" here: it would type a literal Tab (shown as ^I) instead of completing.
      ["<Tab>"] = {
        "select_and_accept",
        "show_and_insert_or_accept_single",
      },
      ["<S-Tab>"] = {
        "select_prev",
      },
    },
    completion = {
      list = {
        selection = {
          preselect = false,
          auto_insert = false,
        },
      },
      menu = {
        auto_show = true,
      },
    },
  },
})

vim.lsp.config("*", {
  capabilities = require("blink.cmp").get_lsp_capabilities({
    textDocument = {
      completion = {
        completionItem = {
          snippetSupport = false,
        },
      },
    },
  }),
})

-- File explorer (oil.nvim) -----------------------------------------------------

-- Oil's own keymaps are not created through kaizen.keymap.map, so add the Russian twins here.
local function oil_sort_keymaps()
  local sorts = {
    ["<leader>sd"] = { desc = "Sort by mtime", sort = { { "mtime", "desc" }, { "name", "asc" } } },
    ["<leader>sn"] = { desc = "Sort by name", sort = { { "type", "asc" }, { "name", "asc" } } },
  }
  ---@type table<string, boolean|string|table>
  local keymaps = {
    ["<C-l>"] = false,
    ["gr"] = "actions.refresh",
  }

  for lhs, item in pairs(sorts) do
    local keymap = {
      desc = item.desc,
      callback = function()
        require("oil").set_sort(item.sort)
      end,
    }
    ---@cast keymap any
    keymaps[lhs] = keymap
    keymaps[require("kaizen.langmap").to_cyrillic(lhs)] = keymap
  end

  return keymaps
end


vim.pack.add({
  {
    src = "https://github.com/stevearc/oil.nvim",
    data = {
      cmd = "Oil",
      after = function()
        require("oil").setup({
          view_options = {
            show_hidden = true,
          },
          keymaps = oil_sort_keymaps(),
        })
      end,
    },
  },
}, { load = require("lz.n").load, confirm = false })

map("n", "<leader>.", "<cmd>Oil<CR>", {
  desc = "Open parent directory",
})

map("n", "<leader>op", function()

end, {
  desc = "Open Tree"
})

map("n", "<leader>>", function()
  local win = require("kaizen.window").right_split()
  vim.api.nvim_set_current_win(win)
  vim.cmd.Oil()
end, {
  desc = "Oil in right split",
})

-- Open buffers (bento.nvim) ----------------------------------------------------

vim.pack.add({
  {
    src = "https://github.com/serhez/bento.nvim",
    version = "feat/v2",
  },
})

require("bento").setup({
  max_open_buffers = nil,
  buffer_deletion_metric = "frecency_access",
  buffer_notify_on_delete = true,
  ordering_metric = "access",
  locked_first = false,
  ui = {
    mode = "floating",
    floating = {
      position = "middle-right",
      offset_x = 0,
      offset_y = 0,
      dash_char = "─",
      border = "none",
      label_padding = 1,
      minimal_menu = nil,
      max_rendered_buffers = nil,
    },
  },
})

local bento_api = require("bento.api")
bento_api.register_expand_key(";")
bento_api.register_last_buffer_key(";")
bento_api.register_collapse_key("<Esc>")
bento_api.register_prev_page_key("[")
bento_api.register_next_page_key("]")
bento_api.register_action("open", {
  key = "<CR>",
  action = bento_api.actions.open,
  hl = "DiagnosticVirtualTextHint",
})
bento_api.register_action("delete", {
  key = "<BS>",
  action = bento_api.actions.delete,
  hl = "DiagnosticVirtualTextError",
})
bento_api.register_action("vsplit", {
  key = "|",
  action = bento_api.actions.vsplit,
  hl = "DiagnosticVirtualTextInfo",
})
bento_api.register_action("split", {
  key = "_",
  action = bento_api.actions.split,
  hl = "DiagnosticVirtualTextInfo",
})
bento_api.register_action("lock", {
  key = "*",
  action = bento_api.actions.lock,
  hl = "DiagnosticVirtualTextWarn",
})
bento_api.set_default_action("open")

-- Folding for md/org
vim.pack.add({
  "https://github.com/chrisgrieser/nvim-origami",
})

require("origami").setup({})

-- Developer tools: plugin viewer, compile mode, database UI --------------

-- Dotfiles manager Chezmoi
vim.pack.add({ "https://github.com/dirichy/vimoi.nvim" })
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
    formatter = function(bufnr)
      local err
      local ran = require("conform").format({ bufnr = bufnr, async = false }, function(message)
        err = message
      end)
      return not ran or err == nil
    end,
    format_on_save = true,
  },
  -- diagnostics = { host = false },
  -- chezmoi_source_dir = "~/dotfiles",
  -- chezmoi_config_path = "~/.config/chezmoi/chezmoi.yaml",
})
vim.api.nvim_create_autocmd("FileType", {
  pattern = "gotmpl",
  callback = function(ev)
    local lsp = require("vimoi.lsp")
    local opts = { buffer = ev.buf }

    vim.keymap.set("n", "<leader>lh", lsp.hover, opts)
    vim.keymap.set("n", "gd", lsp.definition, opts)
    vim.keymap.set("n", "gD", lsp.declaration, opts)
    vim.keymap.set("n", "gt", lsp.type_definition, opts)
    vim.keymap.set("n", "gi", lsp.implementation, opts)
    vim.keymap.set("n", "gr", lsp.references, opts)
    vim.keymap.set("n", "<leader>lr", lsp.rename, opts)
    vim.keymap.set({ "n", "x" }, "<leader>la", lsp.code_action, opts)
    vim.keymap.set("n", "gO", lsp.document_symbol, opts)
    vim.keymap.set("i", "<C-s>", lsp.signature_help, opts)
  end,
})

vim.filetype.add({
  pattern = {
    [".*/chezmoi/.*%.tmpl"] = "gotmpl",
    [".*/dotfiles/.*%.tmpl"] = "gotmpl",
  },
})
