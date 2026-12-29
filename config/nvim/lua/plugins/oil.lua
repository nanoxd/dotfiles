return {
  'stevearc/oil.nvim',
  dependencies = { 'nvim-tree/nvim-web-devicons' },
  cmd = 'Oil',
  ---@module 'oil'
  ---@type oil.SetupOpts
  opts = {
    default_file_explorer = false, -- Directories open in the tree (explorer.lua)
    skip_confirm_for_simple_edits = true,
    keymaps = {
      -- Keep window navigation and the file picker working inside the explorer.
      ['<C-h>'] = false,
      ['<C-l>'] = false,
      ['<C-p>'] = false,
      ['gp'] = 'actions.preview',
      ['gR'] = 'actions.refresh',
    },
    view_options = {
      is_always_hidden = function(name) return name == '.DS_Store' end,
    },
  },
  keys = {
    { '<leader>E', '<cmd>Oil<cr>', desc = 'Edit folder as text' },
  },
}
