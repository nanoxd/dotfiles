# Nano's Dotfiles

Config for the tools I use every day on macOS: Fish, Neovim, tmux, Rex,
Hammerspoon, Karabiner, and Git. Borrow ideas rather than copying it wholesale.

## App configuration with mise

Use the bootstrap checkout's `make dotfiles-plan` and `make dotfiles`.
For a home already linked with dot, follow bootstrap's migration instructions
instead.

The `deploy/` directory holds native mise configuration. The base file
applies everywhere. Bootstrap selects the macos or omarchy environment,
adds personal or workstation when requested, and shares editor settings
between Macs and workstations. The gui layer covers personal and workstation.

Keep one literal declaration per line using the spelling in these files.
Bootstrap checks every destination before passing the declarations to mise.
Use `symlink` for shared paths, `symlink-each` with `manifest = "git"` for
mixed directories, and `copy` with `create_if_missing = true` for local defaults.
Keep hooks and templates out of deployment files.

## Updating macOS tools

Both Mac profiles link `~/.local/bin/zupg` to `~/.dotfiles/bin/zupg` so
noninteractive Zsh logins can find it without loading `.zshrc`.
Run `zupg` from any directory. It updates global mise tools within their
configured versions and skips their Homebrew and Cargo copies. Homebrew
still handles its other formulae and casks, including dependencies needed
by those packages. With no global mise tools, it uses the normal native
upgrades. It also updates App Store apps and Rust when available.

Run `zupg --report` to see installed Homebrew overlaps without updating
anything. Regular upgrades print the same inventory. Keep copies needed
by services or native dependencies. Neither mode uninstalls packages.

Run `/usr/bin/python3 -B tests/test_zupg.py` on macOS to check the upgrade
commands with temporary homes and fake package managers.

## Personal Mac history

After personal deployment, run `make dotfiles-history` from bootstrap to start
mise’s built-in `history-watch` service for Zed settings and Karabiner configuration.
Use `~/.bin/dot-history services status` to check it. Close both apps
before restoring settings. The wrapper uses a separate mise data directory
under `~/.local/share/bootstrap/dot-history`. These snapshots are local plaintext.
Keep credentials out of both files.

```sh
~/.bin/dot-history history
~/.bin/dot-history rollback --dry-run ~/.config/zed/settings.json
~/.bin/dot-history rollback ~/.config/zed/settings.json
~/.bin/dot-history undo
```

There is no default remote. Review all past snapshots before connecting a
dedicated private repository. Even manual mode publishes on first connection.
After connecting with `~/.bin/dot-history origin set "$PRIVATE_URL" --sync manual`,
use `~/.bin/dot-history sync` to exchange checkpoints and
`~/.bin/dot-history pull` to apply incoming edits. Never use the dotfiles
repository as the history destination. Run `python3 -B tests/test_dot_history.py`
to exercise rollback, undo and local sync in a disposable home.
