# Nano's Dotfiles

Config for the tools I use every day on macOS: Fish, Neovim, tmux, Rex,
Hammerspoon, Karabiner, and Git. Borrow ideas rather than copying it wholesale.

## App configuration with mise

Use the bootstrap checkout's `make dotfiles-plan` and `make dotfiles`.
For a home already linked with dot, follow bootstrap's migration instructions
instead. Running `dot link` after migration can move the new directories aside.

The `deploy/` directory holds native mise configuration. The base file
applies everywhere. Bootstrap selects the macos or omarchy environment,
adds personal or workstation when requested, and shares editor settings
between Macs and workstations. The gui layer covers personal and workstation.

Keep one literal declaration per line using the spelling in these files.
Bootstrap checks every destination before passing the declarations to mise.
Use `symlink` for shared paths, `symlink-each` with `manifest = "git"` for
mixed directories, and `copy` with `create_if_missing = true` for local defaults.
Keep hooks and templates out of deployment files.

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

## Updating macOS tools

Both Mac profiles link `~/.local/bin/zupg` to `~/.dotfiles/bin/zupg` so
noninteractive Zsh logins can find it without loading `.zshrc`.
Run `zupg` from any directory. It updates global mise tools within their
configured versions and skips their Homebrew and Cargo copies. Homebrew
still handles its other formulae and casks, including dependencies needed
by those packages. With no global mise tools, it uses the normal native
upgrades. It also updates App Store apps and Rust when available.

Run `/usr/bin/python3 -B tests/test_zupg.py` on macOS to check the upgrade
commands with temporary homes and fake package managers.
