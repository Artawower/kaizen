vim.pack.add({
  { src = "https://github.com/folke/snacks.nvim" },
  {
    src = "https://github.com/cbochs/grapple.nvim",
    data = {
      cmd = "Grapple",
      after = function()
        require("grapple").setup({
          scope = "global",
          command = function(path)
            -- vim.cmd.<name>(arg) escapes arguments itself; fnameescape would add a literal backslash
            if vim.fn.isdirectory(path) == 1 then
              vim.cmd.Oil(path)
              return
            end

            vim.cmd.edit(path)
          end,
        })
      end,
    },
  },
}, { load = require("lz.n").load })

-- Rex answers the terminal-version query as "rex", which Snacks does not know, although Rex
-- supports the kitty graphics protocol (it answers the protocol query with OK).
if vim.env.TERM_PROGRAM == "rex" then
  vim.env.SNACKS_KITTY = "1"
end

-- Snacks cannot render video (ImageMagick + ffmpeg fail here), so videos open in the system player.
local image_formats = { "png", "jpg", "jpeg", "gif", "bmp", "webp", "tiff", "heic", "avif", "pdf", "icns" }
local video_extensions = { "mp4", "mov", "avi", "mkv", "webm" }

-- tuios passes kitty graphics through but does not answer the terminal queries Snacks relies on
-- (it identifies itself as "tuios"), so Snacks must be told to show images anyway.
-- TERM_PROGRAM is inherited from the outer terminal inside tuios; TUIOS_ENV marks its panes.
local inside_tuios = vim.env.TUIOS_ENV == "1"

local Snacks = require("snacks")
local map = require("kaizen.keymap").map

local function project_root()
  local root = vim.fs.root(vim.fn.getcwd(), { ".git", ".jj" })
  return root or require("project").get_project_root() or vim.fn.getcwd()
end

Snacks.setup({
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
  picker = {
    enabled = true,
    limit = 2000,
    limit_live = 2000,
    actions = {
      refresh = function(picker)
        picker:refresh()
      end,
    },
    sources = {
      grep = {
        filter = {
          transform = function(_, filter)
            local s, f = require("kaizen.grep").split_query(filter.search)
            if s and f then
              filter.search = vim.trim(s)
              filter.pattern = vim.trim(f)
            end
          end,
        },
        exclude = {
          "node_modules",
          "dist",
          "build",
          "coverage",
          ".next",
          ".nuxt",
          ".cache",
          ".turbo",
          "target",
        },
      },
      explorer = {
        layout = {
          preset = "sidebar",
          preview = "main",
        },
      },
    },
    layout = {
      preset = "ivy",
      hidden = { "preview" },
      preview = "main",
      layout = {
        height = 0.45,
      },
    },
    main = { current = true },
    win = {
      input = {
        keys = {
          ["<C-n>"] = { "list_down", mode = { "i", "n" } },
          ["<C-e>"] = { "list_up", mode = { "i", "n" } },
          ["<C-g>"] = { "list_top", mode = { "i", "n" } },
          ["<C-f>"] = { "toggle_live", mode = { "i", "n" } },
          ["<M-l>"] = { "toggle_live", mode = { "i", "n" } },
          ["<Tab>"] = { "toggle_preview", mode = { "i", "n" } },
          ["<F5>"] = { "refresh", mode = { "i", "n" } },
        },
      },
      list = {
        keys = {
          ["<C-n>"] = "list_down",
          ["<C-e>"] = "list_up",
          ["<C-g>"] = "list_top",
          ["<C-f>"] = "toggle_live",
          ["<M-l>"] = "toggle_live",
          ["<Tab>"] = "toggle_preview",
          ["<F5>"] = "refresh",
        },
      },
    },
  },
  image = {
    enabled = true,
    force = inside_tuios,
    formats = image_formats,
  },
})

require("kaizen.external_open").setup(video_extensions)

-- Dashboard
map("n", "<leader>od", function()
  Snacks.dashboard.open()
end, {
  desc = "Open dashboard",
})

-- Find

-- Files
map("n", "<leader>ff", function()
  local root = project_root()

  Snacks.picker.smart({
    cwd = root,

    filter = {
      cwd = root,
      filter = function(item)
        return not item.buf or vim.bo[item.buf].modified or vim.uv.fs_stat(item.file) ~= nil
      end,
    },
  })
end, {
  desc = "Find project files",
})

map("n", "<leader>fF", function()
  local root = project_root()

  Snacks.picker.files({
    cwd = root,
  })
end, {
  desc = "Find project files",
})

-- Grep
map({ "n", "x" }, "<leader>/", function()
  Snacks.picker.grep({
    cwd = project_root(),
    search = function(picker)
      return (picker.visual and picker.visual.text) or ""
    end,
  })
end, {
  desc = "Search project",
})

-- Undo history
map({ "n", "x" }, "<leader>vt", function()
  Snacks.picker.undo()
end, {
  desc = "Undo history with diff",
})

-- Buffers
map({ "n", "x" }, "<leader>bb", function()
  Snacks.picker.buffers()
end, {
  desc = "Switch buffer",
})

map("n", "<leader>fs", function()
  require("kaizen.snippets").pick()
end, { desc = "Find snippets" })

-- Recent project files
map("n", "<leader>fr", function()
  Snacks.picker.recent({
    filter = {
      cwd = project_root(),
    },
  })
end, {
  desc = "Recent project files",
})

-- Recent directories (zoxide); Enter opens the directory in Oil
map("n", "<leader>fz", function()
  Snacks.picker.zoxide({
    confirm = function(picker, item)
      picker:close()

      if item then
        vim.cmd.Oil(item.file)
      end
    end,
  })
end, {
  desc = "Recent directories (zoxide)",
})

map("n", "<leader>fZ", function()
  require("kaizen.zoxide").add_current_dir()
end, {
  desc = "Add directory to zoxide",
})

-- Source code of installed plugins, for reading how an API works
local plugins_dir = vim.fn.stdpath("data") .. "/site/pack/core/opt"

map("n", "<leader>fp", function()
  Snacks.picker.files({ cwd = plugins_dir })
end, {
  desc = "Plugin files",
})

map("n", "<leader>fP", function()
  Snacks.picker.grep({ cwd = plugins_dir })
end, {
  desc = "Grep plugins",
})

-- Recent files
map("n", "<leader>fR", function()
  Snacks.picker.recent()
end, {
  desc = "Recent files",
})

-- Resume
map("n", "<leader>'", function()
  Snacks.picker.resume()
end, {
  desc = "Resume latest search",
})

-- Find in buffer
map("n", "<D-f>", function()
  Snacks.picker.lines()
end, {
  desc = "Find in buffer",
})

-- Global word grep
map({ "n", "x" }, "<leader>*", function()
  Snacks.picker.grep_word({
    cwd = project_root(),
  })
end, {
  desc = "Grep word in project",
})

-- LSP pickers

-- References
map("n", "gr", function()
  Snacks.picker.lsp_references()
end, {
  desc = "Go to references",
})

-- Implementations
map("n", "gi", function()
  Snacks.picker.lsp_implementations()
end, {
  desc = "Go to implementation",
})

-- Type definitions
map("n", "gt", function()
  Snacks.picker.lsp_type_definitions()
end, {
  desc = "Go to type definition",
})

map("n", "<leader>ls", function()
  Snacks.picker.lsp_symbols()
end, {
  desc = "Document symbols",
})

map("n", "<leader>lS", function()
  Snacks.picker.lsp_workspace_symbols()
end, {
  desc = "Workspace symbols",
})

map("n", "<leader>ld", function()
  Snacks.picker.diagnostics_buffer()
end, {
  desc = "Diagnostics",
})

-- Definition split

map("n", "gD", function()
  require("kaizen.definition").open_right()
end, {
  desc = "Go to definition in right split",
})

-- File info

map("n", "<leader>fi", function()
  require("kaizen.file_info").show()
end, {
  desc = "File info",
})

-- Bookmarks (grapple.nvim)

local function bookmarks()
  return require("kaizen.bookmarks")
end

map({ "n", "x" }, { "<leader>bm", "<leader>ma" }, function()
  bookmarks().toggle()
end, {
  desc = "Toggle bookmark",
})

map({ "n", "x" }, { "<leader>bl", "<leader>mm" }, function()
  bookmarks().toggle_panel()
end, {
  desc = "Bookmarks",
})

map("n", "]m", function()
  bookmarks().cycle("next")
end, {
  desc = "Next bookmark",
})

map("n", "[m", function()
  bookmarks().cycle("prev")
end, {
  desc = "Previous bookmark",
})

map("n", "<leader>of", function()
  Snacks.explorer()
end, {
  desc = "Explorer",
})

map({ "n", "x" }, "<leader>oF", function()
  Snacks.explorer({ cwd = vim.fn.expand("%:p:h") ~= "" and vim.fn.expand("%:p:h") or vim.fn.getcwd() })
end, { desc = "Explorer" })

-- Scratch note
-- vim.keymap.set({ "n", "x" }, "<leader>L", function()
--   Snacks.scratch({
--     name = "quicknotes",
--   })
-- end, { desc = "Scratch note" })

map("n", "<leader>n", function()
  vim.ui.input({ prompt = "Note name: " }, function(name)
    if not name or name == "" then
      return
    end

    Snacks.scratch({
      name = name,
      ft = "markdown",
    })
  end)
end, { desc = "New note" })

map({ "n", "x" }, "<leader>N", function()
  Snacks.scratch.select()
end, { desc = "Scratch notes" })

-- Multiline Lua with highlighting and lua_ls; <CR> runs the buffer (or the selection)
-- and shows the result inline.
map("n", "<leader>ol", function()
  Snacks.scratch({ name = "Lua", ft = "lua" })
end, { desc = "Lua scratch" })

-- Help
map("n", "<leader>hc", function()
  Snacks.picker.commands()
end, {
  desc = "Commands",
})

map("n", "<leader>hh", function()
  Snacks.picker.help()
end, {
  desc = "Commands",
})
