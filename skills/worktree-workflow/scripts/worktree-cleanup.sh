#!/usr/bin/env bash
# Removes a finished or failed worktree and what belongs to it.
# Usage: worktree-cleanup.sh <worktree-path> [--force]
#   --force  also remove a worktree with uncommitted changes, and delete its branch even if unmerged.
# Also clears every worktree whose folder was deleted from disk, deleting their branches once merged.
# Prints the database and simulator to drop.
set -euo pipefail

path="${1:?usage: worktree-cleanup.sh <worktree-path> [--force]}"
force="${2:-}"
here=$(cd "$(dirname "$0")" && pwd)

main=$(git worktree list --porcelain | sed -n '1s/^worktree //p')
main_abs=$(cd "$main" && pwd -P)
if [ -d "$path" ]; then abs=$(cd "$path" && pwd -P)
else abs=$(cd "$(dirname "$path")" 2>/dev/null && echo "$(pwd -P)/$(basename "$path")" || echo "$path"); fi

if [ "$abs" = "$main_abs" ]; then
  echo "worktree-cleanup: refusing to remove the main worktree" >&2
  exit 1
fi

# Every worktree entry: path, branch, and whether its folder is gone.
entries=$(git worktree list --porcelain | awk 'BEGIN{RS=""} {p="";b="";pr=0; n=split($0,l,"\n"); for(i=1;i<=n;i++){ if(l[i]~/^worktree /)p=substr(l[i],10); if(l[i]~/^branch refs\/heads\//)b=substr(l[i],19); if(l[i]~/^prunable/)pr=1 } printf "%s\037%s\037%s\n", p, b, pr}')

entry=""; branch=""
while IFS=$'\037' read -r wpath wbranch _; do
  wabs=$(cd "$wpath" 2>/dev/null && pwd -P || echo "$wpath")
  if [ "$wabs" = "$abs" ] || [ "$wpath" = "$abs" ]; then entry=$wpath; branch=$wbranch; fi
done <<<"$entries"

if [ -z "$entry" ]; then
  echo "worktree-cleanup: $path is not a worktree of this repository" >&2
  exit 1
fi

merged_into() {
  git -C "$main" for-each-ref --format='%(refname:short)' refs/heads | grep -E '^main$|(^|/)develop$' | grep -vxF "$1" | while read -r t; do
    if [ "$(git -C "$main" rev-list --count "$t..$1")" = 0 ]; then echo "$t"; break; fi
  done || true
}

remove_branch() {  # branch, force
  local b=$1 into
  [ -z "$b" ] && return 0
  into=$(merged_into "$b")
  if [ "$2" = "--force" ]; then
    git -C "$main" branch -D "$b" >/dev/null && echo "deleted branch $b"
  elif [ -n "$into" ]; then
    git -C "$main" branch -D "$b" >/dev/null && echo "deleted branch $b (merged into $into)"
  else
    echo "kept branch $b: not merged. Delete it with --force once you're sure."
  fi
}

if [ -d "$entry" ]; then
  # Resource names, before the folder goes. A port collision is reported, not hidden.
  if env_out=$("$here/worktree-env.sh" "$entry"); then eval "$env_out"; else
    echo "worktree-cleanup: couldn't read this worktree's resource names; check its database and simulator by hand" >&2
  fi
  if [ -n "$(git -C "$entry" status --porcelain)" ] && [ "$force" != "--force" ]; then
    echo "worktree-cleanup: $entry has uncommitted changes; commit them, or rerun with --force to discard" >&2
    exit 1
  fi
  if [ "$force" = "--force" ]; then git worktree remove --force "$entry"; else git worktree remove "$entry"; fi
  echo "removed worktree $entry"
  removed=1
fi

# Worktrees whose folder is gone, this one included: prune them, then handle their branches.
missing=()
while IFS=$'\037' read -r wpath wbranch gone; do
  [ "${removed:-0}" = 1 ] && [ "$wpath" = "$entry" ] && continue  # removed above, not missing
  if [ "$gone" = 1 ] || { [ -n "$wpath" ] && [ ! -d "$wpath" ]; }; then missing+=("$wpath"$'\037'"$wbranch"); fi
done <<<"$entries"
git worktree prune
handled_target=0
for m in ${missing[@]+"${missing[@]}"}; do
  wpath=${m%%$'\037'*}; wbranch=${m#*$'\037'}
  echo "pruned worktree $wpath (its folder was already deleted)"
  if [ "$wpath" = "$entry" ]; then remove_branch "$wbranch" "$force"; handled_target=1
  else remove_branch "$wbranch" ""; fi
done
[ "$handled_target" = 0 ] && remove_branch "$branch" "$force"

echo "Also drop, if the project uses them: database ${DB_NAME:-(unknown)}, simulator ${SIMULATOR_NAME:-(unknown)}"
echo
git worktree list
