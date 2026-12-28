# Nano's Dotfiles

Config for the tools I use every day on macOS: Fish, Neovim, tmux, Rex,
Hammerspoon, Karabiner, and Git. Borrow ideas rather than copying it wholesale.

## App configuration with mise

Use the bootstrap checkout's `make dotfiles-plan` and `make dotfiles`.
For a home already linked with dot, follow bootstrap's migration instructions
instead. Running `dot link` after migration can move the new directories aside.

`deploy.tsv` lists profiles, mode, source and destination relative to home.
Separate the four columns with tabs. Use `all` for shared tools, `mac` for
both Mac profiles, or comma-separated profile names. The worker and
workstation profiles leave Omarchy shell and desktop defaults alone.

- `link` points a file or directory at this checkout.
- `files` links individual Git-indexed files and leaves siblings local.
- `seed` copies defaults once. Later edits stay local. Update the source
  separately when a new default should apply to future installations.

## Legacy setup

```sh
git clone git@github.com:nanoxd/dotfiles.git ~/.dotfiles
cargo install dot
cd ~/.dotfiles && dot link
mise install
```

`.mappings` lists every symlink. `config/` becomes `~/.config`, and
`.gitignore` opts in the tools that are tracked there. `SHELLS.md` covers shell
setup and `config/nvim/README.md` covers Neovim.
