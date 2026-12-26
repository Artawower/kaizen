local pack = require("kaizen.pack")
local bind = require("kaizen.keymap")
local Snacks = require("snacks")

vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter", "CursorHold" }, {
  group = vim.api.nvim_create_augroup("AutoReloadExternalFiles", { clear = true }),
  callback = function()
    if vim.fn.getcmdwintype() == "" then
      vim.cmd.checktime()
    end
  end,
})

local function autosave()
  local buf = vim.api.nvim_get_current_buf()

  if vim.bo[buf].buftype ~= "" then
    return
  end

  if not vim.bo[buf].modifiable or vim.bo[buf].readonly then
    return
  end

  local name = vim.api.nvim_buf_get_name(buf)

  if name == "" or vim.fn.filereadable(name) == 0 then
    return
  end

  vim.cmd.update()
end

vim.api.nvim_create_autocmd({
  "InsertLeave",
  "BufLeave",
  "FocusLost",
}, {
  callback = autosave,
})

bind.map({ "n", "i", "x" }, { { "<D-s>", "<cmd>write<CR>", "Save" } })

local image_patterns = { "*.png", "*.jpg", "*.jpeg", "*.gif", "*.webp", "*.avif" }
pack.add("3rd/image.nvim", {
  cmd = "ImageReport",
  event = { { event = "BufReadPre", pattern = image_patterns } },
  after = pack.setup("image", { backend = "kitty", hijack_file_patterns = image_patterns }),
})

local video_extensions = { "mp4", "mov", "avi", "mkv", "webm" }
require("kaizen.external_open").setup(video_extensions)

local function oil_sort_keymaps()
  local sorts = {
    ["<leader>sd"] = { desc = "Sort by mtime", sort = { { "mtime", "desc" }, { "name", "asc" } } },
    ["<leader>sn"] = { desc = "Sort by name", sort = { { "type", "asc" }, { "name", "asc" } } },
  }

  local keymaps = {
    ["<C-l>"] = false,
    ["gr"] = "actions.refresh",
  }

  for lhs, item in pairs(sorts) do
    local keymap = {
      desc = item.desc,
      callback = function()
        require("oil").set_sort(item.sort)
      end,
    }
    for _, key in ipairs(bind.aliases(lhs)) do
      keymaps[key] = keymap
    end
  end
  return keymaps
end

pack.add("stevearc/oil.nvim", {
  cmd = "Oil",
  after = pack.setup("oil", {
    view_options = { show_hidden = true },
    keymaps = oil_sort_keymaps(),
  }),
}, { confirm = false })

local function open_right()
  vim.api.nvim_set_current_win(require("kaizen.window").right_split())
  vim.cmd.Oil()
end

local function explore_current_directory()
  local dir = vim.fn.expand("%:p:h")
  Snacks.explorer({ cwd = dir ~= "" and dir or vim.fn.getcwd() })
end

bind.n({
  { "<leader>.", "<cmd>Oil<CR>", "Open parent directory" },
  { "<leader>>", open_right, "Oil in right split" },
  { "<leader>op", function() end, "Open Tree" },
  { "<leader>of", function() Snacks.explorer() end, "Explorer" },
  { "<leader>fi", require("kaizen.file_info").show, "File info" },
})
bind.nx({ { "<leader>oF", explore_current_directory, "Explorer" } })
