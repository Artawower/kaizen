local pack = require("kaizen.pack")
local bind = require("kaizen.keymap")

local function close_review_buffers()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_valid(buf) then
      local name = vim.api.nvim_buf_get_name(buf)

      if name:match("^guh://") then
        pcall(vim.api.nvim_buf_delete, buf, { force = true })
      end
    end
  end
end

pack.add("DrKJeff16/project.nvim")
pack.add("rmagatti/auto-session")
require("auto-session").setup({
  cwd_change_handling = true,
  pre_save_cmds = { close_review_buffers },
})

require("project").setup({
  patterns = {
    ".git",
    ".jj",
    "go.mod",
    "Cargo.toml",
    "package.json",
    "pyproject.toml",
  },
  lsp = {
    enabled = true,
  },
  scope_chdir = "global",
  silent_chdir = true,
  snacks = {
    enabled = true,
    opts = {
      sort = "newest",
      hidden = false,
      title = "Projects",
      layout = "ivy",
      show = "names",
    },
  },
})

bind.n({
  { "<leader>pp", function() require("project.extensions.snacks").pick() end, "Projects" },
})
