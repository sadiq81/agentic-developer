# Agent kit

A Claude plugin with agents and skills for multi-agent software development. The skills carry working defaults; what differs per project (commands, CI, secret store, contacts) lives in the Project section of each project's `CLAUDE.md`. The repository is both the plugin and its own marketplace. Releases are versioned: installed copies change only when a new version is released.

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
| Pinned release | `/plugin marketplace add sadiq81/agentic-developer#v0.2.0` | Exactly that release, until you add a newer tag |
| Latest release | `/plugin marketplace add sadiq81/agentic-developer`, with auto-update on | Each new release when it's published |
| Development | `claude --plugin-dir ~/path/to/your/clone`, or add the marketplace from the local folder | Your working copy, reloaded at each session start |

**Pin a project** so its workflow only changes when you decide. Run this once in the project and commit the `.claude/settings.json` it writes:

```
claude plugin marketplace add sadiq81/agentic-developer#v0.2.0 --scope project
```

Record the version in the project's `CLAUDE.md` (Project section). Moving to a new release is then a deliberate change: read the changelog, change the tag, test the workflow on a small task.

## Releasing

1. Add the changes under a new heading in `CHANGELOG.md`.
2. Bump `version` in `.claude-plugin/plugin.json`:
   - **major:** a breaking change to the workflow, or an agent or skill renamed or removed
   - **minor:** new agents, skills or rules
   - **patch:** fixes and wording
3. Run `python3 scripts/validate-kit.py`, `claude plugin validate .` and `scripts/test-worktree-scripts.sh`. CI runs them too.
4. Merge, then tag the merge commit `vX.Y.Z` and push the tag.

Skills load in chat, Cowork and Claude Code. Agents load in Cowork and Claude Code; in chat they are ignored. All names carry the plugin prefix: the skill `branching` is `agent-kit:branching`, the agent `reviewer` is `agent-kit:reviewer`.

## Use in a project

The plugin can't carry project instructions, so each project gets its own `CLAUDE.md`. Copy `templates/CLAUDE.md` into the project's root and fill in its Project section; it makes the main session the **lead**. The skills read project-specific values from that section.

Project-specific versions of a skill go in the project's own `.claude/skills/` under a different name, so they don't clash with the plugin's.

## Layout

```
.claude-plugin/plugin.json        the plugin manifest
.claude-plugin/marketplace.json   this repository as a marketplace with one plugin
agents/                           one file per agent
skills/<name>/SKILL.md            one folder per skill
templates/CLAUDE.md               the lead's instructions, copied into each project
docs/third-party-skills.md        where the copied third-party skills come from, and their vetting
scripts/                          the kit's validator and the worktree script tests
CHANGELOG.md                      what changed in each release
```

## Agents

| Agent | Writes | Priority |
| --- | --- | --- |
| implementer | Code (own worktree) | 1 |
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

- **Shared:** project-conventions, branching, spec-format, worktree-workflow, retrospective, skill-vetting
- **Planning:** task-breakdown, user-stories, estimation
- **Code:** stack-template, swift-ios, ios-module, foundation-kit, swift-vapor, systematic-debugging, refactoring, api-design, i18n
- **Testing:** testing-strategy, e2e-testing, performance-testing
- **Review:** code-review, accessibility
- **Architecture:** adr, threat-modelling, c4-diagrams
- **Security:** crypto-resilience, gdpr, owasp-asvs, secrets-management, sbom-supply-chain, minimumskrav-29 (Danish state systems only)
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
```

Changes reach installed copies with the next release (see Releasing). Try them first with `claude --plugin-dir .` in a test project.

## Licence

MIT, see `LICENSE`. The third-party skills listed in `docs/third-party-skills.md` keep their own licences, included in their folders.
