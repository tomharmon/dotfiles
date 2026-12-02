"""Keep AgentSync plugin discovery aligned with the legacy catalog."""

import json
from pathlib import Path
import unittest

import sync


ROOT = Path(__file__).resolve().parent.parent
REPOSITORY = ROOT.parent


class MarketplaceTests(unittest.TestCase):
    def test_plugin_sources_have_no_symlinks(self):
        # AgentSync rejects symlink entries anywhere inside a plugin source.
        for path in ROOT.rglob("*"):
            self.assertFalse(path.is_symlink(), str(path.relative_to(ROOT)))

    def test_plugins_expose_every_catalog_skill_once(self):
        manifest = json.loads(
            (REPOSITORY / ".claude-plugin/marketplace.json").read_text()
        )
        names = set()
        skills = []
        for plugin in manifest["plugins"]:
            self.assertNotIn(plugin["name"], names)
            names.add(plugin["name"])
            source = (REPOSITORY / plugin["source"]).resolve()
            self.assertTrue(source.is_relative_to(ROOT))
            self.assertTrue(source.is_dir())
            skills.extend(path.parent.name for path in source.glob("skills/*/SKILL.md"))
        self.assertEqual(len(skills), len(set(skills)))
        self.assertEqual(set(skills), {skill.name for skill in sync.load_catalog().values()})

    def test_agent_sync_and_legacy_sync_use_the_same_servers(self):
        servers = json.loads((ROOT / ".mcp.json").read_text())["mcpServers"]
        self.assertEqual(sync.load_servers(), servers)
        self.assertFalse((ROOT / "mcp/servers.json").exists())


if __name__ == "__main__":
    unittest.main()
