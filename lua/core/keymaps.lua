-- ============================================================================
-- General Keymaps
-- ============================================================================
-- This file contains general keymaps that are not plugin-specific.
-- Plugin-specific keymaps are defined in their respective plugin configs.

-- NOTE: Leader key must be set in init.lua before plugins load.
-- To change leader key, uncomment and modify these lines in init.lua:
-- vim.g.mapleader = " "
-- vim.g.maplocalleader = " "

-- ============================================================================
-- Editor Shortcuts
-- ============================================================================

-- Clear search highlights and extra cursors with Esc in normal mode
-- (Neovim's own key for the cursors, Ctrl+l, swaps arguments here: sideways.vim)
local cursors = vim.api.nvim_create_namespace('nvim.multicursor')
vim.keymap.set('n', '<Esc>', function()
  vim.cmd.nohlsearch()
  vim.api.nvim_buf_clear_namespace(0, cursors, 0, -1)
  return '<Esc>'
end, {
  expr = true,
  silent = true,
  desc = 'Clear search highlights and extra cursors'
})

-- ============================================================================
-- Built-in Undotree (Neovim 0.12)
-- ============================================================================
vim.keymap.set('n', '<leader>u', '<cmd>Undotree<CR>', {
  silent = true,
  desc = 'Toggle undotree'
})
