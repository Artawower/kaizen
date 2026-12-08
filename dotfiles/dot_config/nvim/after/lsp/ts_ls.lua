-- TypeScript / JavaScript. Points tsserver at the TypeScript 6 build found through mise.
local node_tools = require("kaizen.node_tools")

return {
  before_init = function(params)
    local tsserver_path = node_tools.typescript6_server_path()

    if not tsserver_path then
      return
    end

    params.initializationOptions = vim.tbl_deep_extend("force", params.initializationOptions or {}, {
      tsserver = { fallbackPath = tsserver_path },
    })
  end,
}
