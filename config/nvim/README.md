# Neovim

This configuration targets Neovim 0.13 or newer and is meant to be a dependable editor on any machine, including over SSH and in small terminals. Opening a file never installs anything from the network. It uses Lazy for plugins, Mason for language servers and formatters, and Neovim's native Treesitter highlighting. Pickers use fzf-lua, which needs `fzf` on `PATH`. Plugin revisions are recorded in `lazy-lock.json`.

## Setup

On macOS, install the command-line dependencies and Xcode Command Line Tools before opening Neovim.

```sh
brew install neovim tree-sitter-cli ripgrep fd fzf mise
mise install
xcode-select --install # only if the Command Line Tools are missing
```

Rust editing also needs a Rust toolchain with `cargo`, `rustc`, and `rustfmt`. The dotfiles deployment maps this directory to `~/.config/nvim`.

Open `nvim` once and let the plugins install and the parsers compile. Then run `:MasonToolsInstall` if the machine should have language servers and formatters. Skip it on a server: only servers found on `PATH` are enabled, so editing works without them. Swift uses the `sourcekit-lsp` that ships with Xcode and formats with `swiftformat` (`brew install swiftformat`). Rustaceanvim owns the Rust language server, and emmylua_ls handles Lua (settings in `.emmyrc.json`). Python uses ty for types and Ruff for linting, import sorting, and formatting. ESLint and oxlint attach only in projects that configure them. JavaScript and TypeScript buffers get one server based on the nearest project markers: denols for Deno projects, the native TypeScript 7 server (`tsc --lsp`) when the project has no local TypeScript or a 7.x one, and ts_ls for projects pinned to older TypeScript.

## Browsing a repository

Space-e or `nvim .` opens the file tree. On screens of 110 columns or more it is a sidebar that stays open and previews each file in the main window as you move. On narrower ones it fills the screen, with the preview below, and closes when you open a file.

| Key in the tree | Action |
| --- | --- |
| `j` / `k` | Move; the preview follows |
| `l` or Enter / `h` | Open a file or folder / close the folder |
| `/` | Filter the whole tree by path; Enter returns to the tree at the match |
| Space-/ | Search file contents inside the folder under the cursor |
| `]g` / `[g` | Next / previous file with Git changes |
| `.` / Backspace | Make this folder the root / go up one level |
| `H` / `I` | Toggle dotfiles / ignored files |
| `Z` | Collapse everything |
| Ctrl-V / Ctrl-S | Open in a vertical / horizontal split |
| `a` `r` `m` `c` `d` | Add, rename, move, copy, delete |
| `?` / `q` | Show every key / close |

## Rust, Blood, Spock and Semguard

- **Rust**: rustaceanvim runs rust-analyzer, with Clippy on save through `cargo gc clippy` when `cargo-gc` is installed. crates.nvim completes and checks versions in `Cargo.toml`.
- **Blood**: `blood lsp` provides diagnostics, hover, definitions, symbols and folds. It has no completion, rename or formatting yet, so completion falls back to words in the buffer. The parser is pinned in `lua/plugins/treesitter.lua` with queries in `queries/blood/`. When bumping the pin, check those queries still match.
- **Spock**: the official plugin from the Spock repository provides highlighting and `spock lsp`, including formatting on save. It compiles its bundled parser the first time a `.spock` file opens.
- **Semguard**: projects with a `semguard.toml` are checked after each save and violations appear as diagnostics. `:Semguard` checks now and lists them in quickfix. A repository's `scripts/semguard.sh` is used when present, after `:Semguard` asks once for approval, and again if the script changes. Otherwise `semguard` from `PATH` runs. See `lua/semguard.lua`.

## Maintenance

Use `:Lazy restore` to return plugins to the committed revisions. Use `:Lazy update` for an intentional upgrade, then review and commit the lockfile. Installing or updating nvim-treesitter compiles the parsers listed in `lua/plugins/treesitter.lua`. After adding one to that list, run `:Lazy build nvim-treesitter`.

Use `:MasonToolsInstall` to install missing language servers and formatters, `:MasonToolsUpdate` to update them, and `:Mason` to browse them. The list lives in `lua/plugins/tools.lua`. The plugin lockfile does not pin those external tools or parser binaries.

Run `:checkhealth nvim-treesitter rustaceanvim conform lazy vim.lsp` after upgrades. Conform may report that the optional `prettier` fallback is missing when `prettierd` is available. Full `:checkhealth` also checks optional language providers and runtimes that this configuration does not require.

## Common keys

The leader is Space.

| Key | Action |
| --- | --- |
| Ctrl-P | Find files |
| `\` | Search file contents |
| Space-e | File tree with previews; press again to close (see below) |
| Space-E | Edit the current folder as text (oil; `:w` applies renames, moves and deletes) |
| Space-p | Yank history (`[y`/`]y` cycle after a put) |
| Space-u | Undo tree |
| Space-fm | Marks |
| `]h` / `[h` | Next / previous Git hunk |
| Space-hs, Space-hr, Space-hp | Stage, reset, preview hunk |
| Space-th | Toggle inlay hints |
| Space-tf | Toggle format on save |
| Space-y | Yank to the system clipboard |
| Q, `zq*`, gQ | Toggle a cursor here, add one at every match, restore the last set (`:help multicursor`) |
| Esc | Clear search highlights and extra cursors |
| Enter / Backspace | Grow / shrink the selection by syntax node |
| Ctrl-h/j/k/l | Move between windows, then tmux panes |
| Space-fr | Resume last picker |
| Space-ft | Find TODO, FIXME and similar comments |
| Space-S | Search and replace |
| `gd`, `gR`, `gi` | Definition, references, implementations (fzf-lua) |
| `grn`, `gra`, `grt`, `gO`, `K` | Neovim defaults: rename, code action, type definition, symbols, hover |
| Space-d | Line diagnostics |
| Space-r | Rust runnables, in Rust buffers |
| Space-R then t, l, e, d, m, p, c, o | Rust tests, rerun last test, explain error, full compiler message, expand macro, parent module, Cargo.toml, docs.rs |
| Space-xs | Semguard violations |
| `af`, `if`, `ac`, `ic` | Function and class text objects |

Folds come from the language server or Treesitter and start open. Diagnostics show as signs, with the full message under the cursor line. Swap files are on, so after a crash or dropped connection reopen the file and press `r` to recover. Formatting runs on save. Use `:ConformInfo` to inspect the formatter selected for the current buffer. `:w!!` expands to `:SudaWrite` for a privileged save.
