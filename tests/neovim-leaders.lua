local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.runtimepath:prepend(root .. "/dotfiles/dot_config/nvim")
vim.g.mapleader = " "
local plugins = {}
vim.pack.add = function(specs)
  for _, spec in ipairs(specs) do
    if type(spec) == "table" then
      assert(not plugins[spec.src], "Duplicate package " .. spec.src)
      plugins[spec.src] = spec
    end
  end
end
package.loaded["lz.n"] = { load = function() end, trigger_load = function() end }
for _, name in ipairs({
  "flash", "sniprun", "tiny-inline-diagnostic", "yanky", "origami", "time-machine", "vimoi",
  "snacks", "nvim-ts-autotag", "mini.surround", "bento", "blink.cmp", "auto-session", "project",
  "octo", "lualine", "noice", "ts-error-translator",
}) do
  package.loaded[name] = { setup = function() end, get_lsp_capabilities = function(caps) return caps end }
end
package.loaded["bento.api"] = setmetatable({ actions = {} }, {
  __index = function() return function() end end,
})
package.loaded["vim._core.ui2"] = { enable = function() end }
for _, file in ipairs(vim.fn.glob(root .. "/dotfiles/dot_config/nvim/plugin/*.lua", false, true)) do
  if not file:match("10_appearance.lua$") then dofile(file) end
end
assert(not plugins["https://github.com/mfussenegger/nvim-treehopper"])

local aliases = {}
local latin = vim.fn.split("`qwfpgjluy;[]arstdhneio'zxcvbkm,.", "\\zs")
local russian = vim.fn.split("ёйцукенгшщзхъфывапролджэячсмитьбю", "\\zs")
assert(#latin == #russian)
for i, key in ipairs(latin) do
  aliases[key] = russian[i]
  if key:match("%a") then aliases[key:upper()] = vim.fn.toupper(russian[i]) end
end
for key, value in pairs({ ["~"] = "Ё", [":"] = "З", ["{"] = "Х", ["}"] = "Ъ", ['"'] = "Э", ["<"] = "Б", [">"] = "Ю" }) do
  aliases[key] = value
end
local function translate(keys)
  return (keys:gsub(".", aliases))
end
local function feed(keys)
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(keys, true, false, true), "xt", false)
end

local first = vim.api.nvim_create_buf(true, false)
vim.api.nvim_set_current_buf(first)
local third = vim.api.nvim_create_buf(true, false)
local second = vim.api.nvim_create_buf(true, false)
vim.api.nvim_set_current_buf(second)
vim.api.nvim_set_current_buf(third)
vim.api.nvim_set_current_buf(first)
for _, case in ipairs({ { " ]", second }, { " ъ", third }, { " ]", first }, { " [", third }, { " х", second } }) do
  feed(case[1])
  assert(vim.api.nvim_get_current_buf() == case[2], "Wrong buffer in opening order: " .. case[1])
end
vim.api.nvim_buf_delete(third, {})
feed(" ]")
assert(vim.api.nvim_get_current_buf() == first, "Closed buffer remained in opening order")
vim.api.nvim_buf_delete(second, {})

local inventory = {}
for _, mode in ipairs({ "n", "x" }) do
  for _, mapping in ipairs(vim.api.nvim_get_keymap(mode)) do
    if mapping.lhs:sub(1, 1) == " " and not mapping.lhs:find("[\128-\255]") then
      local russian_keys = translate(mapping.lhs)
      local alias = vim.fn.maparg(russian_keys, mode, false, true)
      assert(alias.callback == mapping.callback
        and vim.api.nvim_replace_termcodes(alias.rhs or "", true, false, true)
          == vim.api.nvim_replace_termcodes(mapping.rhs or "", true, false, true)
        and alias.desc == mapping.desc,
        "Missing or different Russian action: " .. mode .. " / " .. mapping.lhs .. " / " .. russian_keys .. " / " .. vim.inspect({ mapping = mapping, alias = alias }))
      inventory[#inventory + 1] = { mode = mode, latin = mapping.lhs, russian = russian_keys }
    end
  end
end
assert(#inventory >= 109, "Leader inventory is unexpectedly small: " .. #inventory)
local hit
for index, entry in ipairs(inventory) do
  for _, key in ipairs({ entry.latin, entry.russian }) do
    vim.keymap.set(entry.mode, key, function() hit = index end)
  end
end
vim.api.nvim_buf_set_lines(0, 0, -1, false, { "selection" })
for index, entry in ipairs(inventory) do
  for _, key in ipairs({ entry.latin, entry.russian }) do
    hit = nil
    feed("<Esc>" .. (entry.mode == "x" and "v" or "") .. key .. "<Esc>")
    assert(hit == index, "Leader input failed: " .. entry.mode .. " / " .. key)
  end
end
feed("gg0iфсЫВЯ🙂<Esc>")
assert(vim.api.nvim_get_current_line() == "фсЫВЯ🙂selection", "Language aliases changed inserted text")
print("PASS: " .. #inventory .. " effective leader/mode bindings, Latin/Russian input, Shift and punctuation; text insertion unchanged")

local oil_keys, sorted
package.loaded.oil = {
  setup = function(opts) oil_keys = opts.keymaps end,
  set_sort = function(order) sorted = order end,
}
plugins["https://github.com/stevearc/oil.nvim"].data.after()
for key, mapping in pairs(oil_keys) do
  if type(mapping) == "table" then vim.keymap.set("n", key, mapping.callback, { buffer = 0 }) end
end
for _, pair in ipairs({ { " sd", " вп" }, { " sn", " во" } }) do
  feed(pair[1])
  local expected = sorted
  sorted = nil
  feed(pair[2])
  assert(vim.deep_equal(sorted, expected), "Oil sorting differs between layouts")
end
print("PASS: lazy buffer-local Oil leader aliases")
local selected
local function mark(action)
  return function() selected = action end
end
package.loaded["vimoi.lsp"] = setmetatable({}, { __index = function(_, action) return mark(action) end })
vim.bo.filetype = "gotmpl"
for _, case in ipairs({
  { " lh", " гр", "hover" },
  { "v la", "v гф", "code_action" },
  { "gD", "еП", "declaration" },
  { "i<C-s>", "i<C-в>", "signature_help" },
}) do
  for _, keys in ipairs({ case[1], case[2] }) do
    selected = nil
    feed("<Esc>" .. keys .. "<Esc>")
    assert(selected == case[3], "Wrong template binding: " .. keys)
  end
end
vim.api.nvim_set_current_buf(vim.api.nvim_create_buf(true, false))
assert(vim.fn.maparg(" гр", "n", false, true).buffer == 0)
print("PASS: template overrides are bilingual and buffer-local")
vim.cmd("qa!")
