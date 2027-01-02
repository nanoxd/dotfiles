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
  "brew list --formula --full-name") echo "$INSTALLED" ;;
  "brew list --cask --full-name") echo "$CASKS" ;;
  "brew outdated --json=v2") echo "$OUTDATED" ;;
  "brew upgrade --"*) [ "$HOMEBREW_NO_INSTALLED_DEPENDENTS_CHECK" = 1 ] || exit 91 ;;
  "cargo install --list") echo "$CRATES" ;;
esac
"""


@unittest.skipUnless(sys.platform == "darwin", "macOS only")
class UpgradeTests(unittest.TestCase):
    def invoke(self, tools=None, formulae=(), casks=(), crates="", failure=False, aliases=None,
               installed="", installed_casks="", report=False, providers=None):
        with tempfile.TemporaryDirectory() as scratch:
            home = Path(scratch).resolve()
            if aliases is not None:
                mapping = home / "dev/bootstrap/provisioning/tools/homebrew.json"
                mapping.parent.mkdir(parents=True)
                mapping.write_text(json.dumps(aliases))
            if providers:
                directory = home / "dev/bootstrap/provisioning/tools"
                directory.mkdir(parents=True, exist_ok=True)
                (directory / "providers.json").write_text(json.dumps(providers))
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
                       INSTALLED=installed, CASKS=installed_casks, TOOLS=json.dumps(tools), OUTDATED=json.dumps(dict(
                           formulae=formulae, casks=casks)))
            result = subprocess.run([ZUPG, "--report"] if report else [ZUPG], env=env, cwd=project, capture_output=True)
            self.assertEqual(result.returncode != 0, failure, result.stderr)
            self.stdout = result.stdout.decode()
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
            "mise ls --global --json", "mise upgrade --global", "mise ls --global --json",
            "brew update", "brew list --formula --full-name", "brew list --cask --full-name",
            "brew outdated --json=v2", "brew upgrade --formula fzf git",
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

    def test_consolidated_provider_alias_takes_precedence(self):
        calls = self.invoke({"github:example/tool": [{"version": "2"}]},
                            [{"name": "org/tap/client"}, {"name": "git"}],
                            aliases={"github:example/tool": "old"},
                            providers={"formulae": {"github:example/tool": "org/tap/client"},
                                       "casks": {}, "crates": {}})
        self.assertIn("brew upgrade --formula git", calls)

    def test_older_checkout_still_skips_migrated_tools(self):
        tools = {name: [{"version": "1"}] for name in (
            "amp", "github:leostera/cargo-gc", "cargo:cargo-update", "cargo:cargo-outdated", "bun")}
        names = ["ampcode/tap/ampcode", "cargo-gc", "cargo-update", "cargo-outdated", "bun", "git"]
        calls = self.invoke(tools, [{"name": name} for name in names], aliases={"delta": "git-delta"},
                            installed="ampcode/tap/ampcode", crates="cargo-gc v0.2:\nother v1:")
        self.assertIn("brew upgrade --formula git", calls)
        self.assertIn("cargo install-update other", calls)
        self.assertIn("ampcode/tap/ampcode", self.stdout)

    def test_report_includes_current_packages_without_upgrades(self):
        calls = self.invoke({"bun": [{"version": "1"}], "tuist": [{"version": "4"}],
                             "git": [{"version": "system"}], "amp": [{"version": "2", "installed": False}]},
                            installed="oven-sh/bun/bun\ngit\nampcode", installed_casks="tuist\nclaude", report=True)
        self.assertEqual(calls, ["mise ls --global --json", "brew list --formula --full-name",
                                 "brew list --cask --full-name"])
        self.assertIn("oven-sh/bun/bun, tuist", self.stdout)
        for name in ("git", "ampcode", "claude"):
            self.assertNotIn(name, self.stdout)

    def test_renamed_cask_and_crate_from_bootstrap(self):
        calls = self.invoke({"tool": [{"version": "1"}]}, casks=[{"name": "app"}, {"name": "other"}],
                            crates="cli v1:\nother v2:", providers={"casks": {"tool": "org/tap/app"},
                                                                  "crates": {"tool": "cli"}})
        self.assertIn("brew upgrade --cask other", calls)
        self.assertIn("cargo install-update other", calls)

    def test_native(self):
        self.assertEqual(self.invoke(), [
            "brew update", "brew upgrade", "brew cleanup --prune-prefix",
            "mas upgrade", "rustup update", "cargo install-update -a"])

    def test_only_excludes_installed_bootstrap_downloads_and_amp_pins(self):
        pin = dict(version="1.2.3", requested_version="1.2.3", installed=True,
                   source={"path": "/conf.d/bootstrap-ack.toml"})
        calls = self.invoke({
            "http:ack": [pin],
            "amp": [dict(pin, source={"path": "/conf.d/bootstrap-amp.toml"})],
            "http:custom": [dict(pin, source={"path": "/config.toml"})],
            "http:missing": [dict(pin, installed=False)],
            "http:rolling": [dict(pin, requested_version="latest")],
            "node": [pin],
        })
        self.assertEqual(calls[1], "mise upgrade --global --exclude amp --exclude http:ack")

    def test_invalid_inventory_stops_before_brew(self):
        self.assertEqual(self.invoke("bad", failure=True),
                         ["mise ls --global --json"])


if __name__ == "__main__":
    unittest.main()
