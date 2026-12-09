---
name: skill-vetting
description: Review a third-party skill, plugin, agent or MCP server before installing it - what it instructs, what it runs, what it can reach - and pin it to a version. Use before installing anything from outside this repo.
---

# Skill vetting

A skill is instructions your agents will follow, and sometimes scripts they will run. Treat installing one like adding a dependency with shell access.

## Steps

1. **Source.** Who publishes it? Is the repo public? Is it maintained? How many users does it have? A video or social-media post is not a source; find the repo.
2. **Read every file.** That means SKILL.md, the reference files and the scripts, not just the README.
3. **Instructions.** Look for anything that:
   - widens permissions, or turns off confirmations or safety checks
   - tells the agent to fetch and follow remote content
   - sends code, data or environment variables anywhere
   - conflicts with CLAUDE.md or `project-conventions`
4. **Scripts and commands.** Note network calls, writes outside the repo, `curl | sh`, obfuscated code, package installs, and anything that reads secrets, `~/.ssh` or env files.
5. **MCP servers and plugins.** List every tool they expose, and note which can write, send or delete.
6. **Pin it.** Install from a specific commit or tag, never from a moving branch. Record the source and the commit.
7. **Least privilege.** Preload it only into the agents that need it.

## Verdict

```markdown
**Skill:** <name> - <repo URL> @ <commit>
**Verdict:** install | install with changes | don't install
**Findings:** ...
**Changes made:** ... (e.g. removed a script, narrowed tools)
```

Record installed third-party skills in `docs/third-party-skills.md`: name, source, commit, date, verdict. Re-vet when you update to a new commit, by reading the diff from the vetted commit: changed scripts, new network calls, new tools or permissions, a changed licence. Re-vet straight away, without waiting for the scheduled review, when a security advisory or reported issue touches the skill's source.
