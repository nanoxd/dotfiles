"""Run the macOS command with only fake package managers on PATH."""

import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


ZUPG = Path(__file__).resolve().parents[1] / "bin/zupg"
STUB = """#!/bin/sh
[ "$PWD" = "$HOME" ] || exit 90
cmd="${0##*/} $*"
echo "$cmd" >> calls
case "$cmd" in
  "mise ls --global --json") echo "$TOOLS" ;;
  "brew outdated --json=v2") echo "$OUTDATED" ;;
  "brew upgrade --"*) [ "$HOMEBREW_NO_INSTALLED_DEPENDENTS_CHECK" = 1 ] || exit 91 ;;
  "cargo install --list") echo "$CRATES" ;;
esac
"""


@unittest.skipUnless(sys.platform == "darwin", "macOS only")
class UpgradeTests(unittest.TestCase):
    def invoke(self, tools=None, formulae=(), casks=(), crates="", failure=False, aliases=None):
        with tempfile.TemporaryDirectory() as scratch:
            home = Path(scratch).resolve()
            if aliases is not None:
                mapping = home / "dev/bootstrap/provisioning/tools/homebrew.json"
                mapping.parent.mkdir(parents=True)
                mapping.write_text(json.dumps(aliases))
            project = home / "project"
            project.mkdir()
            commands = ["brew", "mas", "rustup", "cargo-install-update", "cargo"]
            if tools is not None:
                commands.append("mise")
            for command in commands:
                stub = home / command
                stub.write_text(STUB)
                stub.chmod(0o755)
            env = dict(HOME=str(home), PATH=str(home), CRATES=crates,
                       TOOLS=json.dumps(tools), OUTDATED=json.dumps(dict(
                           formulae=formulae, casks=casks)))
            result = subprocess.run([ZUPG], env=env, cwd=project, capture_output=True)
            self.assertEqual(result.returncode != 0, failure, result.stderr)
            return (home / "calls").read_text().splitlines()

    def test_mixed_ownership(self):
        tools = {tool: [{"version": "1.2.3"}] for tool in (
            "bun", "mas", "delta", "pi", "task", "tree-sitter", "github:nanoxd/skl",
            "github:hatoo/oha", "github:pemistahl/grex", "arbitre", "tuist", "cargo:proximity-sort")}
        tools["fzf"] = [{"version": "system"}]
        formulae = [{"name": name} for name in (
            "oven-sh/bun/bun", "mas", "git-delta", "pi-coding-agent", "go-task",
            "tree-sitter-cli", "nanoxd/skl/skl", "oha", "grex", "fzf", "git")]
        formulae.append({"name": "fish", "pinned": True})
        calls = self.invoke(tools, formulae, [
            {"name": "arbitre"}, {"name": "tuist"}, {"name": "ghostty"}, {"name": "zed", "pinned": True}],
            "proximity-sort v1.0.0:\n    proximity-sort\nother v2.1.0:\n    other\nlocal v1.0.0 (/src):")
        self.assertEqual(calls, [
            "mise upgrade --global", "mise ls --global --json",
            "brew update", "brew outdated --json=v2", "brew upgrade --formula fzf git",
            "brew upgrade --cask ghostty", "brew cleanup --prune-prefix",
            "mise exec -- mas upgrade", "rustup update", "cargo install --list",
            "cargo install-update other"])

    def test_empty_lists_never_expand_to_all(self):
        calls = self.invoke({"bun": [{"version": "1.5.0"}]}, [{"name": "bun"}])
        self.assertFalse(any(cmd.startswith(("brew upgrade", "cargo install-update")) for cmd in calls))
        self.assertIn("mas upgrade", calls)

    def test_bootstrap_mapping_handles_tapped_formulae(self):
        calls = self.invoke({"github:example/tool": [{"version": "2"}]},
                            [{"name": "org/tap/client"}, {"name": "git"}],
                            aliases={"github:example/tool": "org/tap/client"})
        self.assertIn("brew upgrade --formula git", calls)

    def test_native(self):
        self.assertEqual(self.invoke(), [
            "brew update", "brew upgrade", "brew cleanup --prune-prefix",
            "mas upgrade", "rustup update", "cargo install-update -a"])

    def test_invalid_inventory_stops_before_brew(self):
        self.assertEqual(self.invoke("bad", failure=True),
                         ["mise upgrade --global", "mise ls --global --json"])


if __name__ == "__main__":
    unittest.main()
