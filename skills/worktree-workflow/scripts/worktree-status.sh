#!/usr/bin/env bash
# Lists every linked worktree with its branch, age, port, database name and state, and flags the ones to clean up.
# Usage: worktree-status.sh [--days N]   (stale after N days without a commit, default 3)
# Exit code: 0 if every worktree is active, 1 if any needs attention.
set -euo pipefail
# shellcheck source=SCRIPTDIR/worktree-lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/worktree-lib.sh"

days=3
if [ "${1:-}" = "--days" ]; then days="${2:?--days needs a number}"; fi

main=$(git worktree list --porcelain | sed -n '1s/^worktree //p')
now=$(date +%s)
attention=0

# Branches finished work is merged into: main and every develop branch.
targets=$(git -C "$main" for-each-ref --format='%(refname:short)' refs/heads | grep -E '^main$|(^|/)develop$' || true)

printf '%-40s %-60s %5s %5s  %-24s %s\n' WORKTREE BRANCH AGE PORT DATABASE STATE
while IFS=$'\037' read -r path branch prunable; do
  [ "$path" = "$main" ] && continue
  state=()
  age="-"
  if [ "$prunable" = 1 ] || [ ! -d "$path" ]; then
    state+=("MISSING: run worktree-cleanup.sh on it")
  else
    # Age counts from the newest of: the last commit, and the branch's creation (from the reflog),
    # so a new worktree off an old parent isn't stale.
    last=$(git -C "$path" log -1 --format=%ct)
    started=1
    if [ -n "$branch" ]; then
      created=$(git -C "$main" reflog show --date=unix --format='%gd' "refs/heads/$branch" 2>/dev/null | tail -1 | sed -n 's/.*@{\([0-9]*\)}$/\1/p')
      created_sha=$(git -C "$main" reflog show --format='%H' "refs/heads/$branch" 2>/dev/null | tail -1)
      if [ -n "$created" ] && [ "$created" -gt "$last" ]; then last=$created; fi
      if [ -n "$created_sha" ] && [ "$created_sha" = "$(git -C "$main" rev-parse "$branch")" ]; then started=0; fi
    fi
    age_days=$(( (now - last) / 86400 ))
    age="${age_days}d"
    if [ -n "$(git -C "$path" status --porcelain)" ]; then state+=("dirty"); fi
    if [ "$started" = 0 ]; then state+=("not started"); fi
    if [ "$age_days" -ge "$days" ]; then state+=("STALE"); fi
    if [ -n "$branch" ] && [ "$started" = 1 ]; then
      for t in $targets; do
        [ "$t" = "$branch" ] && continue
        if [ "$(git -C "$main" rev-list --count "$t..$branch")" = 0 ]; then
          state+=("MERGED into $t")
          break
        fi
      done
    fi
  fi
  # Needs attention: missing, stale or merged. Dirty or not started alone is normal work in progress.
  case " ${state[*]-} " in *MISSING*|*STALE*|*MERGED*) attention=1 ;; esac
  if [ ${#state[@]} -eq 0 ]; then state=("active"); fi
  wt=$(basename "$path")
  printf '%-40s %-60s %5s %5s  %-24s %s\n' "${path#"$main"/}" "${branch:-(detached)}" "$age" "$(port_for "$wt")" "$(slug "$wt")" "${state[*]}"
done < <(git worktree list --porcelain | awk 'BEGIN{RS=""} {p="";b="";pr=0; n=split($0,l,"\n"); for(i=1;i<=n;i++){ if(l[i]~/^worktree /)p=substr(l[i],10); if(l[i]~/^branch refs\/heads\//)b=substr(l[i],19); if(l[i]~/^prunable/)pr=1 } printf "%s\037%s\037%s\n", p, b, pr}')

exit "$attention"
