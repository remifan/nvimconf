-- ============================================================================
-- Formatting (conform.nvim)
-- ============================================================================

local ok, conform = pcall(require, 'conform')
if not ok then return end

-- Other languages: the language server formats (typst: tinymist, with typstyle)
conform.setup({
  formatters_by_ft = {
    lua = { 'stylua' },
    python = { 'black' },
    rust = { 'rustfmt' },
    javascript = { 'prettier' },
    typescript = { 'prettier' },
    json = { 'prettier' },
    yaml = { 'prettier' },
    markdown = { 'prettier' },
    html = { 'prettier' },
    css = { 'prettier' },
    sh = { 'shfmt' },
    bash = { 'shfmt' },
  },
})

vim.keymap.set({ 'n', 'v' }, '<leader>ft', function()
  conform.format({ async = true, lsp_format = 'fallback' })
end, { desc = 'Format buffer/selection' })
