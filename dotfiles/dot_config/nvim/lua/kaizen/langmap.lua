-- Russian keyboard layout support.
--
-- `langmap` makes Normal-mode commands (dd, yy, w, ...) work while the Russian
-- layout is active, but Neovim does NOT apply it to the left-hand side of a
-- mapping, so `<leader>ff` would not fire from `<leader>уу`.
-- To cover that, `kaizen.keymap.map` asks `to_cyrillic` for the Russian twin of every
-- `<leader>` / `<D-x>` key, so a mapping is written once, in Latin.
--
-- This table is the single source of truth for both. It matches the physical
-- keys of the Latin layout in use (Colemak-style: ф = a, к = p, ...).

local M = {}

-- cyrillic character -> latin character on the same physical key
local cyrillic_to_latin = {
  -- number row
  ["ё"] = "`", ["Ё"] = "~",
  -- top row
  ["й"] = "q", ["Й"] = "Q",
  ["ц"] = "w", ["Ц"] = "W",
  ["у"] = "f", ["У"] = "F",
  ["к"] = "p", ["К"] = "P",
  ["е"] = "g", ["Е"] = "G",
  ["н"] = "j", ["Н"] = "J",
  ["г"] = "l", ["Г"] = "L",
  ["ш"] = "u", ["Ш"] = "U",
  ["щ"] = "y", ["Щ"] = "Y",
  ["з"] = ";", ["З"] = ":",
  ["х"] = "[", ["Х"] = "{",
  ["ъ"] = "]", ["Ъ"] = "}",
  -- home row
  ["ф"] = "a", ["Ф"] = "A",
  ["ы"] = "r", ["Ы"] = "R",
  ["в"] = "s", ["В"] = "S",
  ["а"] = "t", ["А"] = "T",
  ["п"] = "d", ["П"] = "D",
  ["р"] = "h", ["Р"] = "H",
  ["о"] = "n", ["О"] = "N",
  ["л"] = "e", ["Л"] = "E",
  ["д"] = "i", ["Д"] = "I",
  ["ж"] = "o", ["Ж"] = "O",
  ["э"] = "'", ["Э"] = "\"",
  -- bottom row
  ["я"] = "z", ["Я"] = "Z",
  ["ч"] = "x", ["Ч"] = "X",
  ["с"] = "c", ["С"] = "C",
  ["м"] = "v", ["М"] = "V",
  ["и"] = "b", ["И"] = "B",
  ["т"] = "k", ["Т"] = "K",
  ["ь"] = "m", ["Ь"] = "M",
  ["б"] = ",", ["Б"] = "<",
  ["ю"] = ".", ["Ю"] = ">",
}

local latin_to_cyrillic = {}
for cyrillic, latin in pairs(cyrillic_to_latin) do
  latin_to_cyrillic[latin] = cyrillic
end

--- Set 'langmap' from the table above.
function M.setup()
  local entries = {}

  for cyrillic, latin in pairs(cyrillic_to_latin) do
    -- ';' ',' and '\\' have special meaning inside 'langmap'
    local escaped = latin:gsub("[;,\\]", "\\%0")
    entries[#entries + 1] = cyrillic .. ";" .. escaped
  end

  table.sort(entries)

  vim.opt.langmap = table.concat(entries, ",")
  vim.opt.langremap = false
end

--- Replace every Latin character of `text` that has a Cyrillic twin.
local function transliterate(text)
  local chars = vim.fn.split(text, "\\zs")

  for i, char in ipairs(chars) do
    chars[i] = latin_to_cyrillic[char] or char
  end

  return table.concat(chars)
end

--- Russian twin of a mapping key, or nil when there is nothing to translate.
--- Handles `<leader>...` sequences and Cmd keys like `<D-e>`.
---@param key string
---@return string|nil
function M.to_cyrillic(key)
  local twin

  local leader_rest = key:match("^<leader>(.+)$")
  if leader_rest then
    twin = "<leader>" .. transliterate(leader_rest)
  else
    local char = key:match("^<D%-(.)>$")
    if char then
      twin = "<D-" .. transliterate(char) .. ">"
    end
  end

  if twin and twin ~= key then
    return twin
  end
end

return M
