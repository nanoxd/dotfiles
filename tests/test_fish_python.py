from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


@unittest.skipUnless(shutil.which("fish"), "Fish required")
class FishPythonTests(unittest.TestCase):
    def test_fleet_does_not_shadow_bootstrap_or_active_virtualenv(self):
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp).resolve()
            conf = home / ".config/fish/conf.d"
            conf.mkdir(parents=True)
            source = Path(__file__).resolve().parents[1] / "config/fish/conf.d"
            for name in ("0.00_user_bin.fish", "zz_mise.fish"):
                shutil.copy(source / name, conf)
            fleet = home / ".local/bin"
            dedicated = home / ".local/share/bootstrap/mise-python/bin"
            venv = home / "venv/bin"
            for folder in (fleet, dedicated, venv):
                folder.mkdir(parents=True)
                for command in ("python3", "pip"):
                    (folder / command).symlink_to("/usr/bin/true")
            # Activation may emit nothing when shims are already on PATH.
            (fleet / "mise").symlink_to("/usr/bin/true")
            for mode in ("-lc", "-lic"):
                for active in (False, True):
                    env = dict(HOME=str(home), PATH="/usr/bin:/bin", TERM="dumb")
                    if active:
                        env.update(VIRTUAL_ENV=str(venv.parent), PATH=f"{venv}:/usr/bin:/bin")
                    output = subprocess.check_output(
                        [shutil.which("fish"), mode, "command -v python3; command -v pip"],
                        env=env, cwd=home, text=True)
                    expected = venv if active else dedicated
                    self.assertEqual(output.splitlines(), [str(expected / "python3"), str(expected / "pip")])
