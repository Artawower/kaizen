local map = require("kaizen.keymap").map

vim.pack.add({
  {
    src = "https://github.com/eltonsst/postilla.nvim",
    data = {
      cmd = { "PostillaStart", "PostillaComment", "PostillaDone" },
      after = function()
        require("postilla").setup({
          context_lines = 5,
          keymap = nil,
          next_keymap = nil,
          previous_keymap = nil,
          marker = {
            style = "virtual_line",
          },
          comment_window = {
            layout = "bottom",
            height = 10,
            width = 80,
          },
        })
      end,
    },
  },
  {
    src = "https://github.com/milanglacier/minuet-ai.nvim",
    data = {
      event = { "DeferredUIEnter", "InsertEnter" },
      cmd = { "MinuetVirtualTextToggle" },
      after = function()
        require("minuet").setup({
          provider = "openai_fim_compatible",

          -- One request, short context: a 1.5B local model loops on long prompts.
          n_completions = 1,
          context_window = 4000,

          -- FIM providers have these filters disabled by default. Enable them so
          -- text already before/after the cursor is trimmed from the suggestion
          -- (this is what produces "keys()f._allergens.keys()" duplicates).
          before_cursor_filter_length = 2,
          after_cursor_filter_length = 15,

          virtualtext = {
            auto_trigger_ft = { "*" },
            keymap = {
              accept = "<C-y>",
              accept_line = "<C-/>",
              next = "<C-]>",
            },
          },

          provider_options = {
            openai_fim_compatible = {
              api_key = "TERM", -- Ollama needs no key, but the option must name a set env var
              name = "Ollama",
              end_point = "http://localhost:11434/v1/completions",
              model = "qwen2.5-coder:1.5b",
              optional = {
                max_tokens = 64, -- short ghost text; long output is where the model loops
                top_p = 0.9,
                temperature = 0.2,
                stop = { "\n\n" },
              },
            },
          },
        })
      end,
    },
  },
}, { load = require("lz.n").load })


map({ "x", "n" }, "<leader>rs", function()
  require("lz.n").trigger_load("postilla.nvim")
  vim.cmd.PostillaStart()
end, { desc = "Start AI review session" })

map({ "x", "n" }, "<leader>rc", function()
  require("lz.n").trigger_load("postilla.nvim")
  vim.cmd.PostillaComment()
end, { desc = "Comment to AI" })

map({ "x", "n" }, "<leader>rd", function()
  require("lz.n").trigger_load("postilla.nvim")
  vim.cmd.PostillaDone()
end, { desc = "Finish AI review" })


