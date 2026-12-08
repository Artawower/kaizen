-- Linting on top of nvim-lint.

local M = {}

local stylelint_configs = {
  ".stylelintrc",
  ".stylelintrc.json",
  ".stylelintrc.yaml",
  ".stylelintrc.yml",
  ".stylelintrc.js",
  ".stylelintrc.cjs",
  ".stylelintrc.mjs",
  ".stylelintrc.ts",
  ".stylelintrc.cts",
  ".stylelintrc.mts",
  "stylelint.config.js",
  "stylelint.config.cjs",
  "stylelint.config.mjs",
  "stylelint.config.ts",
  "stylelint.config.cts",
  "stylelint.config.mts",
}

local function has_stylelint_config()
  local directory = vim.fs.dirname(vim.api.nvim_buf_get_name(0))

  if #vim.fs.find(stylelint_configs, { path = directory, upward = true }) > 0 then
    return true
  end

  local manifests = vim.fs.find("package.json", { path = directory, upward = true, limit = math.huge })

  for _, manifest in ipairs(manifests) do
    local ok, data = pcall(vim.json.decode, table.concat(vim.fn.readfile(manifest), "\n"))

    if ok and type(data) == "table" and data.stylelint then
      return true
    end
  end

  return false
end

--- Lint the current buffer. stylelint only runs in projects that configure it.
function M.try_lint()
  require("lint").try_lint(nil, {
    filter = function(linter)
      return linter.name ~= "stylelint" or has_stylelint_config()
    end,
  })
end

return M
