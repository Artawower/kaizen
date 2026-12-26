-- Version control: blame, jj (Jujutsu), change hunks, diff viewer, GitHub review.
-- Each section declares its plugin next to the keys that use it. Logic that is more than a
-- few lines lives in lua/kaizen/ (hunks).

local map = require("kaizen.keymap").map
local hunks = require("kaizen.hunks")

-- Blame (blamer.nvim) --------------------------------------------------------

vim.g.blamer_enabled = true

vim.pack.add({
  {
    src = "https://github.com/z4p5a9/blamer.nvim",
    data = {
      cmd = { "BlamerToggle", "BlamerEnable", "BlamerDisable" },
      event = { "CursorMoved", "CursorMovedI" },
      after = function()
        if vim.g.blamer_enabled then
          vim.fn["blamer#BufferEnter"]()
          vim.fn["blamer#Refresh"]()
        end
      end,
    },
  },
}, { load = require("lz.n").load })

map("n", "<leader>vB", function()
  local initialized = vim.g.blamer_is_initialized == 1
  require("lz.n").trigger_load("blamer.nvim")
  if initialized then
    vim.cmd.BlamerToggle()
  end
end, {
  desc = "Toggle inline Git blame",
})

-- jj / Jujutsu (jj.nvim, jj-diffconflicts) -----------------------------------

vim.pack.add({
  {
    -- jj (Jujutsu) in Neovim: log, commit, annotate, changed-files picker, `:J ...`.
    src = "https://github.com/NicolasGB/jj.nvim",
    data = {
      cmd = { "J", "Jdiff", "Jhdiff" },
      after = function()
        require("jj").setup({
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
        })
      end,
    },
  },
  -- Resolve jj conflicts in a diff view (`:JJDiffConflicts`).
  { src = "https://github.com/rafikdraoui/jj-diffconflicts" },
}, { load = require("lz.n").load })

local function jj()
  require("lz.n").trigger_load("jj.nvim")
  return require("jj")
end

map("n", { "<leader>vl", "<leader>vh" }, function()
  jj()
  require("jj.cmd").log()
end, { desc = "JJ log" })

map("n", "<leader>vm", function()
  jj()
  require("jj.cmd").commit()
end, { desc = "JJ commit" })

map("n", "<leader>vc", function()
  jj()
  require("jj.picker").status()
end, { desc = "JJ changed files" })

map("n", "<leader>vb", function()
  jj()
  require("jj.annotate").file()
end, { desc = "JJ annotate" })

-- Change hunks (mini.diff) ---------------------------------------------------

vim.pack.add({
  {
    src = "https://github.com/nvim-mini/mini.diff",
    data = {
      event = { "BufReadPost", "BufNewFile" },
      after = function()
        require("mini.diff").setup({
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
        })
      end,
    },
  },
}, { load = require("lz.n").load })

vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
  callback = function(args)
    hunks.enable(args.buf)
  end,
})

map("n", "]g", function()
  hunks.goto_hunk("next")
end, {
  desc = "Next git hunk",
})

map("n", "[g", function()
  hunks.goto_hunk("prev")
end, {
  desc = "Previous git hunk",
})

map("n", "<leader>gp", hunks.toggle_overlay, {
  desc = "Toggle git diff",
})

map("n", "<leader>gr", hunks.reset_under_cursor, {
  desc = "Reset git hunk",
})

-- Diff viewer (diffbandit.nvim): side-by-side diffs, `:DiffBanditGit` ----------

vim.pack.add({
  {
    src = "https://github.com/CoreyKaylor/diffbandit.nvim",
    data = {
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
      after = function()
        require("diffbandit").setup({
          ui = {
            theme = {
              highlights = {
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
              },
            },
          },
        })
      end,
    },
  },
}, { load = require("lz.n").load })

-- GitHub review (octo.nvim) --------------------------------------------------

vim.pack.add({
  "https://github.com/nvim-lua/plenary.nvim",
  "https://github.com/pwntester/octo.nvim",
})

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

vim.pack.add({
  "https://github.com/martindur/zdiff.nvim",
})


vim.keymap.set({ "n", "x" }, "<leader>vD", function()
  Snacks.picker.git_diff({ layout = { preset = "ivy", layout = { height = 0.2 } } })
end)

vim.keymap.set({ "n", "x" }, "<leader>vf", function()
  Snacks.picker.git_log_file({ layout = { preset = "ivy", layout = { height = 0.2 } } })
end)

-- Time-machine
vim.pack.add({ "https://github.com/y3owk1n/time-machine.nvim" })

require("time-machine").setup({

})
