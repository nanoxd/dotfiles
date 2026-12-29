-- Wide screens get a sidebar that stays open and previews into the main window as the cursor
-- moves. Narrow ones get the tree above its preview, full screen, closing once a file opens.
local function setup_explorer(opts)
  if vim.o.columns >= 110 then
    opts.layout = { preset = 'sidebar', preview = 'main', layout = { width = 36, min_width = 36 } }
    opts.win.list.keys['<Esc>'] = false -- Close with q or <leader>e, not by reflex
  else
    opts.layout = { preset = 'vertical', layout = { width = 0, min_width = 0, height = 0, min_height = 0 } }
    opts.jump = { close = true }
  end
  return require('snacks.picker.source.explorer').setup(opts)
end

return {
  -- File tree for finding your way around a repository. Oil stays for bulk renames and moves.
  'folke/snacks.nvim',
  lazy = true,
  init = function()
    -- Open directories in the tree, as in `nvim .` or `:e docs/`. Snacks can do this itself,
    -- but a sidebar opened during startup gets stretched across the screen, so wait a tick.
    vim.g.loaded_nvim_dir_plugin = 1
    local group = vim.api.nvim_create_augroup('UserExplorer', { clear = true })
    local function open_directory(event)
      local path = vim.api.nvim_buf_get_name(event.buf)
      if vim.bo[event.buf].buftype ~= '' or vim.fn.isdirectory(path) == 0 then return end
      require('snacks').bufdelete.delete(event.buf)
      require('snacks').explorer { cwd = path }
    end
    vim.api.nvim_create_autocmd('VimEnter', {
      group = group,
      callback = function()
        vim.schedule(function() open_directory { buf = vim.api.nvim_get_current_buf() } end)
        vim.api.nvim_create_autocmd('BufEnter', { group = group, callback = open_directory })
      end,
    })
  end,
  ---@module 'snacks'
  ---@type snacks.Config
  opts = {
    explorer = { replace_netrw = false },
    picker = {
      ui_select = false, -- fzf-lua handles vim.ui.select
      sources = {
        explorer = {
          config = setup_explorer,
          hidden = true, -- Show dotfiles such as .github; ignored files stay behind `I`
          exclude = { '.git', '.DS_Store' },
          win = {
            list = {
              keys = {
                -- Keep window navigation and the file picker working inside the tree.
                ['<c-j>'] = false,
                ['<c-k>'] = false,
                ['<c-p>'] = false,
              },
            },
          },
        },
      },
    },
  },
  keys = {
    { '<leader>e', function() require('snacks').explorer() end, desc = 'File tree' },
  },
}
