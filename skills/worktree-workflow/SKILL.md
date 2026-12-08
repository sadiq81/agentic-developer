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

## Scripts

The lifecycle checks are scripts, so they don't depend on an agent remembering them. They live in this skill's `scripts/` folder (the skill's base directory is shown when it loads):

| Script | When | What it does |
| --- | --- | --- |
| `worktree-env.sh [path]` | Right after creating a worktree, and in every command that starts a server, database or simulator | Verifies the path is a worktree and prints `PORT`, `DB_NAME`, `SIMULATOR_NAME` and `DERIVED_DATA_PATH` for it. Fails if its port collides with another worktree's. Use it as `eval "$(worktree-env.sh)"`. |
| `worktree-status.sh [--days N]` | At the start and end of each session, and before merging | Lists every worktree with branch, age and state: active, dirty, stale (no commit in N days, default 3), merged, or missing from disk. Exits 1 if any needs attention. |
| `worktree-cleanup.sh <path> [--force]` | When a task is merged, or abandoned | Removes the worktree, deletes its branch once merged into `main` or a `develop` branch, prunes stale entries, prints the database and simulator to drop, and ends with `git worktree list`. Refuses a worktree with uncommitted changes unless `--force`. |

These scripts only read git state and remove what you point them at. Creating worktrees and naming branches stays as described above and in `branching`.

## Avoiding collisions

Git keeps the files apart. Everything else you have to keep apart yourself:

| Shared resource | Rule |
| --- | --- |
| Ports | `PORT` from `worktree-env.sh`, derived from the worktree name. Never hardcode a port in a task. |
| Local database | One database or schema per worktree, named `DB_NAME` from `worktree-env.sh`. Never point two worktrees at the same one. |
| Build output and caches | Keep them inside the worktree (the default for most tools). For Xcode, pass `-derivedDataPath ./.build`. |
| Simulators and emulators | One per worktree, cloned from a base device and named after the worktree. See the stack skill. |
| Dependencies | Install per worktree. Don't share `node_modules`, virtualenvs and so on. |
| Hotspot files | Only one worktree at a time changes a given hotspot (routes, config, registries, manifests). The lead decides which. |

If a task needs a resource not in this table, stop and tell the lead.

## Finishing

1. Merge the parent branch in (the story's `/develop` for a task, `<version>/develop` for a story), never rebase. Then rerun the tests.
2. Open a PR into the parent. The lead merges one at a time and reruns tests after each merge (see `branching`). Task PRs are merged by the lead once tests, review and build validation are green; story PRs wait for the developer's review.
3. Run `worktree-cleanup.sh <path>`, then drop the database and simulator it names.

A failed or abandoned task is cleaned up the same way, with `--force` once you're sure nothing in it is needed.

## Keep track

`worktree-status.sh` should show only active tasks. Run it at the end of each session and clean up what it flags.
