#!/usr/bin/env bash
# Removes a finished or failed worktree and what belongs to it.
# Usage: worktree-cleanup.sh <worktree-path> [--force]
#   --force  also remove a worktree with uncommitted changes, and delete its branch even if unmerged.
# Prints the database and simulator to drop, since those depend on the stack.
set -euo pipefail

path="${1:?usage: worktree-cleanup.sh <worktree-path> [--force]}"
force="${2:-}"
here=$(cd "$(dirname "$0")" && pwd)

main=$(git worktree list --porcelain | sed -n '1s/^worktree //p')
abs=$(cd "$path" 2>/dev/null && pwd -P || echo "$path")
[ "$abs" = "$(cd "$main" && pwd -P)" ] && { echo "worktree-cleanup: refusing to remove the main worktree" >&2; exit 1; }

registered=$(git worktree list --porcelain | sed -n 's/^worktree //p' | while read -r w; do
  if [ "$(cd "$w" 2>/dev/null && pwd -P || echo "$w")" = "$abs" ]; then echo yes; fi; done)
if [ -z "$registered" ]; then
  echo "worktree-cleanup: $path is not a worktree of this repository" >&2
  git worktree prune
  exit 1
fi

if [ -d "$path" ]; then
  eval "$("$here/worktree-env.sh" "$path" 2>/dev/null || true)"
  branch=$(git -C "$path" symbolic-ref --quiet --short HEAD || true)
  if [ -n "$(git -C "$path" status --porcelain)" ] && [ "$force" != "--force" ]; then
    echo "worktree-cleanup: $path has uncommitted changes; commit them, or rerun with --force to discard" >&2
    exit 1
  fi
  if [ "$force" = "--force" ]; then git worktree remove --force "$path"; else git worktree remove "$path"; fi
  echo "removed worktree $path"
  if [ -n "$branch" ]; then
    if [ "$force" = "--force" ]; then
      git -C "$main" branch -D "$branch" && echo "deleted branch $branch"
    elif merged_into=$(git -C "$main" for-each-ref --format='%(refname:short)' refs/heads | grep -E '^main$|(^|/)develop$' | grep -vxF "$branch" | while read -r t; do
            if [ "$(git -C "$main" rev-list --count "$t..$branch")" = 0 ]; then echo "$t"; break; fi; done) && [ -n "$merged_into" ]; then
      git -C "$main" branch -D "$branch" >/dev/null
      echo "deleted branch $branch (merged into $merged_into)"
    else
      echo "kept branch $branch: not merged. Delete it with --force once you're sure."
    fi
  fi
  echo "Also drop, if the project uses them: database ${DB_NAME:-?}, simulator ${SIMULATOR_NAME:-?}"
fi

git worktree prune
echo
git worktree list
