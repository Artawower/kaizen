local pack = require("kaizen.pack")
local bind = require("kaizen.keymap")

pack.add("folke/snacks.nvim")

if vim.env.TERM_PROGRAM == "rex" then
  vim.env.SNACKS_KITTY = "1"
end

local image_formats = { "png", "jpg", "jpeg", "gif", "bmp", "webp", "tiff", "heic", "avif", "pdf", "icns" }
local inside_tuios = vim.env.TUIOS_ENV == "1"

local picker_keys = {
  ["<C-n>"] = "list_down",
  ["<C-e>"] = "list_up",
  ["<C-g>"] = "list_top",
  ["<C-f>"] = "toggle_live",
  ["<M-l>"] = "toggle_live",
  ["<Tab>"] = "toggle_preview",
  ["<F5>"] = "refresh",
}

local function filter_grep(_, filter)
  local search, pattern = require("kaizen.grep").split_query(filter.search)
  if pattern then
    filter.search = vim.trim(search)
    filter.pattern = vim.trim(pattern)
  end
end

local picker = {
  enabled = true,
  limit = 2000,
  limit_live = 2000,
  actions = { refresh = function(p) p:refresh() end },
  sources = {
    grep = {
      filter = { transform = filter_grep },
      exclude = { "node_modules", "dist", "build", "coverage", ".next", ".nuxt", ".cache", ".turbo", "target" },
    },
    explorer = { layout = { preset = "sidebar", preview = "main" } },
  },
  layout = { preset = "ivy", hidden = { "preview" }, preview = "main", layout = { height = 0.35 } },
  main = { current = true },
  win = {
    input = {
      keys = vim.tbl_map(function(action) return { action, mode = { "i", "n" } } end, picker_keys),
    },
    list = { keys = picker_keys },
  },
}

local snacks = require("snacks")
snacks.setup({
  statuscolumn = {
    enabled = false,
  },
  scratch = {
    enabled = false,
    ft = "markdown",
    win = {
      width = 0.95,
      height = 0.95,
      border = "rounded",
    },
  },
  winbar = {
    enabled = false,
  },
  dashboard = {
    enabled = true,
    preset = {
      header = table.concat({
        "  ███╗   ██╗██╗   ██╗██╗███╗   ███╗",
        "  ████╗  ██║██║   ██║██║████╗ ████║",
        "  ██╔██╗ ██║██║   ██║██║██╔████╔██║",
        "  ██║╚██╗██║╚██╗ ██╔╝██║██║╚██╔╝██║",
        "  ██║ ╚████║ ╚████╔╝ ██║██║ ╚═╝ ██║",
        "  ╚═╝  ╚═══╝  ╚═══╝  ╚═╝╚═╝     ╚═╝",
      }, "\n"),
      keys = {
        { icon = "", key = "f", desc = "files", action = ":lua Snacks.dashboard.pick('files')" },
        { icon = "", key = "g", desc = "grep", action = ":lua Snacks.dashboard.pick('live_grep')" },
        { icon = "", key = "r", desc = "recent", action = ":lua Snacks.dashboard.pick('oldfiles')" },
        { icon = "", key = "c", desc = "config", action = ":lua Snacks.dashboard.pick('files', {cwd = vim.fn.stdpath('config')})" },
        { icon = "󰅚", key = "q", desc = "quit", action = ":qa" },
      },
    },
    sections = {
      { section = "header", padding = 1 },
      { section = "keys",   gap = 1,    padding = 1 },
    },
  },
  picker = picker,
  image = {
    enabled = true,
    force = inside_tuios,
    formats = image_formats,
  },
})

bind.n({ { "<leader>od", function() snacks.dashboard.open() end, "Open dashboard" } })
