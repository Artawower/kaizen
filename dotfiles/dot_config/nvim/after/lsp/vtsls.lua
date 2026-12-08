-- TypeScript inside Vue files, through the @vue/typescript-plugin of vue-language-server.
local node_tools = require("kaizen.node_tools")

return {
  filetypes = { "vue" },
  settings = {},
  before_init = function(_, config)
    local vue_language_server_path = node_tools.package_path("vue-language-server", "@vue", "language-server")

    if not vue_language_server_path then
      return
    end

    config.settings.vtsls = vim.tbl_deep_extend("force", config.settings.vtsls or {}, {
      tsserver = {
        globalPlugins = {
          {
            name = "@vue/typescript-plugin",
            location = vue_language_server_path,
            languages = { "vue" },
            configNamespace = "typescript",
            enableForWorkspaceTypeScriptVersions = true,
          },
        },
      },
    })
  end,
}
