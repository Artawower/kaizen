-- Lua: `vim` as a known global. The Neovim runtime and the plugins you require are added
-- to the workspace library by lazydev.nvim (plugin/70_lsp.lua).
return {
  settings = {
    Lua = {
      runtime = {
        version = "LuaJIT",
      },
      diagnostics = {
        globals = { "vim" },
      },
      workspace = {
        checkThirdParty = false,
      },
    },
  },
}
