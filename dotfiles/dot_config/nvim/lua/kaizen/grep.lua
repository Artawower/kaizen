-- Grep query parsing for the Snacks grep picker.

local M = {}

--- Split a grep query "search#file filter" at the first unescaped `#`.
--- A query starting with `#` splits at the second one: `#a#b` -> search "a", filter "b".
--- `\#` is a literal `#`. A trailing `-- flags` after the filter is moved back onto the search.
---@param str string
---@return string search
---@return string? filter
function M.split_query(str)
  local function find_unescaped(s, start)
    local i = start or 1
    while i <= #s do
      local c = s:sub(i, i)
      if c == "\\" then
        i = i + 2
      elseif c == "#" then
        return i
      else
        i = i + 1
      end
    end
    return nil
  end

  local s, f
  if str:sub(1, 1) == "#" then
    local second = find_unescaped(str, 2)
    if second then
      s = str:sub(2, second - 1)
      f = str:sub(second + 1)
    else
      s = str
    end
  else
    local pos = find_unescaped(str, 1)
    if pos then
      s = str:sub(1, pos - 1)
      f = str:sub(pos + 1)
    else
      s = str
    end
  end

  s = s:gsub("\\#", "#")

  if f then
    local filter_base, flags = f:match("^(.-)%s+%-%-%s*(.*)$")
    if filter_base and flags then
      f = filter_base
      s = s .. " -- " .. flags
    end
  end

  return s, f
end

return M
