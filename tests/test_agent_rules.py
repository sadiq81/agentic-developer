"""Tests for the agent file rules: path_policy, the write hook and worktree-scope.py."""
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCRIPTS = ROOT / "skills" / "worktree-workflow" / "scripts"
sys.path.insert(0, str(SCRIPTS))
import path_policy  # noqa: E402


def git(cwd, *args):
    env = {**os.environ, "GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@t", "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t@t"}
    return subprocess.run(["git", *args], cwd=cwd, env=env, capture_output=True, text=True, check=True).stdout


class PolicyTests(unittest.TestCase):
    def test_roles(self):
        self.assertEqual(path_policy.role_of("agent-kit:reviewer"), "read-only")
        self.assertEqual(path_policy.role_of("tester"), "tests")
        self.assertIsNone(path_policy.role_of("agent-kit:implementer"))
        self.assertIsNone(path_policy.role_of(None))

    def test_test_paths(self):
        for rel in ["AppTests/LoginTests.swift", "Tests/NetworkingTests/ConditionalRequestTests.swift",
                    "AppUITests/Flow.swift", "src/login.test.ts", "web/__tests__/a.tsx", "pkg/x_test.go",
                    "tests/test_api.py", "AppTests/__Snapshots__/LoginTests/test.png", "e2e/checkout.spec.ts"]:
            self.assertTrue(path_policy.is_test_path(rel), rel)
        for rel in ["Sources/App/Login.swift", "src/login.ts", "specs/Task-1.md", "Package.swift", "latest/notes.md"]:
            self.assertFalse(path_policy.is_test_path(rel), rel)

    def test_docs_paths(self):
        for rel in ["README.md", "docs/runbooks/restore.md", "docs/architecture/c4.png", "CHANGELOG.md",
                    "fastlane/metadata/da/release_notes.txt"]:
            self.assertTrue(path_policy.is_docs_path(rel), rel)
        for rel in ["Sources/App/Login.swift", "Package.swift", ".github/workflows/ci.yml", "agents/reviewer.md",
                    "skills/gdpr/SKILL.md", "CLAUDE.md", "specs/Task-1.md", "docs/adr/0001-x.md", "notes.md"]:
            self.assertFalse(path_policy.is_docs_path(rel), rel)

    def test_check(self):
        self.assertIsNotNone(path_policy.check("read-only", "README.md"))
        self.assertIsNone(path_policy.check("tests", "AppTests/A.swift"))
        self.assertIsNotNone(path_policy.check("tests", "Sources/A.swift"))
        self.assertIsNone(path_policy.check("decisions", "docs/adr/0001-x.md"))
        self.assertIsNotNone(path_policy.check("decisions", "Sources/A.swift"))
        self.assertIsNone(path_policy.check(None, "anything"))

    def test_project_patterns(self):
        with tempfile.TemporaryDirectory() as d:
            (Path(d) / ".claude").mkdir()
            (Path(d) / ".claude" / "agent-kit.json").write_text(json.dumps({"testPaths": ["Sources/TestSupport/**"]}))
            self.assertTrue(path_policy.is_test_path("Sources/TestSupport/Stub.swift", d))
            self.assertFalse(path_policy.is_test_path("Sources/App/Stub.swift", d))


class HookTests(unittest.TestCase):
    def raw_hook(self, stdin, plugin_root=ROOT):
        return subprocess.run([sys.executable, str(ROOT / "hooks" / "check-agent-write.py")], input=stdin,
                              capture_output=True, text=True, env={**os.environ, "CLAUDE_PLUGIN_ROOT": str(plugin_root)})

    def decision(self, out):
        if out.returncode == 2:
            return "block"
        self.assertEqual(out.returncode, 0, out.stderr)
        return json.loads(out.stdout)["hookSpecificOutput"]["permissionDecision"] if out.stdout.strip() else "allow"

    def run_hook(self, agent, file_path, cwd, plugin_root=ROOT):
        event = {"hook_event_name": "PreToolUse", "tool_name": "Write", "cwd": cwd,
                 "tool_input": {"file_path": file_path, "content": "x"}}
        if agent:
            event["agent_type"] = agent
        return self.decision(self.raw_hook(json.dumps(event), plugin_root))

    def test_hook(self):
        with tempfile.TemporaryDirectory() as d:
            git(d, "init", "-q")
            wt = Path(d) / ".claude" / "worktrees" / "Task-1"
            wt.mkdir(parents=True)
            (wt / ".git").write_text("gitdir: elsewhere\n")  # a worktree's .git is a file
            src, test = str(wt / "Sources" / "A.swift"), str(wt / "AppTests" / "ATests.swift")
            self.assertEqual(self.run_hook("agent-kit:tester", test, d), "allow")
            self.assertEqual(self.run_hook("agent-kit:tester", src, d), "deny")
            self.assertEqual(self.run_hook("agent-kit:debugger", src, d), "deny")
            self.assertEqual(self.run_hook("agent-kit:reviewer", test, d), "deny")
            self.assertEqual(self.run_hook("agent-kit:docs-writer", str(wt / "README.md"), d), "allow")
            self.assertEqual(self.run_hook("agent-kit:docs-writer", src, d), "deny")
            self.assertEqual(self.run_hook("agent-kit:implementer", src, d), "allow")
            self.assertEqual(self.run_hook(None, src, d), "allow")  # the lead

    def test_kit_agents_write_only_in_worktrees(self):
        with tempfile.TemporaryDirectory() as d, tempfile.TemporaryDirectory() as outside:
            git(d, "init", "-q")
            wt = Path(d) / ".claude" / "worktrees" / "Task-1"
            wt.mkdir(parents=True)
            (wt / ".git").write_text("gitdir: elsewhere\n")
            for agent in ["agent-kit:implementer", "integrator", "agent-kit:data", "devops", "maintenance",
                          "agent-kit:tester", "agent-kit:docs-writer"]:
                main_file = "AppTests/ATests.swift" if "tester" in agent else "README.md"
                self.assertEqual(self.run_hook(agent, str(Path(d) / main_file), d), "deny", agent)
            self.assertEqual(self.run_hook("agent-kit:implementer", str(wt / "Sources" / "A.swift"), d), "allow")
            self.assertEqual(self.run_hook("agent-kit:implementer", f"{outside}/scratch.txt", d), "allow")
            self.assertEqual(self.run_hook("Explore", str(Path(d) / "README.md"), d), "allow")  # not a kit agent
            self.assertEqual(self.run_hook(None, str(Path(d) / "README.md"), d), "allow")  # the lead

    def worktree(self, d):
        git(d, "init", "-q")
        wt = Path(d) / "repo"
        wt.mkdir()
        (wt / ".git").write_text("gitdir: elsewhere\n")
        return wt

    def test_paths_outside_the_repository_are_refused(self):
        with tempfile.TemporaryDirectory() as d, tempfile.TemporaryDirectory() as outside:
            wt = self.worktree(d)
            self.assertNotEqual(self.run_hook("agent-kit:tester", f"{outside}/test_payload.py", str(wt)), "allow")
            self.assertNotEqual(self.run_hook("agent-kit:docs-writer", f"{outside}/notes.md", str(wt)), "allow")
            self.assertNotEqual(self.run_hook("agent-kit:tester", str(wt / ".." / ".." / "x_test.py"), str(wt)), "allow")
            self.assertEqual(self.run_hook("agent-kit:implementer", f"{outside}/scratch.txt", str(wt)), "allow")

    def test_symlink_out_of_the_repository_is_refused(self):
        with tempfile.TemporaryDirectory() as d, tempfile.TemporaryDirectory() as outside:
            wt = self.worktree(d)
            (wt / "AppTests").mkdir()
            (wt / "AppTests" / "escape").symlink_to(outside)
            self.assertNotEqual(self.run_hook("agent-kit:tester", str(wt / "AppTests" / "escape" / "evil_test.py"), str(wt)), "allow")
            (wt / "AppTests" / "inside").symlink_to(wt / "AppTests")
            self.assertEqual(self.run_hook("agent-kit:tester", str(wt / "AppTests" / "inside" / "ATests.swift"), str(wt)), "allow")

    def test_malformed_input_blocks(self):
        for stdin in ["not json", "[]", json.dumps({"agent_type": "agent-kit:reviewer", "tool_input": "oops"}),
                      json.dumps({"agent_type": "agent-kit:tester", "tool_input": {}}),
                      json.dumps({"agent_type": "agent-kit:tester", "tool_input": {"file_path": 42}})]:
            self.assertEqual(self.decision(self.raw_hook(stdin)), "block", stdin)

    def test_missing_policy_blocks_restricted_agents_only(self):
        with tempfile.TemporaryDirectory() as d, tempfile.TemporaryDirectory() as empty_plugin:
            wt = self.worktree(d)
            self.assertEqual(self.run_hook("agent-kit:tester", str(wt / "AppTests" / "ATests.swift"), str(wt), empty_plugin), "block")
            self.assertEqual(self.run_hook(None, str(wt / "Sources" / "A.swift"), str(wt), empty_plugin), "allow")

    def test_subagent_without_a_name_blocks(self):
        with tempfile.TemporaryDirectory() as d:
            wt = self.worktree(d)
            event = {"agent_id": "a1b2", "cwd": str(wt), "tool_input": {"file_path": str(wt / "agents" / "reviewer.md")}}
            self.assertEqual(self.decision(self.raw_hook(json.dumps(event))), "block")
            for blank in ["", "   ", "\t"]:
                event["agent_type"] = blank
                self.assertEqual(self.decision(self.raw_hook(json.dumps(event))), "block", repr(blank))
            event["agent_type"] = " agent-kit:docs-writer "  # padded name: still the docs writer
            self.assertEqual(self.decision(self.raw_hook(json.dumps(event))), "deny")
            event["agent_type"] = "agent-kit:implementer"
            self.assertEqual(self.decision(self.raw_hook(json.dumps(event))), "allow")

    def test_git_metadata_is_off_limits(self):
        with tempfile.TemporaryDirectory() as d:
            git(d, "init", "-q")
            for agent, rel in [("agent-kit:tester", ".git/refs/heads/tests/example"),
                               ("agent-kit:docs-writer", ".git/README.md"),
                               ("agent-kit:tester", "Sources/.git/tests/x_test.py")]:
                self.assertEqual(self.run_hook(agent, str(Path(d) / rel), d), "deny", rel)
            # A worktree's metadata lives in the main checkout's git directory, outside the worktree.
            git(d, "commit", "-q", "--allow-empty", "-m", "i")
            git(d, "worktree", "add", "-q", "-b", "t1", ".claude/worktrees/t1")
            wt = Path(d) / ".claude" / "worktrees" / "t1"
            meta = Path(d) / ".git" / "worktrees" / "t1" / "tests" / "x_test.py"
            self.assertNotEqual(self.run_hook("agent-kit:tester", str(meta), str(wt)), "allow")

    def test_governing_files_are_off_limits(self):
        with tempfile.TemporaryDirectory() as d:
            wt = self.worktree(d)
            for rel in ["agents/reviewer.md", "skills/agent-security/SKILL.md", "CLAUDE.md", "specs/Task-1.md",
                        "docs/adr/0001-x.md", "hooks/hooks.json", ".claude/settings.json", ".github/workflows/ci.yml",
                        "templates/CLAUDE.md", "notes.md"]:
                self.assertEqual(self.run_hook("agent-kit:docs-writer", str(wt / rel), str(wt)), "deny", rel)
            self.assertEqual(self.run_hook("agent-kit:tester", str(wt / "skills" / "x" / "tests" / "a_test.py"), str(wt)), "deny")
            for rel in ["README.md", "docs/runbooks/restore.md", "Sources/Feature/README.md", "fastlane/metadata/da/release_notes.txt"]:
                self.assertEqual(self.run_hook("agent-kit:docs-writer", str(wt / rel), str(wt)), "allow", rel)


class ScopeTests(unittest.TestCase):
    def test_scope(self):
        with tempfile.TemporaryDirectory() as d:
            git(d, "init", "-q", "-b", "main")
            (Path(d) / "Sources").mkdir()
            (Path(d) / "Sources" / "A.swift").write_text("a")
            git(d, "add", ".")
            git(d, "commit", "-qm", "init")
            start = git(d, "rev-parse", "HEAD").strip()
            scope = [sys.executable, str(SCRIPTS / "worktree-scope.py"), d]

            self.assertEqual(subprocess.run([*scope, "--role", "reviewer"], capture_output=True).returncode, 0)
            (Path(d) / "AppTests").mkdir()
            (Path(d) / "AppTests" / "ATests.swift").write_text("t")
            self.assertEqual(subprocess.run([*scope, "--role", "tester"], capture_output=True).returncode, 0)
            self.assertEqual(subprocess.run([*scope, "--role", "reviewer"], capture_output=True).returncode, 1)
            git(d, "add", ".")
            git(d, "commit", "-qm", "tests")
            (Path(d) / "Sources" / "A.swift").write_text("changed by shell")
            out = subprocess.run([*scope, "--role", "tester", "--since", start], capture_output=True, text=True)
            self.assertEqual(out.returncode, 1)
            self.assertIn("Sources/A.swift", out.stdout)
            self.assertEqual(subprocess.run([*scope, "--role", "implementer"], capture_output=True).returncode, 0)

    def test_renaming_a_protected_file_is_caught(self):
        with tempfile.TemporaryDirectory() as d:
            git(d, "init", "-q", "-b", "main")
            (Path(d) / "agents").mkdir()
            (Path(d) / "agents" / "reviewer.md").write_text("You review code.\n")
            git(d, "add", ".")
            git(d, "commit", "-qm", "init")
            start = git(d, "rev-parse", "HEAD").strip()
            scope = [sys.executable, str(SCRIPTS / "worktree-scope.py"), d, "--role", "docs-writer"]

            git(d, "mv", "agents/reviewer.md", "README.md")  # staged, not committed
            out = subprocess.run(scope, capture_output=True, text=True)
            self.assertEqual(out.returncode, 1, out.stdout)
            self.assertIn("agents/reviewer.md", out.stdout)

            git(d, "commit", "-qm", "rename")  # committed
            out = subprocess.run([*scope, "--since", start], capture_output=True, text=True)
            self.assertEqual(out.returncode, 1, out.stdout)
            self.assertIn("agents/reviewer.md", out.stdout)

    def scope_repo(self, d):
        git(d, "init", "-q", "-b", "main")
        (Path(d) / "agents").mkdir()
        (Path(d) / "agents" / "reviewer.md").write_text("You review code.\n")
        (Path(d) / "hooks").mkdir()
        (Path(d) / "hooks" / "check.sh").write_text("#!/bin/sh\n")
        git(d, "add", ".")
        git(d, "commit", "-qm", "init")
        return [sys.executable, str(SCRIPTS / "worktree-scope.py"), d, "--role", "docs-writer"]

    def test_unusual_git_changes_are_caught(self):
        cases = {
            "mode change": lambda d: os.chmod(Path(d) / "hooks" / "check.sh", 0o755),
            "file replaced by a symlink": lambda d: (os.remove(Path(d) / "agents" / "reviewer.md"),
                                                     os.symlink("/etc/hosts", Path(d) / "agents" / "reviewer.md")),
            "case-only rename": lambda d: (git(d, "mv", "agents/reviewer.md", "agents/tmp.md"),  # two steps, so it also
                                            git(d, "mv", "agents/tmp.md", "agents/Reviewer.md")),  # works on macOS
            "unusual file name": lambda d: (Path(d) / "agents" / "ny \u00e6ndring \"x\".md").write_text("x"),
        }
        for name, change in cases.items():
            with self.subTest(name), tempfile.TemporaryDirectory() as d:
                scope = self.scope_repo(d)
                start = git(d, "rev-parse", "HEAD").strip()
                change(d)
                out = subprocess.run(scope, capture_output=True, text=True)
                self.assertEqual(out.returncode, 1, out.stdout)
                self.assertIn("agents/" if name != "mode change" else "hooks/check.sh", out.stdout)
                git(d, "add", "-A")
                git(d, "commit", "-qm", name)
                out = subprocess.run([*scope, "--since", start], capture_output=True, text=True)
                self.assertEqual(out.returncode, 1, (name, out.stdout))

    def test_unusual_file_names_are_reported_raw(self):
        with tempfile.TemporaryDirectory() as d:
            scope = self.scope_repo(d)
            (Path(d) / "agents" / "\u00e6\u00f8\u00e5.md").write_text("x")
            out = subprocess.run(scope, capture_output=True, text=True)
            self.assertIn("agents/\u00e6\u00f8\u00e5.md", out.stdout)

    def test_changes_in_the_main_checkout_are_caught(self):
        with tempfile.TemporaryDirectory() as d:
            git(d, "init", "-q", "-b", "main")
            (Path(d) / "a.txt").write_text("a")
            git(d, "add", ".")
            git(d, "commit", "-qm", "init")
            git(d, "worktree", "add", "-q", "-b", "t1", ".claude/worktrees/t1")
            wt = str(Path(d) / ".claude" / "worktrees" / "t1")
            for role in ["implementer", "tester"]:
                out = subprocess.run([sys.executable, str(SCRIPTS / "worktree-scope.py"), wt, "--role", role], capture_output=True, text=True)
                self.assertEqual(out.returncode, 0, (role, out.stdout))  # the worktree inside isn't a change
            (Path(d) / "a.txt").write_text("changed in the main checkout")
            for role in ["implementer", "tester"]:
                out = subprocess.run([sys.executable, str(SCRIPTS / "worktree-scope.py"), wt, "--role", role], capture_output=True, text=True)
                self.assertEqual(out.returncode, 1, (role, out.stdout))
                self.assertIn("a.txt", out.stdout)

if __name__ == "__main__":
    unittest.main()
