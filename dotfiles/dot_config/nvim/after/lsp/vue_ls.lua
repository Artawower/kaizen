-- Vue. Uses the TypeScript 6 library found through mise (see kaizen/node_tools.lua).
local node_tools = require("kaizen.node_tools")

return {
  cmd = function(dispatchers)
    local cmd = { "vue-language-server", "--stdio" }
    local typescript_lib_path = node_tools.package_path("tsc6", "@typescript", "typescript6", "lib")

    if typescript_lib_path then
      table.insert(cmd, "--tsdk=" .. typescript_lib_path)
    end

    return vim.lsp.rpc.start(cmd, dispatchers)
  end,
}
