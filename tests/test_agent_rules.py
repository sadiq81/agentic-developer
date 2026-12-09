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
        for rel in ["Sources/App/Login.swift", "Package.swift", ".github/workflows/ci.yml"]:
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
    def run_hook(self, agent, file_path, cwd):
        event = {"hook_event_name": "PreToolUse", "tool_name": "Write", "cwd": cwd,
                 "tool_input": {"file_path": file_path, "content": "x"}}
        if agent:
            event["agent_type"] = agent
        out = subprocess.run([sys.executable, str(ROOT / "hooks" / "check-agent-write.py")], input=json.dumps(event),
                             capture_output=True, text=True, env={**os.environ, "CLAUDE_PLUGIN_ROOT": str(ROOT)})
        self.assertEqual(out.returncode, 0, out.stderr)
        return json.loads(out.stdout)["hookSpecificOutput"]["permissionDecision"] if out.stdout.strip() else "allow"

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

    def test_hook_survives_bad_input(self):
        out = subprocess.run([sys.executable, str(ROOT / "hooks" / "check-agent-write.py")], input="not json",
                             capture_output=True, text=True)
        self.assertEqual(out.returncode, 0)
        self.assertEqual(out.stdout, "")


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


if __name__ == "__main__":
    unittest.main()
