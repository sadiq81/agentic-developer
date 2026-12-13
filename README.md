# Agent kit

A Claude plugin with agents and skills for multi-agent software development. The skills carry working defaults; what differs per project (commands, CI, secret store, contacts) lives in the Project section of each project's `CLAUDE.md`. The repository is both the plugin and its own marketplace. Releases are versioned: installed copies change only when a new version is released.

## Opinionated by design

Each skill picks one way of doing things and says so: one architecture, one branching model, one test approach, one set of tools. An agent that follows a clear rule does better than one weighing options, so the skills don't offer menus. A project can still override a default in its `CLAUDE.md`.

The domains covered today:

| Domain | Skills |
| --- | --- |
| Native iOS apps (SwiftUI, MVVM-CS) | `swift-ios`, `ios-module`, `foundation-kit`, `app-store-release`, `apple-hig-expert` |
| Swift servers (Vapor) on Heroku | `swift-vapor`, `heroku` |
| Danish public-sector compliance | `minimumskrav-29`, `gdpr` |
| Any stack: workflow, testing, security, data, operations | the rest |

More domains will be added the same way: one opinionated stack skill each, written from real projects, starting from `stack-template`. Until a stack has its own skill, the general skills still apply, and the project's `CLAUDE.md` names the stack's commands.

## Quick start

You don't need the whole kit on day one.

1. Install the plugin (below).
2. Copy `templates/CLAUDE.md` into your project's root, and fill in **What**, **Stack skill**, **Build**, **Test** and **Languages** in its Project section. Copy `templates/settings.json` to `.claude/settings.json`. It turns on the sandbox, keeps the file tools away from common secret files (env files, keys, certificates, Terraform state, SSH, AWS and Kubernetes credentials), and asks before pushes, installs, Heroku, Azure, Terraform, fastlane, PR merges, new git remotes and fetches from URLs. Add your git host and registries to its allowlist if they aren't GitHub, npm or PyPI (`agent-security`). Leave the rest for later.
3. Give the lead a task. At **normal** risk (most work) it runs the implementer in a worktree, which writes the code and tests, then a reviewer on Sonnet, and merges once the build and tests pass and the review has no blocking findings.
4. Use **high** risk for auth, data, payments, infrastructure and the like: that adds a separate tester and the security agent. Gates, metrics, pinned versions and the other Project fields can come later.

## Install

**claude.ai, the Claude desktop app and Cowork:** Customize → Plugins → Add → Add marketplace → `sadiq81/agentic-developer`, then install **agent-kit**. The plugin is saved to your account, so it is also available in Claude Code when you sign in with the same account.

**Claude Code in a terminal:**

```
/plugin marketplace add sadiq81/agentic-developer
/plugin install agent-kit@agent-kit
```

## Versions and channels

The plugin follows semantic versioning (`version` in `.claude-plugin/plugin.json`, history in `CHANGELOG.md`). Installed copies update only when the version changes, so work merged between releases doesn't reach anyone.

| Channel | How | Gets |
| --- | --- | --- |
| Pinned release | `/plugin marketplace add sadiq81/agentic-developer#v0.7.0` | Exactly that release, until you deliberately change the pinned tag |
| Latest release | `/plugin marketplace add sadiq81/agentic-developer`, with auto-update on | Each new release when it's published |
| Development | `claude --plugin-dir ~/path/to/your/clone`, or add the marketplace from the local folder | Your working copy, reloaded at each session start |

**Pin a project** so its workflow only changes when you decide. Run this once in the project and commit the `.claude/settings.json` it writes:

```
claude plugin marketplace add sadiq81/agentic-developer#v0.7.0 --scope project
```

Record the version in the project's `CLAUDE.md` (Project section). Moving to a new release is then a deliberate change: read the changelog, change the tag, test the workflow on a small task.

## Releasing

1. Add the changes under a new heading in `CHANGELOG.md`.
2. Bump `version` in `.claude-plugin/plugin.json`:
   - **major:** a breaking change to the workflow, or an agent or skill renamed or removed
   - **minor:** new agents, skills or rules
   - **patch:** fixes and wording
3. Run the checks below. CI runs them too, on Ubuntu and macOS, and on a release tag it also checks that the tag matches the version.
4. Merge, then tag the merge commit `vX.Y.Z` and push the tag.

Skills load in chat, Cowork and Claude Code. Agents load in Cowork and Claude Code; in chat they are ignored. All names carry the plugin prefix: the skill `branching` is `agent-kit:branching`, the agent `reviewer` is `agent-kit:reviewer`.

## Use in a project

The plugin can't carry project instructions, so each project gets its own `CLAUDE.md`. Copy `templates/CLAUDE.md` into the project's root and fill in its Project section; it makes the main session the **lead**. Copy `templates/settings.json` to the project's `.claude/settings.json` as well: plugin agents can't carry their own permission rules, so the project's settings enforce them (`agent-security`). The skills read project-specific values from that section.

Project-specific versions of a skill go in the project's own `.claude/skills/` under a different name, so they don't clash with the plugin's.

## Layout

```
.claude-plugin/plugin.json        the plugin manifest
.claude-plugin/marketplace.json   this repository as a marketplace with one plugin
agents/                           one file per agent
skills/<name>/SKILL.md            one folder per skill
templates/CLAUDE.md               the lead's instructions, copied into each project
templates/settings.json           permission rules, copied to each project's .claude/settings.json
hooks/                            the session-start hook (shows the lead its saved state) and the write hook (keeps agents to their files)
docs/third-party-skills.md        where the copied third-party skills come from, and their vetting
scripts/                          the kit's validator and the worktree script tests
tests/                            tests for the validator and the agent file rules
CHANGELOG.md                      what changed in each release
```

## Agents

| Agent | Writes | Priority |
| --- | --- | --- |
| implementer | Code (in the worktree the lead creates) | 1 |
| tester | Tests | 1 |
| reviewer | Nothing | 1 |
| planner | Nothing | 2 |
| architecture-advisor | ADRs only | 2 |
| security-compliance | Nothing | 2 |
| explorer | Nothing | 2 |
| integrator | Merges, hotspot files | 2 |
| environment | Nothing | 2 |
| debugger | Failing test + fix suggestion | 3 |
| docs-writer | Docs | 3 |
| product | Nothing | 3 |
| ux-reviewer | Nothing | 3 |
| devops | Infra and pipelines | 3 |
| data | Migrations | 3 |
| maintenance | Dependency updates (own worktree) | 3 |

## Skills

- **Shared:** project-conventions, lead-workflow, branching, spec-format, worktree-workflow, retrospective, skill-vetting
- **Planning:** task-breakdown, user-stories, estimation
- **Code:** stack-template, swift-ios, ios-module, foundation-kit, swift-vapor, systematic-debugging, refactoring, api-design, i18n
- **Testing:** testing-strategy, e2e-testing, performance-testing
- **Review:** code-review, accessibility
- **Architecture:** adr, threat-modelling, c4-diagrams
- **Security:** agent-security, crypto-resilience, gdpr, owasp-asvs, secrets-management, sbom-supply-chain, minimumskrav-29 (Danish state systems only)
- **Data:** data-modelling, migrations, backup-restore
- **Ops:** ci-pipeline, containers, heroku, iac, observability, incident-response
- **Release:** release-notes, versioning, app-store-release
- **Third-party, copied in:** grilling, grill-me, humanizer, frontend-design, skill-creator, apple-hig-expert (sources and vetting in `docs/third-party-skills.md`)

## Security source documents

Put the current source texts in the project's `docs/security/`: the ASVS version you target, and for Danish state systems the technical minimum requirements from sikkerdigital.dk. The security skills cite these documents, not memory.

## Changing the kit

Work on a branch and open a PR to `main`. Before pushing, check:

```
python3 scripts/validate-kit.py
claude plugin validate .
scripts/test-worktree-scripts.sh
python3 -m unittest discover -s tests
shellcheck -x skills/worktree-workflow/scripts/*.sh hooks/*.sh scripts/*.sh
```

Changes reach installed copies with the next release (see Releasing). Try them first with `claude --plugin-dir .` in a test project.

## Licence

MIT, see `LICENSE`. The third-party skills listed in `docs/third-party-skills.md` keep their own licences, included in their folders.
