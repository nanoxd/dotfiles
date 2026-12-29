return {
  {
    'mrcjkb/rustaceanvim',
    version = '^9', -- Neovim 0.12+
    lazy = false, -- This plugin is already lazy
    init = function()
      vim.g.rustaceanvim = {
        server = {
          on_attach = function(_, bufnr)
            local function map(lhs, command, desc)
              vim.keymap.set('n', lhs, '<cmd>RustLsp ' .. command .. '<cr>', { buffer = bufnr, desc = desc })
            end
            map('<leader>r', 'runnables', 'Rust runnables')
            map('<leader>Rt', 'testables', 'Rust tests')
            map('<leader>Rl', '! testables', 'Rerun last Rust test')
            map('<leader>Re', 'explainError', 'Explain Rust error')
            map('<leader>Rd', 'renderDiagnostic', 'Show full compiler message')
            map('<leader>Rm', 'expandMacro', 'Expand macro')
            map('<leader>Rp', 'parentModule', 'Go to parent module')
            map('<leader>Rc', 'openCargo', 'Open Cargo.toml')
            map('<leader>Ro', 'openDocs', 'Open docs.rs')
          end,
          default_settings = {
            ['rust-analyzer'] = {
              -- Clippy on save, through cargo gc where installed so build artifacts stay bounded.
              check = vim.fn.executable 'cargo-gc' == 1 and {
                overrideCommand = {
                  'cargo',
                  'gc',
                  'clippy',
                  '--workspace',
                  '--all-targets',
                  '--message-format=json-diagnostic-rendered-ansi',
                },
              } or { command = 'clippy' },
            },
          },
        },
      }
    end,
  },
  {
    'saecki/crates.nvim', -- Versions, features and updates in Cargo.toml
    event = 'BufRead Cargo.toml',
    opts = { lsp = { enabled = true, actions = true, completion = true, hover = true } },
  },
}
