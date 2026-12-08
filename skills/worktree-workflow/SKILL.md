---
name: worktree-workflow
description: How parallel agents each get their own git worktree, branch, ports and other local resources without colliding, and how worktrees are merged and cleaned up. Use when starting, running or finishing parallel work.
---

# Worktree workflow

Each parallel task gets its own git worktree: a separate checkout of the same repo on its own branch. Agents never share a working directory.

## Creating a worktree

Use Claude Code's built-in support. Don't script your own.

- **A separate session:** create the worktree on a branch named by `branching`, then start Claude Code in it:
  `git worktree add -b 1.0.0/Story-8-App-Skeleton/Task-15-Project-configuration .claude/worktrees/Task-15 1.0.0/Story-8-App-Skeleton/develop`
  Don't use `claude --worktree`, because it names branches `worktree-<name>`.
- **A subagent:** agents with `isolation: worktree` (like `implementer`) get a temporary worktree automatically.

Make sure `.claude/worktrees/` is in `.gitignore`.

## Avoiding collisions

Git keeps the files apart. Everything else you have to keep apart yourself:

| Shared resource | Rule |
| --- | --- |
| Ports | Derive from the worktree name: `PORT=$((3000 + $(echo -n "$NAME" \| cksum \| cut -d' ' -f1) % 1000))`. Never hardcode a port in a task. |
| Local database | One database or schema per worktree, named after it. Never point two worktrees at the same one. |
| Build output and caches | Keep them inside the worktree (the default for most tools). For Xcode, pass `-derivedDataPath ./.build`. |
| Simulators and emulators | One per worktree, cloned from a base device and named after the worktree. See the stack skill. |
| Dependencies | Install per worktree. Don't share `node_modules`, virtualenvs and so on. |
| Hotspot files | Only one worktree at a time changes a given hotspot (routes, config, registries, manifests). The lead decides which. |

If a task needs a resource not in this table, stop and tell the lead.

## Finishing

1. Merge the parent branch in (the story's `/develop` for a task, `<version>/develop` for a story), never rebase. Then rerun the tests.
2. Open a PR into the parent. The lead merges one at a time and reruns tests after each merge (see `branching`). Task PRs are merged by the lead once tests, review and build validation are green; story PRs wait for the developer's review.
3. Remove the worktree with `git worktree remove <path>`, then delete the branch and any per-worktree database or simulator.

## Keep track

Running `git worktree list` should show only active tasks. Clean up stale ones at the end of each session.
