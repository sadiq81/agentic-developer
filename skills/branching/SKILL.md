---
name: branching
description: Release-based branching - main mirrors what is released, each version has its own develop branch (e.g. 1.0.0/develop), stories and tasks nest beneath it. Use when creating, naming, updating, merging or deleting any branch, cutting a release or making a hotfix.
---

# Branching: release-based

`main` is always what's released. Each version under development has its own integration branch, and stories and tasks branch off beneath it.

```
main                                                    released code, tagged v<version>
└── 1.0.0/develop                                       everything going into 1.0.0
    ├── 1.0.0/Story-9-Login                             story without tasks
    └── 1.0.0/Story-8-App-Skeleton/develop              story with tasks
        ├── 1.0.0/Story-8-App-Skeleton/Task-15-Project-configuration
        └── 1.0.0/Story-8-App-Skeleton/Task-16-CI
```

Merges go up: task → story → `<version>/develop` → `main`.

## Names

| Branch | Pattern | Created from |
| --- | --- | --- |
| Release | `<version>/develop` (e.g. `1.0.0/develop`) | `main` |
| Story without tasks, or with a single task | `<version>/Story-<id>-<Title-With-Dashes>` | `<version>/develop` |
| Story with two or more tasks | `<version>/Story-<id>-<Title>/develop` | `<version>/develop` |
| Task | `<version>/Story-<id>-<Title>/Task-<id>-<Title>` | its story's `/develop` |
| Hotfix release | `<version>/develop` with a patch version (e.g. `1.0.1/develop`) | `main` |

- Ids come from the issue tracker (`Story-8`, `Task-15`). Titles are short and use dashes, with no spaces or special characters.
- **A story with two or more tasks always uses `/develop` as its own branch.** Git stores branch names as paths, so `…/Story-8-App-Skeleton` and `…/Story-8-App-Skeleton/Task-15-…` can't both exist: git refuses with "cannot lock ref".
- **A story with a single task gets no task branch.** Work on the story branch, reference the task in every commit, and open one PR into `<version>/develop` linked to both the story and the task.
- If such a story later gets a second task, create `…/Story-<id>-<Title>/develop` from the story branch, delete the old leaf branch, and continue there.

## Creating branches

```bash
# release
git switch main && git pull
git switch -c 1.0.0/develop

# story with two or more tasks
git switch -c 1.0.0/Story-8-App-Skeleton/develop 1.0.0/develop

# task, in its own worktree (see worktree-workflow)
git worktree add -b 1.0.0/Story-8-App-Skeleton/Task-15-Project-configuration \
    .claude/worktrees/Task-15 1.0.0/Story-8-App-Skeleton/develop
```

The first commit on a new `<version>/develop` sets the app's version to `<version>` (see `versioning`).

Don't let `claude --worktree` pick the branch name, because it names branches `worktree-<name>`. Create the branch with `git worktree add -b` as shown above.

## Keeping up to date

- Bring changes down by **merging** the parent into the child, never by rebasing. Branches are shared between agents and people.
  - Task: `git merge <story>/develop`
  - Story: `git merge <version>/develop`
- Do this before opening a PR, and whenever the parent has moved and the work touches the same files.

## Merging up

All merges go through PRs (task → story, story → release, release → `main`). Each one needs green CI. The developer reviews once per story, not once per task:

| PR | Target | Who merges | Merge | After merging |
| --- | --- | --- | --- | --- |
| Task | `<story>/develop` | the lead, without a human approval, once local tests pass, the reviewer agent has no blocking findings and every build validation that ran is green | merge commit | delete the task branch and its worktree |
| Story | `<version>/develop` | after the developer's approving review | merge commit | delete the story branch(es) |
| Release | `main` | after the developer's approving review | merge commit | tag `v<version>` on `main`, delete `<version>/develop` |

Branch policies match this: story and task branches have build validation and no reviewer policy; `<version>/develop` and `main` require an approval.

- On Azure DevOps a prefix scope matches whole path segments only, so `refs/heads/<version>/Story-` matches nothing. Scope build validation to `refs/heads/<version>/` (which also covers `<version>/develop`, so it needs no separate build policy).
- A branch under a policy can't be deleted with `git push --delete`. Complete the PR with "delete source branch" instead.

Use merge commits, not squash, so the story and task history stays traceable.

Re-read a PR's state before you complete it or push more commits to its branch. A person may have merged it in the meantime, and then later commits never reach the parent. `az repos pr update --status completed` reports success on a PR that is already completed.

## Releasing

1. All stories for the version are merged into `<version>/develop`, and CI is green.
2. Release notes are written on `<version>/develop` (see `release-notes`).
3. PR from `<version>/develop` to `main`, then merge.
4. Tag `v<version>` on the merge commit: `git tag v1.0.0 && git push origin v1.0.0`.
5. **Back-merge:** merge `main` into every other open `<x.y.z>/develop`, so later releases start from what is live.
6. Delete `<version>/develop`.

## Hotfixes

1. Create `<patch-version>/develop` from `main` (for example `1.0.1/develop` while `1.1.0/develop` is still open).
2. Do the fix as a story under it, then release as above: PR to `main`, tag, back-merge into the open release branches.

Never fix a released bug only on a later release branch.

## Two releases at once

`1.1.0/develop` can be open while `1.0.0` is being finished. Work goes into the branch for the version it ships in. If a story has to move to a later version, open a new branch in the later release and merge the story branch into it. Don't rename the branch.

## Don't

- Commit directly to `main` or to any `/develop` branch. Changes arrive only through PRs.
- Rebase or force-push a shared branch.
- Merge sideways between stories or releases. Go through the shared parent instead.
- Leave merged branches around. Delete them, along with their worktrees.
