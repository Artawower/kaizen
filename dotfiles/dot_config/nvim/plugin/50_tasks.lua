local pack = require("kaizen.pack")

vim.api.nvim_create_user_command("LuaEval", function()
  vim.ui.input({ prompt = "Lua> " }, function(code)
    if not code or code == "" then
      return
    end

    local fn, err = load(code)
    if not fn then
      return vim.notify(err, vim.log.levels.ERROR)
    end

    local ok, result = pcall(fn)
    if not ok then
      return vim.notify(result, vim.log.levels.ERROR)
    end

    if result ~= nil then
      vim.print(result)
    end
  end)
end, {})

vim.api.nvim_create_user_command("Run", function(opts)
  require("kaizen.run").shell(opts.args)
end, {
  nargs = "+",
  complete = "shellcmd",
})

vim.api.nvim_create_user_command("Tasks", function()
  require("kaizen.run").tasks()
end, {})

vim.api.nvim_create_autocmd("PackChanged", {
  callback = function(ev)
    local name, kind = ev.data.spec.name, ev.data.kind
    if name == "sniprun" and (kind == "install" or kind == "update") then
      vim.system({ "bash", "./install.sh" }, { cwd = ev.data.path }):wait()
    end
  end,
})

pack.add("michaelb/sniprun")
require("sniprun").setup({
  selected_interpreters = { "Python3_fifo" },
  repl_enable = { "Python3_fifo" },
  display = { "VirtualText" },
  live_mode_toggle = "enable",
  live_display = { "VirtualText" },
  display_options = {
    virtual_text_clear_on_cursor_moved = false,
    notification_timeout = 5,
  },
})
