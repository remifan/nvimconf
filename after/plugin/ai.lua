-- ============================================================================
-- AI Assistant (CodeCompanion)
-- ============================================================================
-- Chat, inline edits and a command generator, all driven by Claude Code via
-- the ACP `claude_code` adapter. Requires the `claude-agent-acp` binary:
--   npm install -g @agentclientprotocol/claude-agent-acp
-- Auth reuses the Claude Code CLI login (~/.claude/.credentials.json), or
-- CLAUDE_CODE_OAUTH_TOKEN if set (create one with `claude setup-token`).
--
-- Usage:
--   :CodeCompanionChat       Open a chat buffer
--   :CodeCompanion <prompt>  Inline edit (works on visual selections too)
--   :CodeCompanionActions    Action palette (uses telescope)
-- Verify the install with :checkhealth codecompanion

-- Set up right after startup, not during it (~12 ms); the keymaps below only
-- run its commands later.
vim.schedule(function()
  local cc_ok, codecompanion = pcall(require, 'codecompanion')
  if not cc_ok then return end

  codecompanion.setup({
    adapters = {
      acp = {
        claude_code = function()
          return require('codecompanion.adapters').extend('claude_code', {
            handlers = {
              -- Upstream auth requires CLAUDE_CODE_OAUTH_TOKEN; also accept an
              -- existing Claude Code CLI login, which the agent picks up itself.
              auth = function(self)
                local token = self.env_replaced and self.env_replaced.CLAUDE_CODE_OAUTH_TOKEN
                if token and token ~= '' then
                  vim.env.CLAUDE_CODE_OAUTH_TOKEN = token
                  return true
                end
                return vim.uv.fs_stat(vim.fs.normalize('~/.claude/.credentials.json')) ~= nil
              end,
            },
          })
        end,
      },
    },
    interactions = {
      chat = { adapter = 'claude_code' },
      inline = { adapter = 'claude_code' },
      cmd = { adapter = 'claude_code' },
    },
  })

  -- The prompt library's markdown items need the yaml treesitter parser
  local ts_ok, ts = pcall(require, 'nvim-treesitter')
  if ts_ok and not pcall(vim.treesitter.language.inspect, 'yaml') then
    ts.install('yaml')
  end
end)

-- Pretty markdown in the chat buffer
local rmd_ok, render_markdown = pcall(require, 'render-markdown')
if rmd_ok then
  render_markdown.setup({ file_types = { 'markdown', 'codecompanion' } })
end

-- ============================================================================
-- Keymaps
-- ============================================================================
vim.keymap.set({ 'n', 'v' }, '<leader>aa', '<cmd>CodeCompanionChat Toggle<CR>', {
  silent = true,
  desc = 'AI chat (toggle)'
})
vim.keymap.set({ 'n', 'v' }, '<leader>ac', '<cmd>CodeCompanionActions<CR>', {
  silent = true,
  desc = 'AI action palette'
})
vim.keymap.set('v', '<leader>ad', '<cmd>CodeCompanionChat Add<CR>', {
  silent = true,
  desc = 'Add selection to AI chat'
})
-- Leaves the command line open for the prompt
vim.keymap.set({ 'n', 'v' }, '<leader>ae', ':CodeCompanion ', {
  desc = 'AI inline edit'
})

-- :cc expands to :CodeCompanion
vim.cmd([[cabbrev cc CodeCompanion]])
