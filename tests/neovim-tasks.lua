local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.runtimepath:prepend(root .. "/dotfiles/dot_config/nvim")
vim.pack.add = function() end
package.loaded.sniprun = { setup = function() end }
dofile(root .. "/dotfiles/dot_config/nvim/plugin/50_tasks.lua")

local command, cwd, complete, trouble, message, picker
vim.system = function(args, opts, callback)
  command, cwd, complete = args, opts.cwd, callback
end
vim.api.nvim_create_user_command("Trouble", function(opts) trouble = opts.args end, { nargs = "+" })
vim.notify = function(text) message = text end
package.loaded.snacks = { picker = { pick = function(opts) picker = opts end } }

vim.cmd("Run npm run build")
assert(vim.deep_equal(command, { vim.o.shell, vim.o.shellcmdflag, "npm run build" }))
assert(cwd == vim.fn.getcwd() and not trouble)
complete({ code = 1, stderr = table.concat({
  "\27[31msrc/source.ts(2,7): error TS2322: Type mismatch\27[0m",
  "✘ [ERROR] TS2339: Missing property",
  "    src/source.ts:4:5:",
  "      4 │ value.missing",
  "▲ [WARNING] NG8113: Unused import",
  "    src/template.html:1:2:",
}, "\r\n") })
assert(vim.wait(1000, function() return trouble == "qflist open" end))
local list = vim.fn.getqflist({ title = 1, items = 1 })
assert(list.title == "npm run build" and #list.items == 3, vim.inspect(list))
for i, expected in ipairs({ { 2, 7, "TS2322" }, { 4, 5, "TS2339" }, { 1, 2, "NG8113" } }) do
  local item = list.items[i]
  assert(item.lnum == expected[1] and item.col == expected[2] and item.text:find(expected[3]))
end
assert(list.items[3].type == "W" and vim.api.nvim_buf_get_name(list.items[3].bufnr):match("template.html$"))

vim.cmd.Tasks()
assert(vim.deep_equal(command, { "runner", "list", "--json", "--schema-version", "1" }))
complete({ code = 0, stdout = vim.json.encode({
  schema_version = 1,
  tasks = {
    { source = "package.json", name = "build" },
    { source = "make", name = "build" },
    { source = "package.json", name = "check types" },
  },
}) })
assert(vim.wait(1000, function() return picker end))
local window = { close = function() end }
picker.confirm(window, nil)
assert(command[1] == "runner")
for i, target in ipairs({ "package.json:build", "make:build", "package.json:check types" }) do
  assert(picker.items[i].text == target)
  picker.confirm(window, picker.items[i])
  assert(vim.deep_equal(command, { "run", "-q", target }))
  complete({ code = 0 })
  assert(vim.wait(1000, function() return vim.fn.getqflist({ title = 1 }).title == "run " .. target end))
end
assert(vim.wait(1000, function() return trouble == "qflist close" end))
assert(#vim.fn.getqflist() == 0 and message:find("without errors"))
picker = nil
for stdout, expected in pairs({
  ['{"tasks":[]}'] = "No project tasks found",
  ["not JSON"] = "Invalid task list",
  ['{"tasks":[{"name":"build"}]}'] = "Invalid task list",
}) do
  message = nil
  vim.cmd.Tasks()
  complete({ code = 0, stdout = stdout })
  assert(vim.wait(1000, function() return message == expected end) and not picker)
end
vim.cmd("Run fail")
complete({ code = 42, stderr = "unknown error" })
assert(vim.wait(1000, function() return message:find("exit 42") end))
print("PASS: async shell and task selection, compiler locations, quickfix and Trouble")
