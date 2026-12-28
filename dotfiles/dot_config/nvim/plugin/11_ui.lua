local pack = require("kaizen.pack")
local bind = require("kaizen.keymap")

vim.opt.messagesopt:append('maxheight:50')

require('vim._core.ui2').enable({
  enable = true,
  msg = {
    targets = 'cmd',
    dialog = {
      height = 0.5,
    },
    msg = {
      height = 0.5,
    },
    timeout = 4000,
    pager = {
      height = 3,
    },
  },
})

pack.add("nvim-tree/nvim-web-devicons")
pack.add("nvim-lualine/lualine.nvim")
require("lualine").setup({
  options = {
    icons_enabled = true,
    theme = "auto",

    component_separators = {
      left = "",
      right = "",
    },

    globalstatus = true,
    disabled_filetypes = {
      statusline = {
        "dashboard",
        "alpha",
        "starter",
      },
    },
  },

  sections = {
    lualine_a = {
      {
        "mode",
        fmt = function(mode)
          return mode:sub(1, 1)
        end,
      },
    },

    lualine_b = {
      "branch",
    },

    lualine_c = {
      {
        "filename",
        path = 1,
        symbols = {
          modified = " ●",
          readonly = " ",
          unnamed = "[No Name]",
          newfile = " [New]",
        },
      },
    },

    lualine_x = {
      {
        "diagnostics",
        sources = { "nvim_diagnostic" },
        symbols = {
          error = " ",
          warn = " ",
          info = " ",
          hint = "󰌵 ",
        },
      },
    },

    lualine_y = {
      "filetype",
    },

    lualine_z = {
      "location",
    },
  },

  inactive_sections = {
    lualine_a = {},
    lualine_b = {},
    lualine_c = {
      {
        "filename",
        path = 1,
      },
    },

    lualine_x = {},
    lualine_y = {},
    lualine_z = {
      "location",
    },
  },

  tabline = {},
  winbar = {},
  inactive_winbar = {},
  extensions = {},
})

pack.add("MunifTanjim/nui.nvim")
pack.add("folke/noice.nvim")
require("noice").setup({
  notify = {
    view = "mini",
  },
  views = {
    mini = {
      timeout = 2000,
      position = {
        row = -2,
        col = "100%",
      },
    },
  },
  lsp = {
    signature = {
      enabled = false,
    },
    override = {
      ["vim.lsp.util.convert_input_to_markdown_lines"] = true,
      ["vim.lsp.util.stylize_markdown"] = true,
      ["cmp.entry.get_documentation"] = true,
    },
  },

  presets = {
    bottom_search = true,
    command_palette = true,
    long_message_to_split = true,
    inc_rename = false,
    lsp_doc_border = false,
  },
})

bind.nx({
  { "<leader>oM", function() require("noice").cmd("snacks") end, "Search messages" },
  { "<leader>om", function() require("noice").cmd("history") end, "Message history" },
})
