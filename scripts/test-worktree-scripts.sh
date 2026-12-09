#!/usr/bin/env bash
# check() evaluates each test later, so single quotes and variables used only inside them are intended.
# shellcheck disable=SC2016,SC2034
# Tests the worktree scripts against a scratch repository with worktrees that are active, merged,
# stale, dirty, new off an old parent, deleted from disk, and deleted from disk after merging. Exit code 0 when every check passes.
set -u
S="$(cd "$(dirname "$0")/../skills/worktree-workflow/scripts" && pwd)"
T=$(mktemp -d); trap 'cd /; rm -rf "$T"' EXIT
fail=0
check() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fail=1; fi; }

export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
now=@$(date +%s); old3=@$(( $(date +%s) - 3*86400 )); old5=@$(( $(date +%s) - 5*86400 ))
cd "$T" && git init -q -b main repo && cd repo || exit 1
echo a > a && git add a && GIT_AUTHOR_DATE=$old5 GIT_COMMITTER_DATE=$old5 git commit -qm init
git branch 1.0.0/develop && git branch 1.0.0/Story-1/develop 1.0.0/develop
mk() { git worktree add -q -b "1.0.0/Story-1/$1" ".claude/worktrees/$1" 1.0.0/Story-1/develop; }
commit() { (cd ".claude/worktrees/$1" && echo "$1" > "$1" && git add "$1" && GIT_AUTHOR_DATE=$2 GIT_COMMITTER_DATE=$2 git commit -qm "$1"); }
mk active; commit active "$now"
mk merged; commit merged "$old3"
git checkout -q 1.0.0/Story-1/develop && git merge -q --no-ff --no-edit 1.0.0/Story-1/merged && git checkout -q main
GIT_COMMITTER_DATE=$old5 mk stale; commit stale "$old5"
mk dirty; commit dirty "$now"; echo more >> .claude/worktrees/dirty/dirty
mk gone; commit gone "$now"; rm -rf .claude/worktrees/gone
mk gonemerged; commit gonemerged "$old3"
git checkout -q 1.0.0/Story-1/develop && git merge -q --no-ff --no-edit 1.0.0/Story-1/gonemerged && git checkout -q main
rm -rf .claude/worktrees/gonemerged
# A new task off a parent whose last commit is days old: not started, and not stale or merged.
git branch 1.0.0/Story-2/develop "$(git rev-parse 1.0.0/develop)"
git worktree add -q -b 1.0.0/Story-2/fresh .claude/worktrees/fresh 1.0.0/Story-2/develop

out=$("$S/worktree-status.sh"); code=$?
check "status exits 1 when something needs attention" '[ $code = 1 ]'
check "status: active"  'grep -q "worktrees/active .* active$" <<<"$out"'
check "status: merged"  'grep -q "worktrees/merged .*MERGED into 1.0.0/Story-1/develop" <<<"$out"'
check "status: stale"   'grep -q "worktrees/stale .*STALE" <<<"$out"'
check "status: dirty"   'grep -q "worktrees/dirty .*dirty" <<<"$out"'
check "status: missing" 'grep -q "worktrees/gone .*MISSING" <<<"$out"'
check "status: a new worktree off an old parent is not started" 'grep -q "worktrees/fresh .* not started$" <<<"$out"'

env_out=$(cd .claude/worktrees/active && "$S/worktree-env.sh")
check "env prints a port"            'grep -q "^export PORT=3[0-9][0-9][0-9]$" <<<"$env_out"'
check "env names the database"       'grep -q "^export DB_NAME=wt_active$" <<<"$env_out"'
check "env refuses a non-worktree"   '! "$S/worktree-env.sh" / 2>/dev/null'
check "env accepts a local DATABASE_URL" '(cd .claude/worktrees/active && DATABASE_URL=postgres://u:p@localhost:5432/x "$S/worktree-env.sh" >/dev/null)'
check "env accepts a socket DATABASE_URL" '(cd .claude/worktrees/active && DATABASE_URL=postgresql:///x?host=/tmp "$S/worktree-env.sh" >/dev/null)'
check "env refuses a remote DATABASE_URL" '(cd .claude/worktrees/active && ! DATABASE_URL=postgres://u:p@prod.example.com:5432/x "$S/worktree-env.sh" 2>/dev/null)'
check "env accepts an extra local host"  '(cd .claude/worktrees/active && DATABASE_URL=postgres://db/x WT_LOCAL_DB_HOSTS=db "$S/worktree-env.sh" >/dev/null)'
check "status shows port and database"    'grep -q "worktrees/active .* 3[0-9][0-9][0-9]  wt_active .*active$" <<<"$out"'
check "env refuses the main checkout" '! "$S/worktree-env.sh" . 2>/dev/null'

check "cleanup refuses the main worktree"  '! "$S/worktree-cleanup.sh" . 2>/dev/null'
check "cleanup refuses a non-worktree"     '! "$S/worktree-cleanup.sh" /tmp 2>/dev/null'
check "cleanup refuses uncommitted changes" '! "$S/worktree-cleanup.sh" .claude/worktrees/dirty 2>/dev/null'
"$S/worktree-cleanup.sh" .claude/worktrees/merged >/dev/null
check "cleanup deletes a merged branch"    '! git show-ref -q refs/heads/1.0.0/Story-1/merged'
check "cleanup also deletes the merged branch of a worktree missing from disk" '! git show-ref -q refs/heads/1.0.0/Story-1/gonemerged'
check "cleanup keeps the unmerged branch of a worktree missing from disk" 'git show-ref -q refs/heads/1.0.0/Story-1/gone'
"$S/worktree-cleanup.sh" .claude/worktrees/stale >/dev/null
check "cleanup keeps an unmerged branch"   'git show-ref -q refs/heads/1.0.0/Story-1/stale'
"$S/worktree-cleanup.sh" .claude/worktrees/dirty --force >/dev/null
check "cleanup --force removes dirty work" '[ ! -d .claude/worktrees/dirty ]'
"$S/worktree-cleanup.sh" .claude/worktrees/fresh >/dev/null

"$S/worktree-status.sh" >/dev/null; code=$?
check "status exits 0 when only active worktrees remain" '[ $code = 0 ]'

# Port collision: find a second name with the same port as "active", and check cleanup reports it.
p() { echo $((3000 + $(printf '%s' "$1" | cksum | cut -d' ' -f1) % 1000)); }
target=$(p active); twin=""
for i in $(seq 1 20000); do if [ "$(p "t$i")" = "$target" ]; then twin="t$i"; break; fi; done
git worktree add -q -b collide ".claude/worktrees/$twin" main
err=$("$S/worktree-cleanup.sh" ".claude/worktrees/$twin" 2>&1 >/dev/null || true)
check "cleanup reports a port collision instead of hiding it" 'grep -q "collides" <<<"$err"'

# Database names: two names that differ only in case and punctuation collide; long names are cut
# to 63 characters and stay unique.
git worktree add -q -b dbA ".claude/worktrees/Task-9" main
git worktree add -q -b dbB ".claude/worktrees/task_9" main
check "env reports a database name collision" '! "$S/worktree-env.sh" .claude/worktrees/Task-9 2>/dev/null && "$S/worktree-env.sh" .claude/worktrees/Task-9 2>&1 | grep -q "database name wt_task_9 collides"'
"$S/worktree-cleanup.sh" .claude/worktrees/task_9 >/dev/null 2>&1
long_a="Task-100-$(printf 'very-long-title-%.0s' 1 2 3 4)a"
long_b="Task-100-$(printf 'very-long-title-%.0s' 1 2 3 4)b"
git worktree add -q -b longA ".claude/worktrees/$long_a" main
git worktree add -q -b longB ".claude/worktrees/$long_b" main
db_a=$("$S/worktree-env.sh" ".claude/worktrees/$long_a" | sed -n 's/^export DB_NAME=//p')
db_b=$("$S/worktree-env.sh" ".claude/worktrees/$long_b" | sed -n 's/^export DB_NAME=//p')
check "a long name gives a database name of at most 63 characters" '[ ${#db_a} -le 63 ] && [ ${#db_a} -gt 0 ]'
check "two long names sharing a prefix get different database names" '[ "$db_a" != "$db_b" ]'

# Spaces in the worktree path, and a detached worktree.
git worktree add -q -b spaced ".claude/worktrees/Task 10 spaces" main
check "env works with spaces in the path" '"$S/worktree-env.sh" ".claude/worktrees/Task 10 spaces" | grep -q "^export DB_NAME=wt_task_10_spaces$"'
git worktree add -q --detach ".claude/worktrees/detached" main
out=$("$S/worktree-status.sh" || true)
check "status shows a detached worktree" 'grep -q "worktrees/detached .*(detached)" <<<"$out"'
out=$("$S/worktree-cleanup.sh" ".claude/worktrees/Task 10 spaces")
check "cleanup works with spaces in the path" '[ ! -d ".claude/worktrees/Task 10 spaces" ] && ! git show-ref -q refs/heads/spaced'
check "cleanup doesn't call a worktree it removed 'already deleted'" '! grep -q "Task 10 spaces (its folder was already deleted)" <<<"$out"'
"$S/worktree-cleanup.sh" ".claude/worktrees/detached" >/dev/null
check "cleanup removes a detached worktree" '[ ! -d .claude/worktrees/detached ]'

exit $fail
