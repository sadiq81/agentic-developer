#!/usr/bin/env bash
# Lists every linked worktree with its branch, age and state, and flags the ones to clean up.
# Usage: worktree-status.sh [--days N]   (stale after N days without a commit, default 3)
# Exit code: 0 if every worktree is active, 1 if any needs attention.
set -euo pipefail

days=3
if [ "${1:-}" = "--days" ]; then days="${2:?--days needs a number}"; fi

main=$(git worktree list --porcelain | sed -n '1s/^worktree //p')
now=$(date +%s)
attention=0

# Branches finished work is merged into: main and every develop branch.
targets=$(git -C "$main" for-each-ref --format='%(refname:short)' refs/heads | grep -E '^main$|(^|/)develop$' || true)

printf '%-40s %-60s %5s  %s\n' WORKTREE BRANCH AGE STATE
while IFS=$'\t' read -r path branch prunable; do
  [ "$path" = "$main" ] && continue
  state=()
  age="-"
  if [ "$prunable" = 1 ] || [ ! -d "$path" ]; then
    state+=("MISSING: run git worktree prune")
  else
    last=$(git -C "$path" log -1 --format=%ct)
    age_days=$(( (now - last) / 86400 ))
    age="${age_days}d"
    if [ -n "$(git -C "$path" status --porcelain)" ]; then state+=("dirty"); fi
    if [ "$age_days" -ge "$days" ]; then state+=("STALE"); fi
    if [ -n "$branch" ]; then
      for t in $targets; do
        [ "$t" = "$branch" ] && continue
        if [ "$age_days" -ge 1 ] && [ "$(git -C "$main" rev-list --count "$t..$branch")" = 0 ]; then
          state+=("nothing beyond $t (merged, or not started)")
          break
        fi
      done
    fi
  fi
  if [ ${#state[@]} -eq 0 ]; then state=("active"); else
    case "${state[*]}" in dirty) ;; *) attention=1 ;; esac
  fi
  printf '%-40s %-60s %5s  %s\n' "${path#"$main"/}" "${branch:-(detached)}" "$age" "${state[*]}"
done < <(git worktree list --porcelain | awk 'BEGIN{RS=""} {p="";b="";pr=0; n=split($0,l,"\n"); for(i=1;i<=n;i++){ if(l[i]~/^worktree /)p=substr(l[i],10); if(l[i]~/^branch refs\/heads\//)b=substr(l[i],19); if(l[i]~/^prunable/)pr=1 } printf "%s\t%s\t%s\n", p, b, pr}')

exit "$attention"
