-- Locate Node packages installed through mise (not the shims), for language servers.

local M = {}

local package_paths = {}

local function executable_path(name)
  local executable = vim.fn.exepath(name)

  if executable ~= "" and not executable:find("/mise/shims/", 1, true) then
    return executable
  end

  local result = vim.system({ "mise", "which", name }, { text = true }):wait()

  return result.code == 0 and vim.trim(result.stdout) or nil
end

--- Path of a file inside the `node_modules` next to the executable's real location
--- (cached). `package_path("vue-language-server", "@vue", "language-server")`.
---@param executable_name string
---@param ... string  path segments inside node_modules
---@return string?
function M.package_path(executable_name, ...)
  local key = table.concat({ executable_name, ... }, "/")

  if package_paths[key] == nil then
    local executable = executable_path(executable_name)
    local node_modules = executable and vim.fs.dirname(vim.fs.dirname(executable))

    package_paths[key] = node_modules and vim.uv.fs_realpath(vim.fs.joinpath(node_modules, ...)) or false
  end

  return package_paths[key] or nil
end

--- The tsserver.js of the TypeScript 6 build (`tsc6`), if installed.
---@return string?
function M.typescript6_server_path()
  local typescript6_path = M.package_path("tsc6", "@typescript", "typescript6")

  return typescript6_path
    and vim.uv.fs_realpath(vim.fs.joinpath(vim.fs.dirname(typescript6_path), "old", "lib", "tsserver.js"))
end

return M
