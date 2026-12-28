-- ============================================================================
-- Mouse
-- ============================================================================
-- Ctrl+click goes to the definition, a click on a sign shows what it stands for,
-- and the right-click menu has what fits the place. Selecting only selects.
-- (Nothing follows the pointer, 'mousemoveevent': too much traffic over SSH.)

local M = {}

local map = vim.keymap.set
local function call(name)
  return ('<Cmd>lua require("config.mouse").%s()<CR>'):format(name)
end

-- Also in prompts: lists to choose from (code actions, ...) can be clicked.
vim.o.mouse = 'a'
-- One line for each step of the wheel or touchpad (not 3), like tmux.
vim.o.mousescroll = 'ver:1,hor:6'

-- ============================================================================
-- Ctrl+click: definition (Ctrl+right-click goes back)
-- ============================================================================
-- Neovim's own Ctrl+click, one more cursor, is on Alt/Option+click instead.
function M.definition()
  local pos = vim.fn.getmousepos()
  if pos.line == 0 then return end -- not on text
  local buftype = vim.bo[vim.api.nvim_win_get_buf(pos.winid)].buftype
  if buftype ~= '' and buftype ~= 'help' then return end
  vim.api.nvim_set_current_win(pos.winid)
  vim.api.nvim_win_set_cursor(pos.winid, { pos.line, math.max(pos.column - 1, 0) })
  if #vim.lsp.get_clients({ bufnr = 0, method = 'textDocument/definition' }) > 0 then
    return vim.lsp.buf.definition()
  end
  local ok, err = pcall(vim.cmd.normal, { vim.keycode('<C-]>'), bang = true }) -- tags, links in :help
  if not ok then vim.notify((err:gsub('^.-:(E%d+)', '%1')), vim.log.levels.WARN) end
end

map('n', '<C-LeftMouse>', call('definition'), { silent = true, desc = 'Go to the definition' })
map('n', '<M-LeftMouse>', '<C-LeftMouse>', { desc = 'Add or remove a cursor' })

-- In tmux Neovim draws the extra cursors itself, as blocks in every mode. While
-- inserting, show thin bars instead, like the main cursor. (They take up a
-- column. Outside tmux kitty shows real ones, with the main cursor's shape.)
if vim.env.TMUX then
  local cursors = vim.api.nvim_create_namespace('nvim.multicursor')
  local bars = vim.api.nvim_create_namespace('mouse_cursor_bars')
  local buf -- where the bars are shown

  local function draw()
    if not buf or not vim.api.nvim_buf_is_valid(buf) then return end
    vim.api.nvim_buf_clear_namespace(buf, bars, 0, -1)
    for _, mark in ipairs(vim.api.nvim_buf_get_extmarks(buf, cursors, 0, -1, {})) do
      pcall(vim.api.nvim_buf_set_extmark, buf, bars, mark[2], mark[3], {
        virt_text = { { '▏', 'MCursorBar' } },
        virt_text_pos = 'inline',
      })
    end
  end

  local group = vim.api.nvim_create_augroup('mouse_cursors', { clear = true })
  vim.api.nvim_create_autocmd('ModeChanged', { -- (InsertLeave doesn't come for Ctrl+c)
    group = group,
    pattern = { '*:i*', 'i*:*' },
    callback = function()
      local insert = vim.fn.mode():sub(1, 1) == 'i'
      if insert and not buf and vim.api.nvim_buf_get_extmarks(0, cursors, 0, -1, { limit = 1 })[1] then
        buf = vim.api.nvim_get_current_buf()
        vim.api.nvim_set_hl(0, 'MCursorBar', { fg = vim.api.nvim_get_hl(0, { name = 'CurSearch', link = false }).bg })
        vim.api.nvim_set_hl(0, 'MCursor', {})
        vim.schedule(draw) -- (once the others are in place too, e.g. after `A`)
      elseif buf and not insert then
        if vim.api.nvim_buf_is_valid(buf) then vim.api.nvim_buf_clear_namespace(buf, bars, 0, -1) end
        buf = nil
        vim.api.nvim_set_hl(0, 'MCursor', { link = 'CurSearch' })
      end
    end,
  })
  vim.api.nvim_create_autocmd({ 'TextChangedI', 'CursorMovedI' }, {
    group = group,
    callback = function() if buf then vim.schedule(draw) end end,
  })
end

-- ============================================================================
-- Click on a sign: the error message, or what changed since the last commit
-- ============================================================================
--- The unstaged change that the cursor is on.
local function changed()
  local ok, gitsigns = pcall(require, 'gitsigns')
  local line = vim.fn.line('.')
  for _, hunk in ipairs(ok and gitsigns.get_hunks(0) or {}) do
    local first = math.max(hunk.added.start, 1) -- (0: lines deleted at the top)
    if line >= first and line < first + math.max(hunk.added.count, 1) then return true end
  end
  return false
end

local function diagnostics(where)
  return next(vim.diagnostic.get(0, where)) ~= nil
end

function M.sign()
  local pos = vim.fn.getmousepos()
  local win = vim.fn.getwininfo(pos.winid)[1]
  if not win or pos.line == 0 or vim.bo.buftype ~= '' then return end
  local numbers = 0
  if vim.wo.number or vim.wo.relativenumber then
    numbers = math.max(vim.wo.numberwidth, #tostring(vim.fn.line('$')) + 1)
  end
  if pos.wincol > win.textoff - numbers then return end
  if diagnostics({ lnum = pos.line - 1 }) then
    vim.diagnostic.open_float({ scope = 'line', focus = false })
  elseif package.loaded.gitsigns then
    -- (a second click would move into the box: draw it again instead)
    pcall(function() require('gitsigns.popup').close('hunk') end)
    require('gitsigns').preview_hunk()
  end
end

map('n', '<LeftRelease>', '<LeftRelease>' .. call('sign'), { silent = true, desc = 'Show what a sign stands for' })

-- ============================================================================
-- Right-click menu
-- ============================================================================
-- Each entry: name, its key (shown on the right), command, whether it fits.
-- An empty one is a separator.
local WIDTH = 30
local function entries(mode)
  local function lsp(method)
    return next(vim.lsp.get_clients({ bufnr = 0, method = 'textDocument/' .. method })) ~= nil
  end
  local visual, change, ssh = mode == 'v', changed(), vim.env.SSH_CONNECTION or vim.env.SSH_TTY
  local leader = vim.g.mapleader or '\\'
  local url = vim.ui._get_urls and vim.ui._get_urls()[1] or vim.fn.expand('<cfile>')
  return {
    { 'Go to definition', 'gd', '<Cmd>lua vim.lsp.buf.definition()<CR>', not visual and lsp('definition') },
    { 'Find references', 'gR', '<Cmd>Trouble lsp_references toggle<CR>', not visual and lsp('references') },
    { 'Show documentation', 'K', "<Cmd>lua vim.lsp.buf.hover({ border = 'rounded' })<CR>", not visual and lsp('hover') },
    { 'Rename…', 'Space rn', '<Cmd>lua vim.lsp.buf.rename()<CR>', not visual and lsp('rename') },
    { 'Code actions…', 'Space ca', '<Cmd>lua vim.lsp.buf.code_action()<CR>', lsp('codeAction') },
    {},
    { 'Show this error', 'g?', '<Cmd>lua vim.diagnostic.open_float()<CR>', not visual and diagnostics({ lnum = vim.fn.line('.') - 1 }) },
    { 'List all errors', leader .. 'xx', '<Cmd>Trouble diagnostics toggle<CR>', not visual and diagnostics() },
    {},
    { 'Show git change', leader .. 'hp', '<Cmd>Gitsigns preview_hunk<CR>', not visual and change },
    { 'Undo git change', leader .. 'hr', '<Cmd>Gitsigns reset_hunk<CR>', not visual and change },
    {},
    { 'Show LF diagram', leader .. 'ld', '<Cmd>LFDiagram<CR>', not visual and vim.bo.filetype == 'lf' },
    { 'Open in web browser', 'gx', '<Cmd>normal gx<CR>', not visual and not ssh and vim.startswith(url, 'http') },
    {},
    { 'Cut', '', '"+x', visual and vim.bo.modifiable },
    { 'Copy', leader .. 'c', '"+y', visual },
    -- (Over SSH the terminal asks each time before it hands out its clipboard; Cmd/Ctrl+Shift+V doesn't.)
    { 'Paste', '', visual and '"+P' or '"+gP', not ssh and vim.bo.modifiable },
    { 'Delete', '', '"_x', visual and vim.bo.modifiable },
    { 'Select all', '', visual and 'gg0oG$' or 'ggVG', mode ~= 'i' },
    { 'Inspect', '', '<Cmd>Inspect<CR>', not visual },
  }
end

local function fill_menu(ev)
  local mode = ev.match
  vim.cmd('silent! aunmenu PopUp')
  if mode ~= 'n' and mode ~= 'v' and mode ~= 'i' then return end
  local separator, count = false, 0
  for _, e in ipairs(entries(mode)) do
    if not e[1] then
      separator = count > 0
    elseif e[4] then
      if separator then vim.cmd(('%snoremenu PopUp.-%d- <Nop>'):format(mode, count)) end
      separator, count = false, count + 1
      local name = e[1] .. (' '):rep(WIDTH - vim.fn.strdisplaywidth(e[1] .. e[2])) .. e[2]
      -- in Insert mode, one command in Normal mode
      local rhs = (mode == 'i' and not vim.startswith(e[3], '<Cmd>')) and '<C-O>' .. e[3] or e[3]
      vim.cmd(('%snoremenu <silent> PopUp.%s %s'):format(mode, vim.fn.escape(name, ' .\\'), rhs))
    end
  end
end

pcall(vim.api.nvim_clear_autocmds, { group = 'nvim.popupmenu' }) -- (Neovim's own, for its own menu)
vim.api.nvim_create_autocmd('MenuPopup', {
  group = vim.api.nvim_create_augroup('mouse_menu', { clear = true }),
  callback = fill_menu,
})

return M
