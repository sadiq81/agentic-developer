# Third-party skills

These skills are copied into `skills/` so the plugin always has them. Each was reviewed with `skill-vetting` at the commit below. To update one, vet the new commit, copy it over and update this table.

| Skill | Source | Commit | Licence | Vetted | Verdict | Used by |
| --- | --- | --- | --- | --- | --- | --- |
| grilling | [mattpocock/skills](https://github.com/mattpocock/skills) `skills/productivity/grilling` | `9169c92` | MIT | 2026-12-08 | install | lead, planner, product, architecture-advisor |
| grill-me | [mattpocock/skills](https://github.com/mattpocock/skills) `skills/productivity/grill-me` | `9169c92` | MIT | 2026-12-08 | install | the developer (`/grill-me`; it only calls `grilling`) |
| humanizer | [blader/humanizer](https://github.com/blader/humanizer) | `a32f244` | MIT | 2026-12-08 | install | docs-writer, release-notes |
| frontend-design | [anthropics/skills](https://github.com/anthropics/skills) `skills/frontend-design` | `c82f95b` | Apache-2.0 | 2026-12-08 | install | reviewer, ux-reviewer (web) |
| skill-creator | [anthropics/skills](https://github.com/anthropics/skills) `skills/skill-creator` | `c82f95b` | Apache-2.0 | 2026-12-08 | install | lead |
| apple-design | not chosen yet | - | - | - | - | reviewer, ux-reviewer, implementer (iOS) |

## Vetting notes

- **grilling / grill-me:** instructions only, no scripts or network use. `grill-me` can't be invoked by the model (`disable-model-invocation`), so agents use `grilling`. Inside a subagent the questions go back to the lead, which asks the developer.
- **humanizer:** instructions only. Dropped the README, changelog and other agents' manifests; kept `SKILL.md` and the licence.
- **frontend-design:** instructions only.
- **skill-creator:** its scripts start nested `claude -p` runs (they cost usage), stop whatever process listens on the review server's port (`lsof` + `SIGTERM`), open a browser, and the HTML report loads Google Fonts. No secrets read, nothing sent elsewhere. Run its scripts only when the developer asks for evals.
