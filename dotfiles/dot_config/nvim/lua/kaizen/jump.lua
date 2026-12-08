-- Jump motions on top of hop.nvim.

local M = {}

-- Read the character to jump to; nil when cancelled (Esc, or a special key like <BS>).
local function read_char()
  local char = vim.fn.getcharstr()

  if char == "\27" or char:byte(1) == 0x80 then
    return nil
  end

  return char
end

--- A letter or digit labels the words starting with it (`fa` -> words like "and");
--- any other character labels every occurrence (`f"`, `f(`, `f,`).
function M.word_or_symbol()
  local char = read_char()
  if not char then
    return
  end

  local literal = "\\V" .. vim.fn.escape(char, "\\")
  local is_word_char = vim.fn.match(char, "\\k") >= 0

  require("lz.n").trigger_load("hop.nvim")
  require("hop").hint_patterns({}, is_word_char and ("\\<" .. literal) or literal)
end

--- Labels every occurrence of the character, letters in the middle of words included.
function M.any_char()
  local char = read_char()
  if not char then
    return
  end

  require("lz.n").trigger_load("hop.nvim")
  require("hop").hint_patterns({ case_insensitive = false }, "\\V" .. vim.fn.escape(char, "\\"))
end

return M
