"""Which files each agent may change. Shared by the plugin's write hook and worktree-scope.py.

Roles:
  read-only   reviewer, security-compliance, ux-reviewer, planner, explorer, product, environment
  tests       tester, debugger: test code, fixtures and snapshots only
  docs        docs-writer: README, CHANGELOG and CONTRIBUTING files, docs/ (except ADRs) and store texts
  decisions   architecture-advisor: ADRs only
  any other agent (implementer, integrator, devops, data, maintenance, the lead) is unrestricted.

Every kit agent, restricted or not, writes only inside a linked worktree, never in the main checkout:
the lead creates a worktree for each task and hands its path over. The lead itself is exempt.

A project can add patterns in .claude/agent-kit.json at its root:
  {"testPaths": ["Sources/TestSupport/**"], "docsPaths": ["site/**"]}

No restricted agent may change the files that govern agents and the workflow (agents, skills, hooks,
templates, Claude settings, CI, CLAUDE.md, AGENTS.md, specs) or git's own metadata (any .git folder,
and the repository's real git directories), whatever its role otherwise allows.
"""
import fnmatch
import json
import os
import re
import subprocess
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
DOCS_NAME = re.compile(r"^(README|CHANGELOG|CONTRIBUTING)(\.[A-Za-z0-9]+)?$", re.I)
GOVERNING_DIRS = ("agents/", "skills/", "hooks/", "templates/", ".claude/", ".claude-plugin/", ".github/", "specs/")
GOVERNING_NAMES = {"CLAUDE.md", "AGENTS.md", "CLAUDE.local.md"}
DECISION_DIRS = ("docs/adr/", "docs/decisions/")
UNRESTRICTED_KIT_AGENTS = {"implementer", "integrator", "devops", "data", "maintenance"}


def role_of(agent_type):
    """The role for an agent type such as 'agent-kit:tester' or 'tester'; None if unrestricted."""
    agent_type = (agent_type or "").strip()
    if not agent_type:
        return None
    name = agent_type[len(PREFIX):] if agent_type.startswith(PREFIX) else agent_type
    return ROLES.get(name)


def is_kit_agent(agent_type):
    """True for the kit's own agents, which may only write in a task worktree."""
    agent_type = (agent_type or "").strip()
    name = agent_type[len(PREFIX):] if agent_type.startswith(PREFIX) else agent_type
    return name in ROLES or name in UNRESTRICTED_KIT_AGENTS


def is_main_checkout(repo):
    """True when repo is a main checkout (its .git is a folder); a linked worktree's .git is a file."""
    return (Path(repo) / ".git").is_dir()


MAIN_CHECKOUT = ("kit agents write only in the task worktree the lead gave them, not in the main checkout; "
                 "ask the lead for a worktree")


def repo_root(path):
    """The nearest folder above path holding .git (a worktree's .git is a file). None if not in a repo."""
    p = Path(path).absolute()
    for candidate in [p, *p.parents]:
        if (candidate / ".git").exists():
            return candidate
    return None


def repo_relative(file_path, cwd):
    """(path relative to its repository, repository) after resolving symlinks, or (None, None) when
    the file isn't inside a repository or a symlink leads it out of the one it's written through."""
    lexical = Path(os.path.normpath(Path(cwd, file_path)))
    repo = repo_root(lexical.parent)
    if repo is None:
        return None, None
    real, real_repo = lexical.resolve(), repo.resolve()
    for git_dir in git_dirs(real_repo):
        if real == git_dir or git_dir in real.parents:
            return ".git/" + real.relative_to(git_dir).as_posix(), real_repo  # reported as git metadata
    try:
        return real.relative_to(real_repo).as_posix(), real_repo
    except ValueError:
        return None, None


def git_dirs(repo):
    """The repository's git directory and, for a worktree, the shared one it belongs to."""
    try:
        out = subprocess.run(["git", "-C", str(repo), "rev-parse", "--path-format=absolute", "--git-dir", "--git-common-dir"],
                             capture_output=True, text=True, timeout=5, check=True).stdout
        return {Path(line).resolve() for line in out.splitlines() if line}
    except (OSError, subprocess.SubprocessError):
        return set()


def is_governing(rel):
    parts = PurePosixPath(rel).parts
    return (rel.startswith(GOVERNING_DIRS) or ".git" in parts
            or bool(parts and parts[-1] in GOVERNING_NAMES))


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
    """README, CHANGELOG and CONTRIBUTING files, docs/ without the ADRs, and store texts."""
    if is_governing(rel) or is_decision_path(rel):
        return False
    parts = PurePosixPath(rel).parts
    if parts and DOCS_NAME.match(parts[-1]):
        return True
    if rel.startswith(("docs/", "fastlane/metadata/")):
        return True
    return any(fnmatch.fnmatch(rel, pat) for pat in extra_patterns(root, "docsPaths")) if root else False


def is_decision_path(rel):
    return rel.startswith(DECISION_DIRS)


def check(role, rel, root=None):
    """Returns None if the change is allowed, otherwise the reason it isn't."""
    if role is None:
        return None
    if role == "read-only":
        return "this agent is read-only and may not change files"
    if is_governing(rel):
        if ".git" in PurePosixPath(rel).parts:
            return f"{rel} is git's own metadata"
        return f"{rel} governs the agents or the workflow; only the developer, the lead or an implementer changes it"
    if role == "tests" and not is_test_path(rel, root):
        return f"this agent may only change test files, and {rel} isn't one"
    if role == "docs" and not is_docs_path(rel, root):
        return f"this agent may only change documentation, and {rel} isn't documentation"
    if role == "decisions" and not is_decision_path(rel):
        return f"this agent may only write ADRs in docs/adr/ or docs/decisions/, not {rel}"
    return None
