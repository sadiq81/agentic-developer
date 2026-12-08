# Agent kit

A Claude plugin with agents and skills for multi-agent software development. The skills carry working defaults; what differs per project (commands, CI, secret store, contacts) lives in the Project section of each project's `CLAUDE.md`. The repository is both the plugin and its own marketplace, so a push to `main` is how the kit is updated everywhere.

## Install

**claude.ai, the Claude desktop app and Cowork:** Customize → Plugins → Add → Add marketplace → `sadiq81/agentic-developer`, then install **agent-kit**. The plugin is saved to your account, so it is also available in Claude Code when you sign in with the same account.

**Claude Code in a terminal:**

```
/plugin marketplace add sadiq81/agentic-developer
/plugin install agent-kit@agent-kit
```

**Updates:** the plugin has no fixed version, so every push to `main` is a new version. Turn on auto-update for the marketplace, or run `/plugin marketplace update agent-kit`.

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
- **Third-party, copied in:** grilling, grill-me, humanizer, frontend-design, skill-creator (sources and vetting in `docs/third-party-skills.md`)

## Security source documents

Put the current source texts in the project's `docs/security/`: the ASVS version you target, and for Danish state systems the technical minimum requirements from sikkerdigital.dk. The security skills cite these documents, not memory.

## Changing the kit

Edit, then check before pushing:

```
claude plugin validate .
```

Push to `main`. Installed copies pick up the change on their next update.

## Licence

MIT, see `LICENSE`. The third-party skills listed in `docs/third-party-skills.md` keep their own licences, included in their folders.
