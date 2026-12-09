# Changelog

The kit follows semantic versioning. Installed copies update when `version` in `.claude-plugin/plugin.json` changes; each release is tagged `vX.Y.Z`.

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
