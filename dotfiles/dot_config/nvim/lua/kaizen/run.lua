-- Run shell commands and project tasks, collecting their errors into the quickfix list
-- (shown through Trouble).

local M = {}

local run_errorformat = table.concat({
  "%f:%l:%c: %m",
  "%f:%l: %m",
  "%f(%l\\,%c): %m",
  "%E✘ [ERROR] %m",
  "%W▲ [WARNING] %m",
  "%C%*\\s%f:%l:%c:",
  "%-C%.%#",
  "%-G%.%#",
}, ",")

local function run_command(command, title, cwd, efm)
  vim.system(command, {
    cwd = cwd,
    text = true,
    env = { NO_COLOR = "1", FORCE_COLOR = "0" },
  }, vim.schedule_wrap(function(result)
    local output = (result.stdout or "") .. "\n" .. (result.stderr or "")
    output = output:gsub("\27%[[0-9;]*[ -/]*[@-~]", "")
    output = output:gsub("\r\n", "\n"):gsub("\r", "\n")

    local parsed = vim.fn.getqflist({
      lines = vim.split(output, "\n"),
      efm = efm,
    }).items

    local items = vim.tbl_filter(function(item)
      return item.valid == 1 and item.bufnr > 0 and item.lnum > 0
    end, parsed)

    vim.fn.setqflist({}, "r", {
      title = title,
      items = items,
    })

    if #items == 0 then
      vim.cmd("Trouble qflist close")
      vim.notify(
        result.code == 0 and "Command completed without errors"
        or "Command failed (exit " .. result.code .. "), no recognized errors"
      )
      return
    end

    vim.cmd("Trouble qflist open")
  end))
end

local function errorformat()
  return run_errorformat .. "," .. vim.bo.errorformat
end

--- :Run <shell command>
function M.shell(command_line)
  run_command(
    { vim.o.shell, vim.o.shellcmdflag, command_line },
    command_line,
    vim.fn.getcwd(),
    errorformat()
  )
end

local function task_items(stdout)
  local ok, data = pcall(vim.json.decode, stdout)
  if not ok or type(data) ~= "table" or not vim.islist(data.tasks) then
    return nil
  end

  local items = {}
  for i, task in ipairs(data.tasks) do
    if type(task) ~= "table" or type(task.source) ~= "string" or type(task.name) ~= "string" then
      return nil
    end
    items[i] = { text = task.source .. ":" .. task.name }
  end
  return items
end

--- :Tasks - pick one of the project's `runner` tasks and run it.
function M.tasks()
  local cwd = vim.fn.getcwd()
  local efm = errorformat()

  vim.system({ "runner", "list", "--json", "--schema-version", "1" }, {
    cwd = cwd,
    text = true,
  }, vim.schedule_wrap(function(result)
    if result.code ~= 0 then
      vim.notify(result.stderr or "Task discovery failed", vim.log.levels.ERROR)
      return
    end

    local items = task_items(result.stdout)
    if not items then
      vim.notify("Invalid task list", vim.log.levels.ERROR)
      return
    end

    if #items == 0 then
      vim.notify("No project tasks found")
      return
    end

    require("snacks").picker.pick({
      title = "Project tasks",
      format = "text",
      items = items,
      confirm = function(picker, item)
        picker:close()

        if not item then
          return
        end

        run_command({ "run", "-q", item.text }, "run " .. item.text, cwd, efm)
      end,
    })
  end))
end

return M
