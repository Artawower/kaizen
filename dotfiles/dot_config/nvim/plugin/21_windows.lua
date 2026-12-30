local pack = require("kaizen.pack")
local bind = require("kaizen.keymap")

local window = require("kaizen.window")

bind.map({ "n", "i", "x" }, { { "<D-w>", "<cmd>close<CR>", "Close pane" } })
bind.n({
  { "<leader>wq", "<cmd>close<CR>", "Close pane" },
  { "<leader>wv", "<cmd>vsplit<CR>", "Vertical split" },
  { "<leader>wh", "<cmd>split<CR>", "Horizontal split" },
  { "<C-w>h", "<C-w>h", "Window left" },
  { "<C-w>j", "<C-w>j", "Window down" },
  { "<C-w>k", "<C-w>k", "Window up" },
  { "<C-w>l", "<C-w>l", "Window right" },
  { "<leader>wr", "<C-w>r", "Rotate windows" },
  { "<leader>wf", function() require("snacks").zen.zoom() end, "Toggle window zoom" },
})

local function filter_windows(windows, rules)
  local current = vim.api.nvim_get_current_win()
  return vim.tbl_filter(function(win)
    local config = vim.api.nvim_win_get_config(win)
    local buf = vim.api.nvim_win_get_buf(win)
    return (rules.include_current_win or win ~= current)
        and not config.external
        and config.focusable
        and not vim.wo[win].previewwindow
        and vim.bo[buf].filetype ~= "snacks_picker_input"
        and (
          vim.bo[buf].filetype == "snacks_picker_list"
          or (
            config.relative == ""
            and (vim.bo[buf].buftype == "" or vim.bo[buf].filetype == "oil")
          )
        )
  end, windows)
end

local picker = {
  hint = "floating-big-letter",
  filter_rules = { include_current_win = false, autoselect_one = true },
  filter_func = filter_windows,
}

pack.add("s1n7ax/nvim-window-picker", {
  after = pack.setup("window-picker", picker),
}, { version = vim.version.range("2.*") })

bind.map({ "n", "i" }, { { "<D-.>", window.pick, "Pick window" } })
