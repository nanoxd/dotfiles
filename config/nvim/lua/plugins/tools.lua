return {
  {
    'mason-org/mason.nvim',
    opts = {
      ui = { icons = { package_installed = '✓', package_pending = '➜', package_uninstalled = '✗' } },
    },
  },
  {
    'WhoIsSethDaniel/mason-tool-installer.nvim',
    dependencies = { 'mason-org/mason.nvim' },
    -- Nothing downloads on its own: run `:MasonToolsInstall` once on a new machine.
    cmd = { 'MasonToolsInstall', 'MasonToolsInstallSync', 'MasonToolsUpdate', 'MasonToolsUpdateSync' },
    opts = {
      ensure_installed = {
        -- Formatters
        'prettierd',
        'stylua',
        -- Language servers, enabled in lsp/lspconfig.lua
        'css-lsp',
        'deno',
        'emmylua_ls',
        'eslint-lsp',
        'html-lsp',
        'oxlint',
        'ruff',
        'rust-analyzer',
        'tailwindcss-language-server',
        'tsc',
        'ty',
        'typescript-language-server',
      },
      run_on_start = false,
      integrations = { ['mason-lspconfig'] = false, ['mason-null-ls'] = false, ['mason-nvim-dap'] = false },
    },
  },
}
