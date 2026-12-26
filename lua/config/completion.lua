-- Completion as you type (off by default). Without it, the menu opens after
-- characters like `.`, or with Ctrl-x Ctrl-o.
--   :CompleteAsYouType on | off    remembered on this machine
local marker = vim.fs.joinpath(vim.fn.stdpath('state'), 'complete-as-you-type')
local group = vim.api.nvim_create_augroup('complete_as_you_type', { clear = true })

local function apply(on)
  vim.api.nvim_clear_autocmds({ group = group })
  vim.o.autocomplete = on
  vim.cmd('set complete&')
  if not on then return end
  vim.opt.complete:prepend('o') -- the language server first
  vim.o.autocompletedelay = 100
  vim.api.nvim_create_autocmd('InsertEnter', {
    group = group,
    callback = function() -- not in prompts (Telescope) and other special buffers
      if vim.bo.buftype ~= '' then vim.bo.autocomplete = false end
    end,
  })
end

vim.api.nvim_create_user_command('CompleteAsYouType', function(opts)
  if opts.args ~= 'on' and opts.args ~= 'off' then
    vim.notify('completion as you type is ' .. (vim.go.autocomplete and 'on' or 'off'))
    return
  end
  local on = opts.args == 'on'
  if on then
    vim.fn.mkdir(vim.fs.dirname(marker), 'p')
    vim.fn.writefile({}, marker)
  else
    vim.fn.delete(marker)
  end
  apply(on)
end, {
  nargs = '?',
  complete = function() return { 'on', 'off' } end,
  desc = 'Completion menu as you type: on, off (default)',
})

if vim.uv.fs_stat(marker) then apply(true) end
