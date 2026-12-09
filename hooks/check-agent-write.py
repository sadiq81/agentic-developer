#!/usr/bin/env python3
"""PreToolUse hook for Write, Edit, MultiEdit and NotebookEdit.

Inside a subagent, Claude Code passes the agent's name as agent_type. This hook blocks file changes
the agent's role doesn't allow (see skills/worktree-workflow/scripts/path_policy.py): read-only
agents change nothing, the tester and debugger change only tests, the docs writer only docs, the
architecture advisor only ADRs. The lead and the other agents are unrestricted.

It covers the file tools only. Shell commands are contained by the sandbox and checked afterwards
with worktree-scope.py.
"""
import json
import os
import sys
from pathlib import Path

root = Path(os.environ.get("CLAUDE_PLUGIN_ROOT", Path(__file__).resolve().parent.parent))
sys.path.insert(0, str(root / "skills" / "worktree-workflow" / "scripts"))

try:
    import path_policy
    event = json.load(sys.stdin)
except Exception as exc:  # A broken hook must not stop the lead; report it instead.
    print(f"agent-kit write hook couldn't run: {exc}", file=sys.stderr)
    sys.exit(0)

role = path_policy.role_of(event.get("agent_type"))
if role is None:
    sys.exit(0)

tool_input = event.get("tool_input") or {}
file_path = tool_input.get("file_path") or tool_input.get("notebook_path")
if not file_path:
    sys.exit(0)

path = Path(file_path)
if not path.is_absolute():
    path = Path(event.get("cwd") or os.getcwd()) / path
repo = path_policy.repo_root(path.parent)
rel = path.resolve().relative_to(repo.resolve()).as_posix() if repo else path.name

reason = path_policy.check(role, rel, repo)
if reason:
    print(json.dumps({
        "hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": "deny",
            "permissionDecisionReason": f"agent-kit: {event.get('agent_type')}: {reason}. Report it to the lead instead.",
        }
    }))
sys.exit(0)
