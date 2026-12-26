-- ============================================================================
-- Notifications (nvim-notify)
-- ============================================================================
-- Messages from plugins (vim.notify) as small boxes in the bottom right corner:
-- they don't take focus and close by themselves. No animation: it sends about
-- ten times as much over SSH. Loaded with the first message, not at startup.

local TIMEOUT_MS = 3000
local ERROR_TIMEOUT_MS = 8000
local MAX_LINES = 6 -- longer texts (e.g. lists of keys) are shown the usual way
local MAX_WIDTH = 60 -- wrap longer lines (nvim-notify cuts them off)

-- Lines along the outer edge of the box: the usual ones run through the middle
-- of their cells, which leaves a dark rim over the (white) LF diagram.
local BORDER = { '🭽', '▔', '🭾', '▕', '🭿', '▁', '🭼', '▏' }

local plain = vim.notify
local notify

-- Borders in the colour of the message's icon: the boo theme draws those of
-- normal messages in the background colour. On a light background, nvim-notify's
-- own colours are too pale: the theme's diagnostic colours instead.
local DIAGNOSTIC = { ERROR = 'Error', WARN = 'Warn', INFO = 'Info', DEBUG = 'Hint', TRACE = 'Hint' }

local function set_colors()
  local light = vim.o.background == 'light'
  for level, name in pairs(DIAGNOSTIC) do
    local group = 'Notify' .. level
    local from = light and ('Diagnostic' .. name) or (group .. 'Icon')
    local fg = vim.api.nvim_get_hl(0, { name = from, link = false }).fg
    if fg then
      vim.api.nvim_set_hl(0, group .. 'Border', { fg = fg })
      if light then
        vim.api.nvim_set_hl(0, group .. 'Icon', { fg = fg })
        vim.api.nvim_set_hl(0, group .. 'Title', { fg = fg })
      end
    end
  end
end

local function load()
  if notify == nil then
    local ok, n = pcall(require, 'notify')
    notify = ok and n or false
    if ok then
      n.setup({
        stages = 'static',
        render = 'compact',
        minimum_width = 10,
        top_down = false,
        timeout = TIMEOUT_MS,
        on_open = function(win)
          vim.api.nvim_win_set_config(win, {
            border = BORDER,
            focusable = false, -- (skipped by <C-w>w)
            zindex = 90, -- above other floats (50: the LF diagram, Telescope), below menus (100)
          })
        end,
      })
      set_colors()
      vim.api.nvim_create_autocmd('ColorScheme', {
        group = vim.api.nvim_create_augroup('notify_colors', { clear = true }),
        callback = vim.schedule_wrap(set_colors), -- (after nvim-notify's own)
      })
    end
  end
  return notify
end

--- Break `text` at spaces (within words too long for a line, e.g. paths) into
--- lines of up to `width` columns, `first` less in the first one.
local function wrap(text, width, first)
  local lines, line, room = {}, '', math.max(width - first, 10)
  local function flush()
    lines[#lines + 1] = (#lines > 0 and ' ' or '') .. line .. ' ' -- (a margin)
    line, room = '', width
  end
  for _, part in ipairs(vim.split(text, '\n', { plain = true })) do
    for word in part:gmatch('%S+') do
      local gap = line == '' and '' or ' '
      if line ~= '' and vim.fn.strdisplaywidth(line .. gap .. word) > room then
        flush()
        gap = ''
      end
      while vim.fn.strdisplaywidth(word) > room do
        local n = room -- (characters; fewer if some are two columns wide)
        while vim.fn.strdisplaywidth(vim.fn.strcharpart(word, 0, n)) > room do n = n - 1 end
        line, word = vim.fn.strcharpart(word, 0, n), vim.fn.strcharpart(word, n)
        flush()
      end
      line = line .. gap .. word
    end
    flush()
  end
  return lines
end

vim.notify = function(msg, level, opts)
  if vim.in_fast_event() then
    return vim.schedule(function() vim.notify(msg, level, opts) end)
  end
  local text = tostring(msg)
  local _, breaks = text:gsub('\n', '')
  -- no UI (scripts), or quitting: a window would never be seen
  local unseen = #vim.api.nvim_list_uis() == 0 or vim.v.exiting ~= vim.NIL
  if unseen or breaks >= MAX_LINES or not load() then
    return plain(msg, level, opts)
  end
  opts = vim.tbl_extend('keep', opts or {}, {
    timeout = (level == vim.log.levels.ERROR) and ERROR_TIMEOUT_MS or TIMEOUT_MS,
  })
  local title = type(opts.title) == 'table' and opts.title[1] or opts.title
  local prefix = 4 + (title and vim.fn.strdisplaywidth(title) + 2 or 0) -- (icon, title)
  return notify(wrap(text, math.min(MAX_WIDTH, vim.o.columns - 6), prefix), level, opts)
end

vim.keymap.set('n', '<leader>fn', function()
  if load() then require('telescope').extensions.notify.notify() end
end, { desc = 'Past notifications' })
