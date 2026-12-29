-- Prose wraps at words and gets spell checking. Code stays unwrapped.
vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('UserProse', { clear = true }),
  pattern = { 'gitcommit', 'markdown', 'text' },
  callback = function()
    vim.wo[0][0].wrap = true
    vim.wo[0][0].linebreak = true
    vim.wo[0][0].spell = true
  end,
})

vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('UserIndentation', { clear = true }),
  pattern = { 'blood', 'rust', 'spock' },
  callback = function()
    vim.bo.expandtab = true
    vim.bo.tabstop = 4
    vim.bo.softtabstop = 4
    vim.bo.shiftwidth = 4
  end,
})
