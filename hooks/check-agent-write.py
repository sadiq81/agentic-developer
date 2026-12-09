#!/usr/bin/env python3
"""PreToolUse hook for Write, Edit, MultiEdit and NotebookEdit.

Inside a subagent, Claude Code passes the agent's name as agent_type. This hook blocks file changes
the agent's role doesn't allow (see skills/worktree-workflow/scripts/path_policy.py): read-only
agents change nothing, the tester and debugger change only tests, the docs writer only docs, the
architecture advisor only ADRs. The lead and the other agents are unrestricted.

It fails closed: when the input can't be read, the policy can't be loaded, a subagent has an id but
no usable name, or a restricted agent's path can't be resolved inside its repository, it blocks
(exit code 2). Only an event with no subagent identity at all (the lead's own session) or a named
unrestricted agent goes ahead without a check.

It covers the file tools only. Shell commands are contained by the sandbox and checked afterwards
with worktree-scope.py.
"""
import json
import os
import sys
from pathlib import Path


def block(reason):
    print(f"agent-kit write hook: {reason}. Report it to the lead instead.", file=sys.stderr)
    sys.exit(2)


try:
    event = json.load(sys.stdin)
    if not isinstance(event, dict):
        raise ValueError("input is not a JSON object")
except Exception as exc:
    block(f"couldn't read the tool call ({exc}), so it can't be checked")

agent_type = event.get("agent_type")
if isinstance(agent_type, str):
    agent_type = agent_type.strip()
agent_id = event.get("agent_id")
if not agent_type and not agent_id:
    sys.exit(0)  # no subagent identity at all: the lead's own session, unrestricted
if not isinstance(agent_type, str) or not agent_type:
    block(f"a subagent ({agent_id!r}) without a usable agent name can't be checked")

root = Path(os.environ.get("CLAUDE_PLUGIN_ROOT") or Path(__file__).resolve().parent.parent)
sys.path.insert(0, str(root / "skills" / "worktree-workflow" / "scripts"))
try:
    import path_policy
except Exception as exc:
    block(f"the role policy couldn't be loaded ({exc}), so {agent_type}'s change can't be checked")

try:
    role = path_policy.role_of(agent_type)
    if role is None:
        sys.exit(0)  # an unrestricted agent

    tool_input = event.get("tool_input")
    if not isinstance(tool_input, dict):
        block(f"{agent_type}: the tool input is missing or malformed")
    file_path = tool_input.get("file_path") or tool_input.get("notebook_path")
    if not isinstance(file_path, str) or not file_path:
        block(f"{agent_type}: no file path to check")

    rel, repo = path_policy.repo_relative(file_path, event.get("cwd") or os.getcwd())
    if rel is None:
        block(f"{agent_type} may only change files inside its repository, not {file_path}")

    reason = path_policy.check(role, rel, repo)
except SystemExit:
    raise
except Exception as exc:
    block(f"{agent_type}: the change couldn't be checked ({type(exc).__name__}: {exc})")

if reason:
    print(json.dumps({
        "hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": "deny",
            "permissionDecisionReason": f"agent-kit: {agent_type}: {reason}. Report it to the lead instead.",
        }
    }))
sys.exit(0)
