-- ============================================================================
-- General Neovim Options
-- ============================================================================
-- This file contains all general vim options and settings that are not
-- plugin-specific. These are the core editor behaviors and preferences.

-- Enable filetype detection, plugins, and indentation
vim.cmd('filetype plugin indent on')

-- ============================================================================
-- Indentation Settings
-- ============================================================================
local indent = 4

vim.o.tabstop = indent        -- Number of spaces a tab counts for
vim.o.softtabstop = indent    -- Number of spaces for tab in insert mode
vim.o.shiftwidth = indent     -- Number of spaces for auto-indent
vim.o.expandtab = true        -- Use spaces instead of tabs
vim.o.autoindent = true       -- Copy indent from current line when starting new line
vim.o.smartindent = true      -- Smart autoindenting when starting a new line

-- ============================================================================
-- UI Settings
-- ============================================================================
vim.wo.number = true          -- Show line numbers
-- vim.wo.relativenumber = true  -- Show relative line numbers (commented, toggle with sitiom/nvim-numbertoggle)
-- ('background' is left to Neovim, which asks the terminal: see config/theme.lua)
vim.o.termguicolors = true    -- Enable 24-bit RGB colors
vim.o.signcolumn = "yes"      -- Always there: text doesn't shift when signs appear
vim.o.updatetime = 300        -- Show the line's error message after 0.3 s (4 s by default)
vim.o.wrap = false
vim.o.sidescrolloff = 8       -- Every sideways scroll redraws the page (slow over SSH)

-- ============================================================================
-- Search and Undo
-- ============================================================================
vim.o.ignorecase = true       -- Ignore case in searches...
vim.o.smartcase = true        -- ...unless the pattern has a capital
vim.o.undofile = true         -- Keep the undo history of closed files

-- ============================================================================
-- Neovide-specific Settings
-- ============================================================================
-- Disable cursor animation in Neovide GUI
if vim.g.neovide then
  vim.g.neovide_cursor_animation_length = 0.0
end

-- ============================================================================
-- Completion Settings (Neovim 0.12 built-in LSP completion)
-- ============================================================================
vim.opt.completeopt = "menu,menuone,noselect,popup"

-- ============================================================================
-- Folding Settings
-- ============================================================================
-- Start with all folds open (used with nvim-origami plugin)
vim.opt.foldlevel = 99
vim.opt.foldlevelstart = 99

-- ============================================================================
-- Key Timing
-- ============================================================================
-- <Esc> takes effect after 'ttimeoutlen' (50 ms by default). tmux passes key
-- sequences on in one piece, so a short wait is enough there.
if vim.env.TMUX then
  vim.o.ttimeoutlen = 5
end
