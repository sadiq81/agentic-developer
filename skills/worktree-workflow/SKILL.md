---
name: worktree-workflow
description: How parallel agents each get their own git worktree, branch, ports and other local resources without colliding, and how worktrees are merged and cleaned up. Use when starting, running or finishing parallel work.
---

# Worktree workflow

Each parallel task gets its own git worktree: a separate checkout of the same repo on its own branch. Agents never share a working directory.

## Creating a worktree

The lead creates every worktree, on a branch named by `branching` and from the right parent:

`git worktree add -b 1.0.0/Story-8-App-Skeleton/Task-15-Project-configuration .claude/worktrees/Task-15 1.0.0/Story-8-App-Skeleton/develop`

Then it runs `worktree-env.sh .claude/worktrees/Task-15` to check the worktree and its resources, and hands the worktree's **absolute path** to the agent along with the spec. The tester later gets the same path.

Don't use Claude Code's automatic worktrees for task work. `claude --worktree` names branches `worktree-<name>`, and an agent with `isolation: worktree` gets a temporary worktree branched from the default branch, not from the story's `develop`. Both break `branching`.

## Working in a worktree you were given

An agent starts in the main checkout, and `cd` doesn't carry over between its shell commands. So:

- Use the worktree's absolute path for every file you read, edit or create.
- Start every shell command with `cd <worktree> && ...` (or use `git -C <worktree>`).
- First run `cd <worktree> && <this skill's scripts>/worktree-env.sh`. It fails in the main checkout or a non-worktree; if it does, stop and report instead of working.
- Never edit files in the main checkout or another task's worktree.

Make sure `.claude/worktrees/` is in `.gitignore`.

## Scripts

The lifecycle checks are scripts, so they don't depend on an agent remembering them. They live in this skill's `scripts/` folder (the skill's base directory is shown when it loads):

| Script | When | What it does |
| --- | --- | --- |
| `worktree-env.sh [path]` | Right after creating a worktree, and in every command that starts a server, database or simulator | Verifies the path is a task worktree (not the main checkout) and prints `PORT`, `DB_NAME` (prefixed `wt_`), `SIMULATOR_NAME` and `DERIVED_DATA_PATH` for it. Fails if its port or database name collides with another worktree's, or if `DATABASE_URL` is set and points at a host other than this machine (list extra local hosts, such as a compose service name, in `WT_LOCAL_DB_HOSTS`). Use it as `eval "$(worktree-env.sh)"`. |
| `worktree-status.sh [--days N]` | At the start and end of each session, and before merging | Lists every worktree with branch, age, port, database name and state: active, not started, dirty, stale (no commit or creation in N days, default 3), merged, or missing from disk. Exits 1 if any is stale, merged or missing. |
| `worktree-cleanup.sh <path> [--force]` | When a task is merged, or abandoned | Removes the worktree, deletes its branch once merged into `main` or a `develop` branch, and does the same for every worktree whose folder was already deleted. Prints the database and simulator to drop (and reports a port collision), then `git worktree list`. Refuses a worktree with uncommitted changes unless `--force`. |

| `worktree-scope.py <worktree> --role <agent> [--since <commit>]` | When any kit agent that worked in the worktree returns, the implementer included | Fails if the agent changed files its role doesn't allow, including through shell commands (reviewers nothing, tester and debugger only tests, docs writer only docs), or if the main checkout has uncommitted changes. Record the worktree's `HEAD` before the handoff and pass it as `--since`. |

The same rules are enforced while the agent works: the plugin's write hook blocks file edits outside the agent's role, and blocks every kit agent from writing in the main checkout. `worktree-scope.py` catches what the hook can't see. A project can add test or docs paths in `.claude/agent-kit.json` (`{"testPaths": [...], "docsPaths": [...]}`).

These scripts only read git state and remove what you point them at. Creating worktrees and naming branches stays as described above and in `branching`.

## Avoiding collisions

Git keeps the files apart. Everything else you have to keep apart yourself:

| Shared resource | Rule |
| --- | --- |
| Ports | `PORT` from `worktree-env.sh`, derived from the worktree name. Never hardcode a port in a task. |
| Local database | One database or schema per worktree, named `DB_NAME` from `worktree-env.sh`. Never point two worktrees at the same one, and never at a shared or production database: `worktree-env.sh` refuses a `DATABASE_URL` that isn't local. Drop the worktree's database when you clean it up. |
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
