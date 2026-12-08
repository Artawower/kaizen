-- Show facts about the current file (paths, size, git remote, commit) and copy the chosen one.

local M = {}

local function system(cmd)
  local result = vim.fn.system(cmd)

  if vim.v.shell_error ~= 0 then
    return nil
  end

  return vim.trim(result)
end

--- Pick a fact about the current file with vim.ui.select; the value goes to the clipboard.
function M.show()
  local file = vim.api.nvim_buf_get_name(0)

  if file == "" then
    vim.notify("Buffer has no file")
    return
  end

  local absolute = vim.fn.fnamemodify(file, ":p")
  local name = vim.fn.fnamemodify(file, ":t")
  local dir = vim.fn.fnamemodify(file, ":p:h")
  local relative = vim.fn.fnamemodify(file, ":.")

  local root = system({ "git", "rev-parse", "--show-toplevel" })

  local project_relative = relative

  if root then
    project_relative =
        vim.fs.relpath(root, absolute) or relative
  end

  local remote = system({
    "git",
    "-C",
    dir,
    "remote",
    "get-url",
    "origin",
  })

  local commit = system({
    "git",
    "-C",
    dir,
    "rev-parse",
    "--short",
    "HEAD",
  })

  local stat = vim.uv.fs_stat(absolute)

  local items = {
    {
      label = "File name",
      value = name,
    },
    {
      label = "Project path",
      value = project_relative,
    },
    {
      label = "Relative path",
      value = relative,
    },
    {
      label = "Absolute path",
      value = absolute,
    },
    {
      label = "Directory",
      value = dir,
    },
    {
      label = "Filetype",
      value = vim.bo.filetype,
    },
    {
      label = "File size",
      value = stat and tostring(stat.size) or "?",
    },
    {
      label = "Line count",
      value = tostring(vim.api.nvim_buf_line_count(0)),
    },
  }

  if remote then
    table.insert(items, {
      label = "Git remote",
      value = remote,
    })
  end

  if commit then
    table.insert(items, {
      label = "Commit",
      value = commit,
    })
  end

  vim.ui.select(items, {
    prompt = "File info",
    format_item = function(item)
      return string.format(
        "%-16s %s",
        item.label .. ":",
        item.value
      )
    end,
  }, function(item)
    if not item then
      return
    end

    vim.fn.setreg("+", item.value)

    vim.notify(item.label .. " copied")
  end)
end

return M
