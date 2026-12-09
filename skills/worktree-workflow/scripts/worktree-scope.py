#!/usr/bin/env python3
"""Checks that an agent only changed what its role allows, including changes made through the shell.

Usage: worktree-scope.py <worktree> --role <agent> [--since <commit>]
  <agent>   the agent's name, e.g. reviewer, tester, debugger, docs-writer
  --since   the commit the worktree was at when the agent started (default: HEAD, so only
            uncommitted and untracked changes are checked)

It also checks that the main checkout has no uncommitted changes, for every agent: kit agents work only
in their worktree, so a change in the main checkout means one of them wrote there (or someone else did,
and the lead should find out who before merging).

Exit code 0 when every change is allowed, 1 when any isn't, 2 on bad input.
The lead records HEAD before handing a worktree to an agent, and runs this when the agent returns.
"""
import argparse
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import path_policy  # noqa: E402


def git(worktree, *args):
    return subprocess.run(["git", "-C", worktree, *args], capture_output=True, text=True, check=True).stdout


def main_checkout_changes(root):
    """Uncommitted changes in the main checkout, other than the linked worktrees inside it."""
    listing = git(root, "worktree", "list", "--porcelain").splitlines()
    paths = [line[len("worktree "):] for line in listing if line.startswith("worktree ")]
    main, linked = paths[0], paths[1:]
    if Path(main).resolve() == Path(root).resolve():
        return []  # checking the main checkout itself: its changes are the ones under review
    inside = [Path(p).resolve().relative_to(Path(main).resolve()).as_posix() + "/" for p in linked
              if Path(main).resolve() in Path(p).resolve().parents]
    status = git(main, "status", "-z", "--porcelain", "--no-renames", "--untracked-files=all").split("\0")
    return sorted(e[3:] for e in status if len(e) > 3 and not e[3:].startswith(tuple(inside)))


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("worktree")
    parser.add_argument("--role", required=True)
    parser.add_argument("--since", default="HEAD")
    args = parser.parse_args()

    try:
        root = git(args.worktree, "rev-parse", "--show-toplevel").strip()
        # --no-renames reports a rename as a deletion plus an addition, so both paths are checked;
        # otherwise git names only the new path, and renaming a protected file would go unnoticed.
        # -z gives raw paths: without it git quotes and escapes unusual file names.
        changed = set(git(root, "diff", "-z", "--no-renames", "--name-only", f"{args.since}..HEAD").split("\0"))
        status = git(root, "status", "-z", "--porcelain", "--no-renames", "--untracked-files=all").split("\0")
        for entry in status:
            if len(entry) > 3:
                changed.add(entry[3:])
    except subprocess.CalledProcessError as exc:
        print(f"worktree-scope: {exc.stderr.strip() or exc}", file=sys.stderr)
        return 2
    changed.discard("")
    try:
        in_main = main_checkout_changes(root)
    except subprocess.CalledProcessError as exc:
        print(f"worktree-scope: {exc.stderr.strip() or exc}", file=sys.stderr)
        return 2
    if in_main:
        print("worktree-scope: the main checkout has uncommitted changes; agents work only in their worktree:")
        for rel in in_main:
            print(f"  {rel}")
        return 1

    role = path_policy.role_of(args.role)
    if role is None:
        print(f"worktree-scope: {args.role} is unrestricted; {len(changed)} changed file(s)")
        return 0

    violations = [(rel, path_policy.check(role, rel, root)) for rel in sorted(changed)]
    violations = [(rel, why) for rel, why in violations if why]
    if not violations:
        print(f"worktree-scope: ok, {args.role} changed {len(changed)} file(s), all allowed")
        return 0
    print(f"worktree-scope: {args.role} changed files outside its role:")
    for rel, why in violations:
        print(f"  {rel}: {why}")
    return 1


if __name__ == "__main__":
    sys.exit(main())
