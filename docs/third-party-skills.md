# Third-party skills

These skills are copied into `skills/` so the plugin always has them. Each was reviewed with `skill-vetting` at the commit below.

## Lifecycle

Every third-party skill goes through these steps when it's added, when its source changes, straight away when a security advisory or reported issue touches its source, and at least every six months (next review: 2027-06):

1. **Provenance:** the source repository, path and exact commit.
2. **Licence:** one that allows copying (MIT, Apache-2.0, BSD); the licence file is kept in the skill's folder.
3. **Security:** `skill-vetting`: what it instructs, what its scripts run, what they reach.
4. **Quality:** it does what its description says, and doesn't contradict our own skills (see "When skills overlap" in `project-conventions`).
5. **Compatibility:** `scripts/validate-kit.py` passes, and the skill loads with the plugin.
6. **Version tracking:** the commit in the table below; updates copy a new commit over and go through these steps again. Review the diff between the vetted commit and the new one, not only the new version: look first at changed or new scripts, new network calls, new tools or permissions the skill asks for, and a changed licence.
7. **Reassessment:** at the review date, check the source for changes and security issues, and remove skills nobody uses.

| Skill | Source | Commit | Licence | Vetted | Verdict | Used by |
| --- | --- | --- | --- | --- | --- | --- |
| grilling | [mattpocock/skills](https://github.com/mattpocock/skills) `skills/productivity/grilling` | `9169c92` | MIT | 2026-12-08 | install | lead, planner, product, architecture-advisor |
| grill-me | [mattpocock/skills](https://github.com/mattpocock/skills) `skills/productivity/grill-me` | `9169c92` | MIT | 2026-12-08 | install | the developer (`/grill-me`; it only calls `grilling`) |
| humanizer | [blader/humanizer](https://github.com/blader/humanizer) | `a32f244` | MIT | 2026-12-08 | install | docs-writer, release-notes |
| frontend-design | [anthropics/skills](https://github.com/anthropics/skills) `skills/frontend-design` | `c82f95b` | Apache-2.0 | 2026-12-08 | install | reviewer, ux-reviewer (web) |
| skill-creator | [anthropics/skills](https://github.com/anthropics/skills) `skills/skill-creator` | `c82f95b` | Apache-2.0 | 2026-12-08 | install | lead |
| apple-hig-expert | [alirezarezvani/claude-skills](https://github.com/alirezarezvani/claude-skills) `product-team/apple-hig-expert/skills/apple-hig-expert` | `40b19f3` | MIT | 2026-12-08 | install | ux-reviewer, reviewer, implementer (iOS) |

## Vetting notes

- **grilling / grill-me:** instructions only, no scripts or network use. `grill-me` can't be invoked by the model (`disable-model-invocation`), so agents use `grilling`. Inside a subagent the questions go back to the lead, which asks the developer.
- **humanizer:** instructions only. Dropped the README, changelog and other agents' manifests; kept `SKILL.md` and the licence.
- **frontend-design:** instructions only.
- **skill-creator:** its scripts start nested `claude -p` runs (they cost usage), stop whatever process listens on the review server's port (`lsof` + `SIGTERM`), open a browser, and the HTML report loads Google Fonts. No secrets read, nothing sent elsewhere. Run its scripts only when the developer asks for evals.
- **apple-hig-expert:** instructions, references and an audit template. `scripts/hig_checker.py` only reads the JSON file it's given and computes contrast and tap-target checks; no network, no writes. The skill tells agents to check claims against Apple's live HIG pages.
