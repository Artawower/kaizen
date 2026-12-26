local pack = require("kaizen.pack")

local function accept_with_signature(cmp)
  return cmp.accept({ callback = function() vim.schedule(cmp.show_signature) end })
end

pack.add("rafamadriz/friendly-snippets")
pack.add("saghen/blink.cmp", nil, { version = vim.version.range("2.*") })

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
    ["<CR>"] = { accept_with_signature, "fallback" },
    ["<Tab>"] = { accept_with_signature, "snippet_forward", "fallback" },
    ["<S-Tab>"] = { "snippet_backward", "fallback" },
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
