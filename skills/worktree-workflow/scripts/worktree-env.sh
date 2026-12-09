#!/usr/bin/env bash
# Prints the per-worktree resource names for a worktree, as export lines.
# Usage: eval "$(worktree-env.sh [path])"   (default: the current directory)
# Fails if the path isn't a linked git worktree (the main checkout doesn't count),
# if its port or database name collides with another worktree's, or if DATABASE_URL points at a host
# that isn't this machine (extra hosts, such as a compose service, go in WT_LOCAL_DB_HOSTS, space-separated).
set -euo pipefail

path="${1:-.}"
top=$(git -C "$path" rev-parse --show-toplevel 2>/dev/null) || { echo "worktree-env: $path is not a git worktree" >&2; exit 1; }
main=$(git -C "$top" worktree list --porcelain | sed -n '1s/^worktree //p')
if [ "$top" = "$main" ]; then
  echo "worktree-env: $top is the main checkout, not a task worktree" >&2
  exit 1
fi
name=$(basename "$top")

# shellcheck source=SCRIPTDIR/worktree-lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/worktree-lib.sh"

# A task must never reach a shared or production database.
if [ -n "${DATABASE_URL:-}" ]; then
  host=$(db_host "$DATABASE_URL")
  case " localhost 127.0.0.1 ::1 ${WT_LOCAL_DB_HOSTS:-} " in
    *" $host "*) ;;
    *) if [ -n "$host" ]; then
         echo "worktree-env: DATABASE_URL points at $host, not this machine; a task worktree only uses a local database" >&2
         exit 3
       fi ;;
  esac
fi

port=$(port_for "$name")
db=$(slug "$name")

# Another worktree with the same port or database name?
while read -r other; do
  [ "$other" = "$top" ] && continue
  [ "$other" = "$main" ] && continue
  if [ "$(port_for "$(basename "$other")")" = "$port" ]; then
    echo "worktree-env: port $port collides with $other; rename one worktree" >&2
    exit 2
  fi
  if [ "$(slug "$(basename "$other")")" = "$db" ]; then
    echo "worktree-env: database name $db collides with $other; rename one worktree" >&2
    exit 2
  fi
done < <(git -C "$top" worktree list --porcelain | sed -n 's/^worktree //p')

cat <<OUT
export WT_NAME=$(printf '%q' "$name")
export WT_PATH=$(printf '%q' "$top")
export PORT=$port
export DB_NAME=$db
export SIMULATOR_NAME=$(printf '%q' "wt-$name")
export DERIVED_DATA_PATH=$(printf '%q' "$top/.build")
OUT
