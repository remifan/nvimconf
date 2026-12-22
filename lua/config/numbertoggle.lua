-- Relative line numbers in the focused window only (was sitiom/nvim-numbertoggle).
-- Moving focus into a floating window keeps them: switching them off redraws
-- the whole window under the float, which is slow over SSH.
local group = vim.api.nvim_create_augroup('numbertoggle', { clear = true })

local function floating(win)
  return vim.api.nvim_win_get_config(win or 0).relative ~= ''
end

vim.api.nvim_create_autocmd({ 'BufEnter', 'FocusGained', 'InsertLeave', 'CmdlineLeave', 'WinEnter' }, {
  group = group,
  callback = function()
    if vim.wo.number and not floating() and vim.api.nvim_get_mode().mode ~= 'i' then
      vim.wo.relativenumber = true
    end
  end,
})

vim.api.nvim_create_autocmd({ 'BufLeave', 'FocusLost', 'InsertEnter', 'CmdlineEnter', 'WinLeave' }, {
  group = group,
  callback = function(ev)
    local win = vim.api.nvim_get_current_win()
    if not vim.wo[win].number then return end
    if ev.event == 'WinLeave' or ev.event == 'BufLeave' then
      -- Wait to see where focus went; leave the numbers alone for a float.
      vim.schedule(function()
        if vim.api.nvim_win_is_valid(win) and win ~= vim.api.nvim_get_current_win() and not floating() then
          vim.wo[win].relativenumber = false
        end
      end)
      return
    end
    vim.wo[win].relativenumber = false
    -- Workaround for https://github.com/neovim/neovim/issues/32068
    if not vim.tbl_contains({ '@', '-' }, vim.v.event.cmdtype) then
      vim.cmd.redraw()
    end
  end,
})
