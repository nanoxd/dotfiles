"""Exercise the installed mise CLI without using any real settings or remote."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


@unittest.skipUnless(shutil.which("mise"), "requires mise")
class History(unittest.TestCase):
    def test_capture_restore_and_publish_only_selected_files(self):
        with tempfile.TemporaryDirectory() as directory:
            home = Path(directory).resolve()
            repo = Path(__file__).resolve().parents[1]
            (home / ".dotfiles").symlink_to(repo)
            root = home / ".local/share/bootstrap/dot-history/config"
            root.mkdir(parents=True)
            (root / "config.toml").symlink_to(repo / "history/config.toml")
            env = dict(HOME=str(home), PATH=os.environ["PATH"])

            def run(*args):
                return subprocess.check_output(args, cwd=home, text=True, env=env)

            def dot(*args):
                return run(repo / "bin/dot-history", *args)

            zed = home / ".config/zed/settings.json"
            for file in (zed, home / ".config/karabiner/karabiner.json", home / ".config/zed/private"):
                file.parent.mkdir(parents=True, exist_ok=True)
                file.write_text("{}")
            dot("apply")
            service = (root / "conf.d/watcher.toml").read_text()
            self.assertIn('builtin = "history-watch"', service)
            self.assertIn(f'MISE_STATE_DIR = "{root.parent}/state"', service)
            run(repo / "bin/dot-history", "services", "apply", "--dry-run", "mise-history")
            zed.write_text('{"font_size":14}')
            dot("watch", "--once")
            dot("rollback", "-y", zed)
            self.assertEqual(zed.read_text(), "{}")
            dot("undo", "-y")
            self.assertEqual(zed.read_text(), '{"font_size":14}')
            origin = home / "local.git"
            run("git", "init", "-q", "--bare", origin)
            dot("origin", "set", origin, "--sync", "manual", "--yes")
            dot("sync")
            tree = run("git", "--git-dir", origin, "ls-tree", "-r", "--name-only", "main")
            self.assertCountEqual([p for p in tree.splitlines() if p.startswith("home/")],
                                  ["home/.config/karabiner/karabiner.json", "home/.config/zed/settings.json"])


if __name__ == "__main__":
    unittest.main()
