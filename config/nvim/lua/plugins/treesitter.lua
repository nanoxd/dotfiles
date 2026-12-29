-- Parsers and queries for Neovim's native Treesitter highlighting.
local parsers = {
  'bash',
  'blood',
  'c',
  'comment', -- Highlights TODO, FIXME and friends inside comments
  'css',
  'diff',
  'dockerfile',
  'fish',
  'git_config',
  'git_rebase',
  'gitcommit',
  'gitignore',
  'html',
  'javascript',
  'json',
  'just',
  'kotlin',
  'lua',
  'markdown',
  'markdown_inline',
  'python',
  'rust',
  'sql',
  'ssh_config',
  'swift',
  'toml',
  'tsx',
  'typescript',
  'yaml',
}

-- Blood is not in nvim-treesitter's list yet. Its queries live in queries/blood here because
-- the ones shipped with the grammar are written for Zed.
-- Register it while this file loads: on a new machine the build below runs before `init`.
vim.api.nvim_create_autocmd('User', {
  group = vim.api.nvim_create_augroup('UserParsers', { clear = true }),
  pattern = 'TSUpdate',
  callback = function()
    require('nvim-treesitter.parsers').blood = {
      install_info = {
        url = 'https://github.com/anomalyco/tree-sitter-blood',
        revision = '53868306130cb4039580b2d12bf9d57684f93ab8',
      },
    }
  end,
})

local install_dir = vim.fn.stdpath 'data' .. '/site'

return {
  'nvim-treesitter/nvim-treesitter',
  branch = 'main',
  lazy = false,
  dependencies = {
    { 'nvim-treesitter/nvim-treesitter-textobjects', branch = 'main' },
    'windwp/nvim-ts-autotag',
  },
  -- Compile parsers when the plugin is installed or updated, never while opening a file.
  -- After adding a parser above, run `:Lazy build nvim-treesitter`.
  build = function()
    if vim.fn.executable 'tree-sitter' == 0 then
      vim.notify('tree-sitter CLI not found; keeping the parsers already installed', vim.log.levels.WARN)
      return
    end
    local treesitter = require 'nvim-treesitter'
    treesitter.setup { install_dir = install_dir }
    treesitter.install(parsers):wait(300000)
    treesitter.update():wait(300000)
  end,
  config = function()
    require('nvim-treesitter').setup { install_dir = install_dir }
    vim.api.nvim_create_autocmd('FileType', {
      group = vim.api.nvim_create_augroup('UserTreesitter', { clear = true }),
      callback = function(event)
        local filetype = vim.bo[event.buf].filetype
        local language = vim.treesitter.language.get_lang(filetype)
        -- Keep ordinary filetype behavior for buffers without an installed parser.
        if not language then return end
        local ok, added = pcall(vim.treesitter.language.add, language)
        if not (ok and added) then return end
        if vim.treesitter.query.get(language, 'highlights') then vim.treesitter.start(event.buf, language) end
        if vim.treesitter.query.get(language, 'folds') then
          vim.wo[0][0].foldexpr = 'v:lua.vim.treesitter.foldexpr()'
        end
        if vim.treesitter.query.get(language, 'indents') then
          vim.bo[event.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end
      end,
    })

    require('nvim-treesitter-textobjects').setup {
      select = { lookahead = true },
    }
    local captures = {
      af = '@function.outer',
      ['if'] = '@function.inner',
      ac = '@class.outer',
      ic = '@class.inner',
    }
    for key, capture in pairs(captures) do
      vim.keymap.set(
        { 'x', 'o' },
        key,
        function() require('nvim-treesitter-textobjects.select').select_textobject(capture, 'textobjects') end,
        { desc = 'Select ' .. capture }
      )
    end

    require('nvim-ts-autotag').setup {}
  end,
}
