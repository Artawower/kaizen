local pack = require("kaizen.pack")
local bind = require("kaizen.keymap")

pack.add("igorlfs/nvim-dap-view", { lazy = true }, { version = vim.version.range("1.*") })
pack.add("mfussenegger/nvim-dap-python", { lazy = true })
pack.add("leoluz/nvim-dap-go", { lazy = true })

local function setup_dap()
  require("lz.n").trigger_load({ "nvim-dap-view", "nvim-dap-python", "nvim-dap-go" })
  require("dap-view").setup({ auto_toggle = true })
  require("dap-python").setup("debugpy-adapter")
  require("dap-go").setup()
end

local commands = {
  DapContinue = { "<leader>dc", "Debug continue" },
  DapToggleBreakpoint = { "<leader>db", "Toggle breakpoint" },
  DapStepOver = { "<leader>dn", "Step over" },
  DapStepInto = { "<leader>di", "Step into" },
  DapStepOut = { "<leader>do", "Step out" },
  DapTerminate = { "<leader>dq", "Terminate debug session" },
  DapViewToggle = { "<leader>dv", "Toggle debug view" },
  DapToggleRepl = { "<leader>dr", "Toggle debug REPL" },
}
local extra = { "DapSetLogLevel", "DapShowLog", "DapRestartFrame", "DapViewOpen", "DapViewClose" }

pack.add("mfussenegger/nvim-dap", {
  cmd = vim.list_extend(vim.tbl_keys(commands), extra),
  after = setup_dap,
})

local function conditional_breakpoint()
  require("lz.n").trigger_load("nvim-dap")
  require("dap").set_breakpoint(vim.fn.input("Breakpoint condition: "))
end

bind.commands({ "n", "x" }, commands)
bind.n({ { "<leader>dB", conditional_breakpoint, "Conditional breakpoint" } })
