local pack = require("kaizen.pack")
local bind = require("kaizen.keymap")
local Snacks = require("snacks")

bind.n({
  { { "<M-[>", "<leader>[" }, "<cmd>bprevious<CR>", "Previous buffer" },
  { { "<M-]>", "<leader>]" }, "<cmd>bnext<CR>", "Next buffer" },
  { { "<leader>q", "<leader>x" }, "<cmd>bdelete<CR>", "Close buffer" },
  { "<leader>Q", "<cmd>qa<CR>", "Quit all" },
})
bind.nx({ { "<leader>bb", function() Snacks.picker.buffers() end, "Switch buffer" } })

pack.add("chrisgrieser/nvim-early-retirement", {
  event = "DeferredUIEnter",
  after = pack.setup("early-retirement", {
    retirementAgeMins = 30,
    minimumBufferNum = 5,
    ignoreUnsavedChangesBufs = true,
    ignoreVisibleBufs = true,
    ignoreSpecialBuftypes = true,
    notificationOnAutoClose = false,
  }),
})

pack.add("serhez/bento.nvim", nil, { version = "feat/v2" })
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
local function action(name, key, highlight)
  bento_api.register_action(name, { key = key, action = bento_api.actions[name], hl = highlight })
end

action("open", "<CR>", "DiagnosticVirtualTextHint")
action("delete", "<BS>", "DiagnosticVirtualTextError")
action("vsplit", "|", "DiagnosticVirtualTextInfo")
action("split", "_", "DiagnosticVirtualTextInfo")
action("lock", "*", "DiagnosticVirtualTextWarn")
bento_api.set_default_action("open")
