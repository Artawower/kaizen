local pack = require("kaizen.pack")
local bind = require("kaizen.keymap")
local Snacks = require("snacks")

local function new_note()
  vim.ui.input({ prompt = "Note name: " }, function(name)
    if not name or name == "" then
      return
    end

    Snacks.scratch({
      name = name,
      ft = "markdown",
    })
  end)
end

bind.n({
  { "<leader>n", new_note, "New note" },
  { "<leader>ol", function() Snacks.scratch({ name = "Lua", ft = "lua" }) end, "Lua scratch" },
})
bind.nx({ { "<leader>N", function() Snacks.scratch.select() end, "Scratch notes" } })

pack.add("MeanderingProgrammer/render-markdown.nvim", {
  ft = "markdown",
  cmd = "RenderMarkdown",
  after = pack.setup("render-markdown", { code = { sign = false } }),
})

local function setup_org()
  require("orgmode").setup({
    mappings = {
      org = {
        org_open_at_point = "<CR>",
      },
    },
  })

  vim.lsp.enable("org")

  local bufnr = vim.api.nvim_get_current_buf()
  if vim.bo[bufnr].filetype == "org" then
    vim.b[bufnr].did_ftplugin = nil
    vim.api.nvim_buf_call(bufnr, function()
      vim.cmd.runtime({ "ftplugin/org.lua", bang = true })
    end)

    local filename = vim.api.nvim_buf_get_name(bufnr)
    if filename ~= "" then
      pcall(function()
        require("orgmode"):reload(filename)
      end)
    end
  end
end

pack.add("nvim-orgmode/orgmode", {
  ft = { "org", "org_archive" },
  cmd = { "Org", "OrgExport" },
  event = { { event = { "BufReadPre", "BufNewFile" }, pattern = { "*.org", "*.org_archive" } } },
  after = setup_org,
})

vim.api.nvim_create_autocmd("FileType", {
  pattern = "org",
  callback = function(args)
    vim.schedule(function()
      if not vim.api.nvim_buf_is_valid(args.buf) then
        return
      end
      vim.bo[args.buf].indentexpr = ""
      vim.bo[args.buf].autoindent = false
      vim.bo[args.buf].smartindent = false
      vim.bo[args.buf].cindent = false
    end)
  end,
})

pack.add("chipsenkbeil/org-roam.nvim", {
  cmd = { "RoamSave", "RoamSelect", "RoamQuickSwitch" },
  before = function() require("lz.n").trigger_load("orgmode") end,
  after = pack.setup("org-roam", { directory = "~/org-roam", bindings = {} }),
})

local roam = require("kaizen.roam")
bind.n({
  { "<leader>rf", roam.find, "Find roam node" },
  { "<leader>ri", roam.insert, "Insert roam node" },
})

local vault = vim.fn.expand("~/Documents/Obsidian Vault")
local obsidian = {
  workspaces = { { name = "personal", path = vault } },
  picker = { name = "snacks.picker" },
}
pack.add("obsidian-nvim/obsidian.nvim", {
  ft = { "markdown" },
  cmd = {
    "Obsidian",
    "ObsidianOpen",
    "ObsidianNew",
    "ObsidianQuickSwitch",
    "ObsidianFollowLink",
    "ObsidianBacklinks",
    "ObsidianToday",
    "ObsidianYesterday",
    "ObsidianTomorrow",
    "ObsidianSearch",
  },
  event = { { event = { "BufReadPre", "BufNewFile" }, pattern = { vault .. "/*.md" } } },
  after = pack.setup("obsidian", obsidian),
}, { version = vim.version.range("*") })
