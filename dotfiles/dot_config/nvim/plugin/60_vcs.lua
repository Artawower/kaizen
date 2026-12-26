local pack = require("kaizen.pack")
local bind = require("kaizen.keymap")
local Snacks = require("snacks")

local hunks = require("kaizen.hunks")

vim.g.blamer_enabled = true
pack.add("z4p5a9/blamer.nvim", {
  cmd = { "BlamerToggle", "BlamerEnable", "BlamerDisable" },
  event = { "CursorMoved", "CursorMovedI" },
  after = function()
    if vim.g.blamer_enabled then
      vim.fn["blamer#BufferEnter"]()
      vim.fn["blamer#Refresh"]()
    end
  end,
})

local function toggle_blame()
  local initialized = vim.g.blamer_is_initialized == 1
  require("lz.n").trigger_load("blamer.nvim")
  if initialized then
    vim.cmd.BlamerToggle()
  end
end
bind.n({ { "<leader>vB", toggle_blame, "Toggle inline Git blame" } })

local jj = {
  picker = {
    snacks = {
      auto_close = false,
      jump = {
        close = false,
      },
      layout = {
        preset = "sidebar",
        preview = "main",
        layout = {
          position = "left",
          width = 35,
        },
      },
    },
  },
}
pack.add("NicolasGB/jj.nvim", {
  cmd = { "J", "Jdiff", "Jhdiff" },
  after = pack.setup("jj", jj),
})
pack.add("rafikdraoui/jj-diffconflicts")

local function jj_action(module, action)
  return function()
    require("lz.n").trigger_load("jj.nvim")
    require(module)[action]()
  end
end

bind.n({
  { { "<leader>vl", "<leader>vh" }, jj_action("jj.cmd", "log"), "JJ log" },
  { "<leader>vm", jj_action("jj.cmd", "commit"), "JJ commit" },
  { "<leader>vc", jj_action("jj.picker", "status"), "JJ changed files" },
  { "<leader>vb", jj_action("jj.annotate", "file"), "JJ annotate" },
})

local diff = {
  view = {
    style = "sign",
    signs = {
      add = "┃",
      change = "┃",
      delete = "▁",
    },
  },
  mappings = {
    apply = "",
    reset = "",
    textobject = "gh",
    goto_first = "",
    goto_prev = "",
    goto_next = "",
    goto_last = "",
  },
}
pack.add("nvim-mini/mini.diff", {
  event = { "BufReadPost", "BufNewFile" },
  after = pack.setup("mini.diff", diff),
})

vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
  callback = function(args)
    hunks.enable(args.buf)
  end,
})

bind.n({
  { "]g", function() hunks.goto_hunk("next") end, "Next git hunk" },
  { "[g", function() hunks.goto_hunk("prev") end, "Previous git hunk" },
  { "<leader>gp", hunks.toggle_overlay, "Toggle git diff" },
  { "<leader>gr", hunks.reset_under_cursor, "Reset git hunk" },
})

local highlights = {
  DiffBanditContext = { bg = "NONE" },
  DiffBanditSignColumn = { bg = "NONE" },
  DiffBanditSplit = { link = "WinSeparator" },
  DiffBanditStatus = { link = "StatusLine" },
  DiffBanditStatusLine = { link = "StatusLine" },
  DiffBanditStatusAccent = { link = "Identifier" },
  DiffBanditStatusMuted = { link = "StatusLineNC" },
  DiffBanditGap = { link = "Comment" },
  DiffBanditPlaceholder = { link = "Comment" },
  DiffBanditEmptyNotice = { link = "Comment" },
  DiffBanditConnectorContext = { link = "Comment" },
  DiffBanditOverviewContext = { bg = "NONE", fg = "NONE" },
}
pack.add("CoreyKaylor/diffbandit.nvim", {
  cmd = {
    "DiffBandit",
    "DiffBanditBuffers",
    "DiffBanditGit",
    "DiffBanditGitCurrent",
    "DiffBanditCommitPanel",
    "DiffBanditGitMenu",
    "DiffBanditGitLog",
    "DiffBanditGitCommit",
    "DiffBanditGitCompare",
    "DiffBanditGitCheckout",
    "DiffBanditMerge",
    "DiffBanditFolderDiff",
  },
  after = pack.setup("diffbandit", { ui = { theme = { highlights = highlights } } }),
})

pack.add("pwntester/octo.nvim")
require("octo").setup({
  picker = "snacks",

  file_panel = {
    size = 14,
    icons = true,
  },

  reviews = {
    auto_show_threads = true,
    focus = "right",
    show_virtual_text = true,
  },

  mappings = {
    file_panel = {
      toggle_viewed = {
        lhs = "<Tab>",
        desc = "toggle viewed",
      },
    },
  },
})

pack.add("martindur/zdiff.nvim")
pack.add("y3owk1n/time-machine.nvim")
require("time-machine").setup({})

local function history_layout()
  return { layout = { preset = "ivy", layout = { height = 0.2 } } }
end

bind.nx({
  { "<leader>vD", function() Snacks.picker.git_diff(history_layout()) end, "Git diff" },
  { "<leader>vf", function() Snacks.picker.git_log_file(history_layout()) end, "File history" },
  { "<leader>vt", function() Snacks.picker.undo() end, "Undo history with diff" },
})
