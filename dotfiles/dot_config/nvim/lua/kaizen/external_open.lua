local M = {}

--- Open files with these extensions in the system application instead of a buffer, from
--- anywhere (Oil, pickers, `:edit`).
---@param extensions string[]
function M.setup(extensions)
  local patterns = {}
  for _, ext in ipairs(extensions) do
    patterns[#patterns + 1] = "*." .. ext
  end

  local group = vim.api.nvim_create_augroup("kaizen_video", { clear = true })

  -- Oil replaces the alternate buffer, so remember what each window showed before.
  vim.api.nvim_create_autocmd("BufLeave", {
    group = group,
    callback = function(args)
      vim.w.kaizen_previous_buf = args.buf
    end,
  })

  vim.api.nvim_create_autocmd("BufReadCmd", {
    group = group,
    pattern = patterns,
    callback = function(args)
      vim.ui.open(args.match)

      vim.schedule(function()
        if not vim.api.nvim_buf_is_valid(args.buf) then
          return
        end

        for _, win in ipairs(vim.fn.win_findbuf(args.buf)) do
          local previous = vim.w[win].kaizen_previous_buf

          if previous and previous ~= args.buf and vim.api.nvim_buf_is_valid(previous) then
            vim.api.nvim_win_set_buf(win, previous)
          end
        end

        vim.api.nvim_buf_delete(args.buf, { force = true })
      end)
    end,
  })
end

return M
