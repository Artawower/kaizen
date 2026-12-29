local pack = require("kaizen.pack")
local bind = require("kaizen.keymap")
local Snacks = require("snacks")

local opened = {}
vim.api.nvim_create_autocmd({ "BufEnter", "BufDelete" }, {
  group = vim.api.nvim_create_augroup("KaizenBufferOrder", { clear = true }),
  callback = function(event)
    local buf = event.buf
    local index = vim.fn.index(opened, buf)
    if event.event == "BufDelete" then
      if index >= 0 then table.remove(opened, index + 1) end
    elseif index == -1 and vim.bo[buf].buflisted and vim.bo[buf].buftype == "" then
      opened[#opened + 1] = buf
    end
  end,
})

local function cycle(step)
  return function()
    if #opened == 0 then return end
    local index = vim.fn.index(opened, vim.api.nvim_get_current_buf())
    if index == -1 and step < 0 then index = 0 end
    vim.api.nvim_set_current_buf(opened[(index + step) % #opened + 1])
  end
end

bind.n({
  { "<M-[>", "<cmd>bprevious<CR>", "Previous buffer" },
  { "<M-]>", "<cmd>bnext<CR>", "Next buffer" },
  { "<leader>[", cycle(-1), "Previous buffer in opening order" },
  { "<leader>]", cycle(1), "Next buffer in opening order" },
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
