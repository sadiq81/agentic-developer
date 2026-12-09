"""Tests for scripts/validate-kit.py: each test breaks a copy of the kit in one way and checks the
validator reports it, and that the real kit passes."""
import json
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
VALIDATOR = ROOT / "scripts" / "validate-kit.py"


def validate(root, *args):
    out = subprocess.run([sys.executable, str(VALIDATOR), "--root", str(root), *args], capture_output=True, text=True)
    return out.returncode, out.stdout


class ValidatorTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.kit = Path(self.tmp.name) / "kit"
        shutil.copytree(ROOT, self.kit, ignore=shutil.ignore_patterns(".git", "__pycache__"))

    def tearDown(self):
        self.tmp.cleanup()

    def edit(self, rel, old, new, count=1):
        path = self.kit / rel
        text = path.read_text()
        self.assertIn(old, text, f"fixture setup: {old!r} not in {rel}")
        path.write_text(text.replace(old, new, count))

    def assertReports(self, *fragments, args=()):
        code, out = validate(self.kit, *args)
        self.assertEqual(code, 1, out)
        for fragment in fragments:
            self.assertIn(fragment, out)

    def version(self):
        return json.loads((self.kit / ".claude-plugin" / "plugin.json").read_text())["version"]

    def test_real_kit_passes(self):
        code, out = validate(self.kit)
        self.assertEqual(code, 0, out)

    def test_missing_version(self):
        path = self.kit / ".claude-plugin" / "plugin.json"
        data = json.loads(path.read_text())
        del data["version"]
        path.write_text(json.dumps(data))
        self.assertReports("version is required")

    def test_version_without_changelog_section(self):
        self.edit("CHANGELOG.md", f"## {self.version()}\n", "## 9.9.9\n")
        self.assertReports("has no '## ")

    def test_tag_mismatch(self):
        self.assertReports("doesn't match version", args=("--tag", "v99.0.0"))
        code, out = validate(self.kit, "--tag", f"v{self.version()}")
        self.assertEqual(code, 0, out)

    def test_version_in_marketplace(self):
        path = self.kit / ".claude-plugin" / "marketplace.json"
        data = json.loads(path.read_text())
        data["plugins"][0]["version"] = "1.0.0"
        path.write_text(json.dumps(data))
        self.assertReports("set the version in plugin.json only")

    def test_agent_without_tools(self):
        self.edit("agents/tester.md", "tools: Read, Grep, Glob, Bash, Write, Edit, Skill\n", "")
        self.assertReports("tester.md: needs an explicit tools list")

    def test_agent_without_max_turns(self):
        self.edit("agents/tester.md", "maxTurns: 60\n", "")
        self.assertReports("tester.md: needs maxTurns")

    def test_max_turns_out_of_range(self):
        self.edit("agents/tester.md", "maxTurns: 60", "maxTurns: 1000")
        self.assertReports("maxTurns 1000 is outside")

    def test_unknown_tool(self):
        self.edit("agents/reviewer.md", "tools: Read,", "tools: Raed,")
        self.assertReports("unknown tool 'Raed'")

    def test_read_only_agent_with_write_tool(self):
        self.edit("agents/planner.md", "tools: Read,", "tools: Write, Read,")
        self.assertReports("planner.md: is read-only but has ['Write']")

    def test_missing_skill_tool(self):
        self.edit("agents/explorer.md", ", Skill\n", "\n")
        self.assertReports("explorer.md: needs the Skill tool")

    def test_isolation_worktree(self):
        self.edit("agents/implementer.md", "maxTurns: 100\n", "maxTurns: 100\nisolation: worktree\n")
        self.assertReports("isolation: worktree branches from the default branch")

    def test_preloaded_skill_missing(self):
        self.edit("agents/implementer.md", "agent-kit:testing-strategy", "agent-kit:testing-strategi")
        self.assertReports("preloads 'agent-kit:testing-strategi'")

    def test_skill_name_mismatch(self):
        self.edit("skills/gdpr/SKILL.md", "name: gdpr", "name: GDPR")
        self.assertReports("must equal the folder name 'gdpr'")

    def test_description_with_angle_brackets(self):
        self.edit("skills/gdpr/SKILL.md", "description: ", "description: <tag> ")
        self.assertReports("description must not contain angle brackets")

    def test_placeholder_comment(self):
        (self.kit / "agents" / "devops.md").write_text((self.kit / "agents" / "devops.md").read_text() + "\n<!-- Placeholder: x -->\n")
        self.assertReports("devops.md: contains a <placeholder>")

    def test_broken_link(self):
        (self.kit / "skills" / "gdpr" / "SKILL.md").write_text((self.kit / "skills" / "gdpr" / "SKILL.md").read_text() + "\nSee [this](nowhere.md).\n")
        self.assertReports("broken link to nowhere.md")

    def test_readme_missing_skill_and_agent(self):
        self.edit("README.md", "agent-security, ", "")
        text = (self.kit / "README.md").read_text()
        (self.kit / "README.md").write_text(re.sub(r"^\| tester \|.*\n", "", text, flags=re.M))
        self.assertReports("doesn't list the skill agent-security", "doesn't list the agent tester")

    def test_third_party_without_licence(self):
        (self.kit / "skills" / "humanizer" / "LICENSE").unlink()
        self.assertReports("humanizer: a copied third-party skill needs its licence file")

    def test_hook_script_missing(self):
        (self.kit / "hooks" / "session-start.sh").unlink()
        self.assertReports("runs hooks/session-start.sh, which doesn't exist")


if __name__ == "__main__":
    unittest.main()
