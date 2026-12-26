local pack = require("kaizen.pack")
local bind = require("kaizen.keymap")

local context = require("kaizen.context")

bind.nx({ { "<leader>ac", context.copy, "Copy code with context" } })
bind.x({ { "N", context.copy, "Copy selection with context" } })

local postilla = {
  context_lines = 5,
  marker = { style = "virtual_line" },
  comment_window = { layout = "bottom", height = 10, width = 80 },
}
local commands = {
  PostillaStart = { "<leader>rs", "Start AI review session" },
  PostillaComment = { "<leader>rc", "Comment to AI" },
  PostillaDone = { "<leader>rd", "Finish AI review" },
}
pack.add("eltonsst/postilla.nvim", {
  cmd = vim.tbl_keys(commands),
  after = pack.setup("postilla", postilla),
})
bind.commands({ "n", "x" }, commands)

local minuet = {
  provider = "openai_fim_compatible",

  n_completions = 1,
  context_window = 4000,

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
      api_key = "TERM",
      name = "Ollama",
      end_point = "http://localhost:11434/v1/completions",
      model = "qwen2.5-coder:1.5b",
      optional = {
        max_tokens = 64,
        top_p = 0.9,
        temperature = 0.2,
        stop = { "\n\n" },
      },
    },
  },
}
pack.add("milanglacier/minuet-ai.nvim", {
  event = { "DeferredUIEnter", "InsertEnter" },
  cmd = "MinuetVirtualTextToggle",
  after = pack.setup("minuet", minuet),
})
