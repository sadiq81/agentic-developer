# Shared helpers for the worktree scripts. Source it; don't run it.
# shellcheck shell=bash

# Port: 3000-3999, derived from the worktree's folder name.
port_for() { echo $((3000 + $(printf '%s' "$1" | cksum | cut -d' ' -f1) % 1000)); }

# Database name: wt_ + the name in lower case, other characters as _. PostgreSQL allows 63 characters,
# so a longer name is cut to 54 and ends with _ and 8 hex digits of its checksum, to stay unique.
slug() {
  local s
  s=$(printf 'wt_%s' "$1" | tr '[:upper:]' '[:lower:]' | tr -c 'a-z0-9\n' '_')
  if [ "${#s}" -gt 63 ]; then
    s="${s:0:54}_$(printf '%08x' "$(printf '%s' "$1" | cksum | cut -d' ' -f1)")"
  fi
  printf '%s' "$s"
}

# The host in a database URL such as postgres://user:pass@host:5432/db. Empty for a local socket.
db_host() {
  local rest=${1#*://}
  rest=${rest%%/*}
  rest=${rest##*@}
  if [ "${rest:0:1}" = "[" ]; then rest=${rest%%]*}; rest=${rest#[}; else rest=${rest%%:*}; fi
  printf '%s' "$rest"
}
