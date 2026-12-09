#!/usr/bin/env bash
# Prints the per-worktree resource names for a worktree, as export lines.
# Usage: eval "$(worktree-env.sh [path])"   (default: the current directory)
# Fails if the path isn't a linked git worktree (the main checkout doesn't count),
# or if its port collides with another worktree's.
set -euo pipefail

path="${1:-.}"
top=$(git -C "$path" rev-parse --show-toplevel 2>/dev/null) || { echo "worktree-env: $path is not a git worktree" >&2; exit 1; }
main=$(git -C "$top" worktree list --porcelain | sed -n '1s/^worktree //p')
if [ "$top" = "$main" ]; then
  echo "worktree-env: $top is the main checkout, not a task worktree" >&2
  exit 1
fi
name=$(basename "$top")

port_for() { echo $((3000 + $(printf '%s' "$1" | cksum | cut -d' ' -f1) % 1000)); }
slug() { printf 'wt_%s' "$1" | tr '[:upper:]' '[:lower:]' | tr -c 'a-z0-9\n' '_'; }

port=$(port_for "$name")

# Another worktree with the same port?
while read -r other; do
  [ "$other" = "$top" ] && continue
  if [ "$(port_for "$(basename "$other")")" = "$port" ]; then
    echo "worktree-env: port $port collides with $other; rename one worktree" >&2
    exit 2
  fi
done < <(git -C "$top" worktree list --porcelain | sed -n 's/^worktree //p')

cat <<OUT
export WT_NAME=$(printf '%q' "$name")
export WT_PATH=$(printf '%q' "$top")
export PORT=$port
export DB_NAME=$(slug "$name")
export SIMULATOR_NAME=$(printf '%q' "wt-$name")
export DERIVED_DATA_PATH=$(printf '%q' "$top/.build")
OUT
