local bind = require("kaizen.keymap")
local Snacks = require("snacks")

local function project_root()
  local root = vim.fs.root(vim.fn.getcwd(), { ".git", ".jj" })
  return root or require("project").get_project_root() or vim.fn.getcwd()
end

local function find_files()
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
end

local function search_project()
  Snacks.picker.grep({
    cwd = project_root(),
    search = function(picker)
      return (picker.visual and picker.visual.text) or ""
    end,
  })
end

local function recent_directories()
  Snacks.picker.zoxide({
    confirm = function(picker, item)
      picker:close()

      if item then
        vim.cmd.Oil(item.file)
      end
    end,
  })
end

local plugins_dir = vim.fn.stdpath("data") .. "/site/pack/core/opt"

bind.n({
  { "<leader>ff", find_files, "Find project files" },
  { "<leader>fF", function() Snacks.picker.files({ cwd = project_root() }) end, "Find project files" },
  { "<leader>fs", require("kaizen.snippets").pick, "Find snippets" },
  { "<leader>fr", function() Snacks.picker.recent({ filter = { cwd = project_root() } }) end, "Recent project files" },
  { "<leader>fR", function() Snacks.picker.recent() end, "Recent files" },
  { "<leader>fz", recent_directories, "Recent directories (zoxide)" },
  { "<leader>fZ", require("kaizen.zoxide").add_current_dir, "Add directory to zoxide" },
  { "<leader>fp", function() Snacks.picker.files({ cwd = plugins_dir }) end, "Plugin files" },
  { "<leader>fP", function() Snacks.picker.grep({ cwd = plugins_dir }) end, "Grep plugins" },
  { "<leader>'", function() Snacks.picker.resume() end, "Resume latest search" },
  { "<D-f>", function() Snacks.picker.lines() end, "Find in buffer" },
  { "<leader>hc", function() Snacks.picker.commands() end, "Commands" },
  { "<leader>hh", function() Snacks.picker.help() end, "Help" },
})
bind.nx({
  { "<leader>/", search_project, "Search project" },
  { "<leader>*", function() Snacks.picker.grep_word({ cwd = project_root() }) end, "Grep word in project" },
})
