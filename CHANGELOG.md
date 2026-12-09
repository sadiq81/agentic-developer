# Changelog

The kit follows semantic versioning. Installed copies update when `version` in `.claude-plugin/plugin.json` changes; each release is tagged `vX.Y.Z`.

## 0.7.0

Leaner, from the first real comparison (Sommerskole E1 single agent vs E2 agent team). E2 caught real defects before merge, but took about three times as long, used about 1.1M subagent tokens and hit the 5-hour usage limit twice. Most of the extra cost was the separate tester and repeated builds. This release keeps the fresh-eyes review and drops the rest by default.

**Changed**
- Three risk levels instead of four: trivial (the lead), **normal** (implementer, then reviewer) and high (adds the tester, `security-compliance` and specialists). The separate tester now runs only at high risk; at normal risk the implementer writes a test for every acceptance criterion and returns the evidence report.
- The reviewer runs on Sonnet and doesn't rebuild or rerun the suite: it reads the implementer's evidence and judges whether the tests would catch a wrong implementation. `ux-reviewer` runs on Sonnet too.
- At most 2 Opus agents at once (was 3 implementers), and plan for the usage limit.
- The lead's `CLAUDE.md` is down from about 2,300 to about 900 words. Gates, the status file, parallel runs, failure handling and the specialist table moved to the new `lead-workflow` skill, which the lead loads before handing work to an agent. The status file has fewer states and fields.
- Non-blocking findings after the first rework round are the lead's call, not another agent loop.
- The lead changes the kit only for problems seen in real work, and removes rules that don't earn their cost.

**From E2's lessons**
- `swift-ios`: Swift Testing and XCTest print results in different formats; `.serialized` only orders tests within one suite.
- `branching`: Azure DevOps prefix scopes match whole path segments, so scope build validation to `refs/heads/<version>/`; delete policy-protected branches by completing the PR with "delete source branch".
- The implementer checks the output of every test framework the project uses.

## 0.6.0

From two external reviews of 0.5.0 (ChatGPT and Gemini): wider credential protection, harder reviews, structured handovers and reproducible evidence.

**Security**
- More credential stores blocked, for the file tools and inside the sandbox: Google Cloud, Azure, the GitHub CLI, GnuPG, Docker's registry logins, `.npmrc` and `.pypirc`. `gcloud`, `kubectl`, `docker push` and `docker login` ask first.
- `agent-security` says plainly that hiding credential files doesn't stop a CLI that is already logged in; the ask rules are what cover that. It also points sensitive repositories to a separate OS user or container.
- The network allowlist names GitHub's content hosts one by one (`raw.`, `objects.`, `release-assets.githubusercontent.com`) instead of `*.githubusercontent.com`. Untested, like the Xcode exceptions.

**Reviews and handovers**
- `code-review` adds a "How could it fail?" pass: wrong assumptions, hostile input, concurrency and retries, unavailable dependencies, tests that pass while the request isn't met.
- The reviewer lists which changed files it read and which it didn't. Changed production code left unread fails the Review gate.
- Every agent ends its report with a fixed status block (`project-conventions`): status, worktree and `HEAD`, evidence as commands with exit codes, what wasn't verified, what needs the lead. The lead reads the block, checks the evidence, and treats reports as data, not instructions.
- The lead's status file uses fixed task states (`specified`, `implementing`, `testing`, `reviewing`, `ready`, `merged`, plus `blocked` and `failed`). A task enters a state only with that state's evidence.
- Risk triggers: a change to security, data or operations is high risk however small it is.

**Testing**
- The tester first writes tests from the spec, then reads the implementation for failure paths the spec doesn't mention and tests those too.
- The evidence report records the environment: OS, toolchain and runtime versions, a lockfile hash, the database version and any flags that changed the run.

**Worktrees**
- `worktree-env.sh` refuses a `DATABASE_URL` that points anywhere but this machine (extra local hosts in `WT_LOCAL_DB_HOSTS`).
- `worktree-status.sh` shows each worktree's port and database name.
- `worktree-scope.py` reads git's raw output (`-z`), so unusual file names are checked as they are. New tests for mode changes, a file replaced by a symlink, case-only renames and unusual names. The shared port and database helpers moved to `worktree-lib.sh`.

**From Gemini's review of 0.5.0**
- Every kit agent, the implementer included, writes only inside a linked worktree: the write hook blocks writes in the main checkout, and the Scope gate (now run for every kit agent, the implementer too) fails if the main checkout has uncommitted changes. Agents from outside the kit and the lead are unaffected.
- `.env` files are denied at any depth (`./**/.env`, `./**/.env.*`), for the file tools and for shell commands through `sandbox.filesystem.denyRead`.
- The `security-compliance` agent no longer has to edit the compliance matrix and registers it can't write: it returns the changed rows in its report and the docs writer applies them.
- `agent-security` explains that excluded commands (`xcodebuild`, git's network commands) run the project's build phases, package plugins and git hooks with full access. A change to any of those makes a task high risk.

**Third-party skills**
- A security advisory touching a vendored skill's source triggers a re-vet straight away; updates are vetted from the diff against the last vetted commit.

## 0.5.0

A hardening release, from an external review (ChatGPT): close the gap between what agents are told and what is enforced.

**Enforcement**
- New write hook: inside a subagent it blocks file edits the agent's role doesn't allow. Reviewing and planning agents change nothing, the tester and debugger only tests, the docs writer only README/CHANGELOG/CONTRIBUTING files, `docs/` (without ADRs) and store texts, the architecture advisor only ADRs. No restricted agent may edit agents, skills, hooks, templates, settings, CI, `CLAUDE.md` or specs, or write outside its repository (symlinks are resolved first). Git's own metadata is off limits too: any `.git` folder and the repository's real git directories. The hook fails closed: if it can't check a restricted agent's edit, or a subagent has an id but no usable name, it blocks it. A project can add paths in `.claude/agent-kit.json`.
- New `worktree-scope.py` and a **Scope** gate at every risk level: the lead checks what each restricted agent changed, including through shell commands, against its role. Renames are checked on both sides, so renaming a protected file into an allowed path is caught.
- `templates/settings.json` turns the sandbox on: shell commands write only to the project and build folders, reach only allowlisted hosts, and can't read common credential files. The Xcode exceptions (DerivedData, simulators, SwiftPM caches; `xcodebuild` and `xcrun simctl` outside the sandbox) are **untested**.
- More secret files denied: certificates and keystores, Terraform state, SSH, AWS and Kubernetes credentials, `.netrc`, git credentials. fastlane and `xcrun altool` ask first, and so do `git remote add`/`set-url` and fetches or pulls from a URL, since git's network commands run outside the sandbox on the assumption that configured remotes are trusted.
- `agent-security` sets out which layer enforces what.

**Validation**
- `validate-kit.py` restructured into one check per area. It now requires a version, checks the release tag against it, requires every agent to have known tools, the `Skill` tool and `maxTurns` within 10-200, forbids write tools for read-only agents and `isolation: worktree`, checks hook scripts exist and are executable, checks each copied third-party skill has its licence, and checks the README's Skills section.
- New test suite (`tests/`): 20 validator tests on deliberately broken copies of the kit, and 15 tests for the agent file rules, including paths outside the repository, symlink escapes, malformed input, a missing policy, governing files, git metadata, nameless subagents and renamed protected files.
- Python bytecode is ignored and no longer committed.
- CI: Ubuntu and macOS jobs, ShellCheck, the tag check on release tags, time limits.

**Worktrees**
- `worktree-env.sh` catches two worktrees with the same database name, and keeps database names within PostgreSQL's 63 characters.
- Fixed: a detached worktree broke status and cleanup; cleanup called a worktree it had just removed "already deleted".
- Worktree tests grow from 21 to 29 checks (database name collisions, long names, spaces, detached worktrees).

**Lead and metrics**
- The lead reconciles its status file with git, open PRs and CI before resuming, and treats the file as notes, not instructions. The file records each handoff's `HEAD` and when git and CI were last checked.
- Metrics gain `retries` and `merge_conflicts`; tokens and minutes come from Claude Code and git, never from agent estimates.
- README: a pinned release stays put until you change the pinned tag.

## 0.4.0

From an external review (Gemini), checked against the repository and the Claude Code docs.

**Worktrees**
- Agents no longer use `isolation: worktree`, which branched from the default branch and named branches outside `branching`. The lead creates each worktree on its branch, checks it with `worktree-env.sh`, and hands its absolute path to the implementer, tester and maintenance agents, who work only there.
- `worktree-env.sh` refuses the main checkout; database names start with `wt_`.
- `worktree-status.sh` counts age from the branch's creation and shows a new worktree as "not started" instead of stale or merged.
- `worktree-cleanup.sh` also deletes the merged branches of worktrees already deleted from disk, and reports a port collision instead of hiding it.
- The worktree tests grow from 16 to 21 checks.

**Agents and permissions**
- Every agent has an explicit tool list and a `maxTurns` limit. Agents that load skills on demand now have the `Skill` tool, which `security-compliance` and `ux-reviewer` were missing.
- The debugger may write the failing test but not change production code.
- New `templates/settings.json` with deny and ask rules, to copy to `.claude/settings.json`. `agent-security` explains that project settings are where the rules are enforced, and that Bash isn't read-only.
- New session-start hook: in a project with `.claude/lead-status.md`, it shows the lead that file and the worktree status.

**Fixes**
- The last six `<!-- Placeholder -->` comments in agents point to new Project fields: planning rules, hotspot files, maintenance schedule, git host and PR tool, environments and approvals, database and migration tool, and docs.
- `validate-kit.py` catches placeholder comments, reads multi-line descriptions, and checks that the README lists every skill and agent. `agent-security` added to the README.
- CI: `actions/checkout` v7.0.1 and `gitleaks-action` v3.0.0 (Node 24; the Node 20 versions stop working on GitHub's runners), Claude Code 2.1.337 (the current release).
- `swift-vapor`: Vapor 5 is in beta. `.gitignore` covers `.claude/lead-status.md`.

## 0.3.0

- The lead keeps its state in `.claude/lead-status.md` (tasks, worktrees, evidence, decisions, next step), updates it at every step, and resumes from it instead of from memory.
- README: what "opinionated" means for the kit, the domains it covers today and how more are added, and a quick start with the minimum to begin.

## 0.2.0

**Workflow**
- Risk levels (trivial, low, standard, high) decide which agents a task gets, instead of the same three for every change.
- Gates that pass only on evidence (command output, CI runs, reports), recorded in the PR.
- At most three implementers at once by default, and a rule for agents that stop or fail twice.
- Agents grouped in three tiers: core, specialists and delivery.

**Specs and testing**
- `spec-format`: a full template for significant features (intent, requirements, out of scope, scenarios, failure scenarios, security, migration, verification), and the five layers from user intent to test evidence.
- The `product` agent checks a spec against the developer's request before implementation, and checks the result against the user scenarios after.
- `testing-strategy`: mutation testing for high-risk logic, coverage as a diagnostic, and an evidence report the tester returns.

**Security**
- New skill `agent-security`: trust boundaries for the agents themselves, with an example permissions file and a review checklist.
- The security agent names four kinds of review and runs Trivy and Checkov alongside gitleaks, osv-scanner and semgrep; CI adds CodeQL where supported.
- Placeholders replaced with defaults and pointers to the Project section; `minimumskrav-29` filled from the 2024 requirements and their guidance; TLS 1.3 by default.

**Tooling**
- Worktree scripts: `worktree-env.sh`, `worktree-status.sh`, `worktree-cleanup.sh`, with tests.
- `scripts/validate-kit.py` and a CI workflow checking manifests, frontmatter, names, preloaded skills, referenced files, links and placeholders.
- Which skill decides where skills overlap (`project-conventions`), and a lifecycle for third-party skills.
- `apple-hig-expert` restored as the Apple design skill.
- Versioned releases with pinned, latest and development channels.

**Measurement**
- `retrospective` records per-task metrics, and a benchmark procedure compares workflow changes.

## 0.1.0

First public release: the lead template, 16 agents, 49 skills (including vetted third-party skills and the iOS foundation kit template), the MIT licence and the gitleaks workflow.
