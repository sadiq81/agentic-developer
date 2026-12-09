"""Which files each agent may change. Shared by the plugin's write hook and worktree-scope.py.

Roles:
  read-only   reviewer, security-compliance, ux-reviewer, planner, explorer, product, environment
  tests       tester, debugger: test code, fixtures and snapshots only
  docs        docs-writer: documentation and release texts only
  decisions   architecture-advisor: ADRs only
  any other agent (implementer, integrator, devops, data, maintenance, the lead) is unrestricted.

A project can add patterns in .claude/agent-kit.json at its root:
  {"testPaths": ["Sources/TestSupport/**"], "docsPaths": ["site/**"]}
"""
import fnmatch
import json
import re
from pathlib import Path, PurePosixPath

PREFIX = "agent-kit:"
ROLES = {
    **{name: "read-only" for name in (
        "reviewer", "security-compliance", "ux-reviewer", "planner", "explorer", "product", "environment")},
    "tester": "tests",
    "debugger": "tests",
    "docs-writer": "docs",
    "architecture-advisor": "decisions",
}

TEST_DIRS = {"test", "tests", "__tests__", "testing", "e2e", "fixtures", "__snapshots__", "__mocks__", "testdata"}
TEST_FILE = re.compile(
    r"(Tests?|Spec)\.swift$"
    r"|\.(test|spec)\.[cm]?[jt]sx?$"
    r"|_test\.(go|py|rb|swift|kt)$"
    r"|^test_.+\.py$"
    r"|^conftest\.py$"
    r"|Tests?\.(kt|java)$"
)
DOCS_FILE = re.compile(r"\.(md|mdx|rst|adoc)$|^(README|CHANGELOG|CONTRIBUTING)(\..*)?$", re.I)


def role_of(agent_type):
    """The role for an agent type such as 'agent-kit:tester' or 'tester'; None if unrestricted."""
    if not agent_type:
        return None
    name = agent_type[len(PREFIX):] if agent_type.startswith(PREFIX) else agent_type
    return ROLES.get(name)


def repo_root(path):
    """The nearest folder above path holding .git (a worktree's .git is a file). None if not in a repo."""
    p = Path(path).absolute()
    for candidate in [p, *p.parents]:
        if (candidate / ".git").exists():
            return candidate
    return None


def extra_patterns(root, key):
    try:
        data = json.loads((Path(root) / ".claude" / "agent-kit.json").read_text())
        return [str(x) for x in data.get(key, [])]
    except (OSError, ValueError, AttributeError):
        return []


def is_test_path(rel, root=None):
    parts = PurePosixPath(rel).parts
    if any(d.lower() in TEST_DIRS or d.endswith("Tests") or re.search(r"[-_]tests?$", d, re.I) for d in parts[:-1]):
        return True
    if parts and TEST_FILE.search(parts[-1]):
        return True
    return any(fnmatch.fnmatch(rel, pat) for pat in extra_patterns(root, "testPaths")) if root else False


def is_docs_path(rel, root=None):
    parts = PurePosixPath(rel).parts
    if parts and (parts[0] == "docs" or DOCS_FILE.search(parts[-1])):
        return True
    if rel.startswith("fastlane/metadata/"):
        return True
    return any(fnmatch.fnmatch(rel, pat) for pat in extra_patterns(root, "docsPaths")) if root else False


def is_decision_path(rel):
    return rel.startswith(("docs/adr/", "docs/decisions/"))


def check(role, rel, root=None):
    """Returns None if the change is allowed, otherwise the reason it isn't."""
    if role is None:
        return None
    if role == "read-only":
        return "this agent is read-only and may not change files"
    if role == "tests" and not is_test_path(rel, root):
        return f"this agent may only change test files, and {rel} isn't one"
    if role == "docs" and not is_docs_path(rel, root):
        return f"this agent may only change documentation, and {rel} isn't documentation"
    if role == "decisions" and not is_decision_path(rel):
        return f"this agent may only write ADRs in docs/adr/ or docs/decisions/, not {rel}"
    return None
