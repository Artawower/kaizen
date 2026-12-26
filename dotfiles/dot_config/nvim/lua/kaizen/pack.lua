local M = {}

function M.add(repo, data, opts)
  opts = opts or {}
  local spec = { src = "https://github.com/" .. repo, version = opts.version, data = data }
  vim.pack.add({ spec }, {
    confirm = opts.confirm,
    load = data and require("lz.n").load or nil,
  })
end

function M.setup(module, opts)
  return function()
    require(module).setup(opts)
  end
end

return M
