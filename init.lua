-- ============================================================================
-- Neovim 0.12 Configuration Entry Point
-- ============================================================================
-- Uses vim.pack (built-in plugin manager), built-in LSP completion,
-- and built-in undotree.
--
-- Configuration Structure:
--   lua/core/          - Core Neovim settings (options, keymaps)
--   after/plugin/      - Plugin configurations (loaded after plugins)
--   lua/config/        - Extended plugin configurations
--
-- Plugin Management:
--   :lua vim.pack.update()                          Update all plugins
--   :lua vim.pack.update(nil, {target='lockfile'})  Sync to lockfile
--   :lua vim.pack.get()                             List installed plugins
--   :checkhealth vim.pack                           Health check

vim.loader.enable()

-- ============================================================================
-- Leader Key Setup
-- ============================================================================
-- IMPORTANT: Must be set before plugins load to ensure mappings work
-- Uncomment these lines if you want to use Space as leader key:
-- vim.g.mapleader = " "
-- vim.g.maplocalleader = " "

-- ============================================================================
-- Load Core Configuration
-- ============================================================================
require('core.options')
require('core.keymaps')

-- ============================================================================
-- Pre-Plugin Settings
-- ============================================================================
-- Settings that must be applied before plugins load (vim.g variables,
-- highlight autocommands, etc.)

-- quick-scope highlight colors (must be set before ColorScheme event)
vim.api.nvim_create_autocmd('ColorScheme', {
  group = vim.api.nvim_create_augroup('qs_colors', { clear = true }),
  callback = function()
    vim.api.nvim_set_hl(0, 'QuickScopePrimary', { fg = '#f08080', ctermfg = 155 })
    vim.api.nvim_set_hl(0, 'QuickScopeSecondary', { fg = '#FFD700', ctermfg = 81 })
  end,
})

-- Every window switch redraws both windows in full when NormalNC is
-- defined, even as a link to Normal. That is slow over SSH, so drop it.
vim.api.nvim_create_autocmd('ColorScheme', {
  group = vim.api.nvim_create_augroup('no_normalnc', { clear = true }),
  callback = function() vim.cmd('highlight clear NormalNC') end,
})

require('config.numbertoggle')

-- neominimap defaults
vim.opt.wrap = false
vim.opt.sidescrolloff = 36
vim.g.neominimap = { auto_enable = false }

-- vimtex viewer
if vim.fn.has('win32') == 1 then
  vim.g.vimtex_view_general_viewer = 'SumatraPDF'
  vim.g.vimtex_view_general_options = '-reuse-instance -forward-search @tex @line @pdf'
else
  vim.g.vimtex_view_method = "zathura"
end

-- matchup
vim.g.matchup_matchparen_offscreen = { method = "popup" }
-- highlight the matching pair once the cursor rests (50 ms), not on every
-- cursor move and keystroke (took 4-6 ms each)
vim.g.matchup_matchparen_deferred = 1
-- and not at all in insert mode (it held up some keystrokes by 25-30 ms)
vim.g.matchup_matchparen_nomode = 'i'

-- vim-signature: no rescan of all marks whenever Neovim is idle (CursorHold,
-- 2.3 ms each); the sign column still updates on buffer switches and `m`
vim.g.SignaturePeriodicRefresh = 0

-- quick-scope: highlight targets once f/F/t/T is pressed, not on every cursor
-- move (doubled the time and the data sent for each one)
vim.g.qs_highlight_on_keys = { 'f', 'F', 't', 'T' }

-- ============================================================================
-- Build Hooks (must be defined before vim.pack.add)
-- ============================================================================
vim.api.nvim_create_autocmd('PackChanged', {
  callback = function(ev)
    local name = ev.data.spec.name
    local kind = ev.data.kind
    if kind == 'install' or kind == 'update' then
      if name == 'nvim-treesitter' then
        if not ev.data.active then vim.cmd.packadd('nvim-treesitter') end
        vim.cmd('TSUpdate')
      end
    end
  end,
})

-- ============================================================================
-- Plugins (vim.pack)
-- ============================================================================
-- All plugins are declared here. Configuration is in after/plugin/*.lua
-- Wrapped in pcall: if some plugins fail to download (network issues),
-- the rest still load. Retry with :lua vim.pack.update()
local pack_ok, pack_err = pcall(vim.pack.add, {
  -- Editor enhancements
  'https://github.com/nvim-treesitter/nvim-treesitter',
  'https://github.com/fedepujol/move.nvim',
  { src = 'https://codeberg.org/andyg/leap.nvim' },
  'https://github.com/bkad/CamelCaseMotion',
  'https://github.com/unblevable/quick-scope',
  'https://github.com/atusy/treemonkey.nvim',
  'https://github.com/kylechui/nvim-surround',
  'https://github.com/wellle/targets.vim',
  'https://github.com/michaeljsmith/vim-indent-object',
  'https://github.com/vim-scripts/ReplaceWithRegister',
  'https://github.com/junegunn/vim-easy-align',
  'https://github.com/AndrewRadev/sideways.vim',
  'https://github.com/andymass/vim-matchup',
  'https://github.com/numToStr/Comment.nvim',
  'https://github.com/mg979/vim-visual-multi',
  'https://github.com/RRethy/vim-illuminate',
  'https://github.com/chrisgrieser/nvim-origami',
  'https://github.com/Isrothy/neominimap.nvim',
  'https://github.com/lervag/vimtex',

  -- LSP and code intelligence
  'https://github.com/neovim/nvim-lspconfig',
  'https://github.com/mason-org/mason.nvim',
  'https://github.com/mason-org/mason-lspconfig.nvim',
  'https://github.com/remifan/lf.nvim',

  -- UI
  'https://github.com/rockerBOO/boo-colorscheme-nvim',
  'https://github.com/oskarnurm/koda.nvim',
  'https://github.com/nyoom-engineering/oxocarbon.nvim',
  'https://github.com/remifan/express_line.nvim',
  'https://github.com/nvim-lua/plenary.nvim',
  'https://github.com/nvim-lua/lsp-status.nvim',
  'https://github.com/lukas-reineke/indent-blankline.nvim',
  'https://github.com/rainbowhxch/beacon.nvim',
  'https://github.com/arnamak/stay-centered.nvim',
  'https://github.com/folke/trouble.nvim',
  'https://github.com/rcarriga/nvim-notify',
  'https://github.com/MeanderingProgrammer/render-markdown.nvim',
  'https://github.com/nvim-tree/nvim-web-devicons',

  -- Git
  'https://github.com/lewis6991/gitsigns.nvim',
  'https://github.com/kdheepak/lazygit.nvim',

  -- Navigation
  'https://github.com/nvim-telescope/telescope.nvim',
  'https://github.com/mikavilpas/yazi.nvim',
  'https://github.com/numToStr/FTerm.nvim',

  -- Tools
  'https://github.com/stevearc/conform.nvim',
  'https://github.com/ojroques/nvim-osc52',
  'https://github.com/kshenoy/vim-signature',
  'https://github.com/danro/rename.vim',
  'https://github.com/nmac427/guess-indent.nvim',
  'https://github.com/HakonHarnes/img-clip.nvim',
  'https://github.com/liangxianzhe/floating-input.nvim',
  'https://github.com/chomosuke/typst-preview.nvim',

  -- AI
  { src = 'https://github.com/olimorris/codecompanion.nvim', version = vim.version.range('^19.0.0') },
})
if not pack_ok then
  vim.notify('vim.pack: some plugins failed to install. Run :lua vim.pack.update() to retry.\n' .. pack_err, vim.log.levels.WARN)
end

-- ============================================================================
-- Built-in Undotree (Neovim 0.12)
-- ============================================================================
vim.cmd.packadd('nvim.undotree')

-- ============================================================================
-- :ConfigUpdate — pull latest config from git remote
-- ============================================================================
-- Resolves the real config dir (following symlinks), then runs
-- `git fetch && git merge --ff-only`. Reports new commits and reminds the
-- user to restart Neovim to pick up changes.
vim.api.nvim_create_user_command('ConfigUpdate', function()
  local cfg = vim.uv.fs_realpath(vim.fn.stdpath('config')) or vim.fn.stdpath('config')
  local function git(args)
    return vim.system({ 'git', '-C', cfg, unpack(args) }, { text = true }):wait()
  end

  if git({ 'rev-parse', '--git-dir' }).code ~= 0 then
    vim.notify('config dir is not a git checkout: ' .. cfg, vim.log.levels.ERROR)
    return
  end

  local before = vim.trim(git({ 'rev-parse', 'HEAD' }).stdout)
  local fetch = git({ 'fetch', '--quiet' })
  if fetch.code ~= 0 then
    vim.notify('git fetch failed:\n' .. fetch.stderr, vim.log.levels.ERROR)
    return
  end

  local merge = git({ 'merge', '--ff-only', '@{u}' })
  if merge.code ~= 0 then
    vim.notify('fast-forward failed (local commits or diverged):\n' .. merge.stderr, vim.log.levels.ERROR)
    return
  end

  local after = vim.trim(git({ 'rev-parse', 'HEAD' }).stdout)
  if before == after then
    vim.notify('config already up to date (' .. before:sub(1, 7) .. ')', vim.log.levels.INFO)
    return
  end

  local log = git({ 'log', '--oneline', before .. '..' .. after }).stdout
  vim.notify('config updated ' .. before:sub(1, 7) .. ' → ' .. after:sub(1, 7) .. '\n\n' .. log
    .. '\nRestart Neovim to apply.', vim.log.levels.INFO)
end, { desc = 'Pull latest nvim config from git remote (fast-forward only)' })
