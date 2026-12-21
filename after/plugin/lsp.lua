-- ============================================================================
-- LSP (Language Server Protocol) Configuration
-- ============================================================================

-- Mason setup first (adds mason bin/ to PATH before executable checks)
local mason_ok, mason = pcall(require, "mason")
if mason_ok then mason.setup() end

-- Load LSP keymaps, handlers, and built-in completion setup
require('config.lsp.handlers')

-- ============================================================================
-- LSP Server Selection
-- ============================================================================

local all_servers = {
  { name = "lua_ls",        desc = "Lua",                   via = "mason" },
  { name = "rust_analyzer", desc = "Rust",                  via = "mason" },
  { name = "pyright",       desc = "Python",                via = "mason" },
  { name = "tinymist",      desc = "Typst",                 via = "mason" },
  { name = "verible",       desc = "Verilog/SystemVerilog", via = "mason" },
  { name = "lf",            desc = "Lingua Franca",         via = "lf.nvim" },
}

local config_path = vim.fn.stdpath('config') .. '/lsp-servers.json'

local function load_selection()
  local f = io.open(config_path, 'r')
  if not f then return nil end
  local ok, data = pcall(vim.json.decode, f:read('*a'))
  f:close()
  return ok and data or nil
end

local function save_selection(list)
  local f = io.open(config_path, 'w')
  if f then
    f:write(vim.json.encode(list))
    f:close()
  end
end

--- Enable the selected servers; with `install`, also install the missing
--- ones (mason-lspconfig loads Mason's whole package registry, ~14 ms, so it
--- only runs for that: first run and :LspServerSelect).
local function apply_servers(selected, install)
  -- Split by provider
  local mason_servers = {}
  local enable_lf = false
  local selected_set = {}
  for _, name in ipairs(selected) do
    selected_set[name] = true
  end
  for _, s in ipairs(all_servers) do
    if selected_set[s.name] then
      if s.via == "mason" then
        table.insert(mason_servers, s.name)
      elseif s.via == "lf.nvim" then
        enable_lf = true
      end
    end
  end

  -- Mason-managed servers: mason.setup() put their binaries on PATH and
  -- nvim-lspconfig has their configs, so enable them directly. (verible is
  -- set up in config/lsp/handlers.lua.)
  local is_win_arm64 = vim.fn.has('win32') == 1
    and vim.env.PROCESSOR_ARCHITECTURE == 'ARM64'
  if install and not is_win_arm64 then
    local mason_lsp_ok, mason_lspconfig = pcall(require, "mason-lspconfig")
    if mason_lsp_ok then
      mason_lspconfig.setup({ ensure_installed = mason_servers, automatic_enable = false })
    end
  end
  for _, server in ipairs(mason_servers) do
    if server ~= "verible" then
      vim.lsp.enable(server)
    end
  end

  -- Lingua Franca (managed by lf.nvim, defaults otherwise; see :help lf).
  -- The server jar is found automatically; :LFLspInstall updates it.
  local lf_ok, lf = pcall(require, "lf")
  if lf_ok then
    lf.setup({
      lsp = { enabled = enable_lf },
      diagram = { display = "float", float = { position = "bottom", height = 0.33 } }, -- <leader>ld: diagram docked at the bottom
    })
    local lsp_ok, lf_lsp = pcall(require, "lf.lsp")
    if enable_lf and lsp_ok and lf_lsp.find_jar and not lf_lsp.find_jar() then
      vim.schedule(function() vim.cmd("LFLspInstall") end)
    end
  end
end

-- ============================================================================
-- Interactive Server Picker
-- ============================================================================

local function show_server_picker(callback)
  local selected = {}
  -- Restore previous selection if available, otherwise select all
  local prev = load_selection()
  if prev then
    for _, s in ipairs(all_servers) do
      selected[s.name] = vim.tbl_contains(prev, s.name)
    end
  else
    for _, s in ipairs(all_servers) do
      selected[s.name] = true
    end
  end

  local buf = vim.api.nvim_create_buf(false, true)

  local function render()
    local lines = {}
    for _, s in ipairs(all_servers) do
      local mark = selected[s.name] and "[x]" or "[ ]"
      table.insert(lines, string.format("  %s %-20s %-22s [%s]", mark, s.name, s.desc, s.via))
    end
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
  end

  render()

  local width = 64
  local height = #all_servers
  local win = vim.api.nvim_open_win(buf, true, {
    relative = 'editor',
    width = width,
    height = height,
    row = math.floor((vim.o.lines - height) / 2),
    col = math.floor((vim.o.columns - width) / 2),
    style = 'minimal',
    border = 'rounded',
    title = ' LSP Servers (<Space> toggle, <CR> confirm) ',
    title_pos = 'center',
  })

  local function finish()
    vim.api.nvim_win_close(win, true)
    vim.api.nvim_buf_delete(buf, { force = true })
    local result = {}
    for _, s in ipairs(all_servers) do
      if selected[s.name] then
        table.insert(result, s.name)
      end
    end
    callback(result)
  end

  vim.keymap.set('n', '<Space>', function()
    local line = vim.api.nvim_win_get_cursor(win)[1]
    if line >= 1 and line <= #all_servers then
      selected[all_servers[line].name] = not selected[all_servers[line].name]
      render()
    end
  end, { buffer = buf })

  vim.keymap.set('n', '<CR>', finish, { buffer = buf })
  vim.keymap.set('n', 'q', finish, { buffer = buf })
  vim.keymap.set('n', '<Esc>', finish, { buffer = buf })
end

-- ============================================================================
-- Apply: first-run picker or load saved selection
-- ============================================================================

local selection = load_selection()
if selection then
  apply_servers(selection)
else
  vim.schedule(function()
    show_server_picker(function(chosen)
      save_selection(chosen)
      apply_servers(chosen, true)

      -- Wait for all Mason installs to finish, then auto-restart
      local registry_ok, registry = pcall(require, 'mason-registry')
      if not registry_ok then
        vim.defer_fn(function() vim.cmd('restart') end, 2000)
        return
      end

      -- Count mason servers that actually need installing
      local mason_pending = 0
      local map_ok, mlc = pcall(require, 'mason-lspconfig')
      local pkg_map = (map_ok and mlc.get_mappings and mlc.get_mappings().lspconfig_to_package) or {}

      for _, s in ipairs(all_servers) do
        if s.via == "mason" and vim.tbl_contains(chosen, s.name) then
          local pkg_name = pkg_map[s.name] or s.name
          local ok, pkg = pcall(registry.get_package, pkg_name)
          if ok and not pkg:is_installed() then
            mason_pending = mason_pending + 1
          end
        end
      end

      if mason_pending == 0 then
        vim.defer_fn(function() vim.cmd('restart') end, 2000)
        return
      end

      local completed = 0
      local function on_done()
        completed = completed + 1
        if completed >= mason_pending then
          vim.defer_fn(function() vim.cmd('restart') end, 1000)
        end
      end
      registry:on('package:install:success', vim.schedule_wrap(on_done))
      registry:on('package:install:failed', vim.schedule_wrap(on_done))

      -- Safety timeout: restart after 5 minutes regardless
      vim.defer_fn(function()
        if completed < mason_pending then
          vim.cmd('restart')
        end
      end, 300000)
    end)
  end)
end

-- Re-run picker anytime
vim.api.nvim_create_user_command('LspServerSelect', function()
  show_server_picker(function(chosen)
    save_selection(chosen)
    apply_servers(chosen, true)
    vim.notify('LSP servers updated. Restart nvim for changes to take effect.')
  end)
end, { desc = 'Select LSP servers to install' })
