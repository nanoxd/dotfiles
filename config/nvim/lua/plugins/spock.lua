return {
  -- The official plugin lives inside the Spock repository. It provides highlighting,
  -- `spock lsp`, and builds its parser from the bundled grammar on first use.
  'leostera/spock',
  lazy = false,
  config = function(plugin)
    local dir = plugin.dir .. '/editors/spock.nvim'
    vim.opt.rtp:append(dir)
    dofile(dir .. '/plugin/spock.lua')
  end,
}
