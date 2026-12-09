#!/usr/bin/env python3
"""Checks the kit's structure: manifests, skill and agent frontmatter, names,
preloaded skills, referenced files, relative links and leftover placeholders.

Usage: python3 scripts/validate-kit.py   (from the repository root)
Exit code 0 when everything passes, 1 otherwise. Standard library only.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
NAME = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
errors = []


def error(path, message):
    errors.append(f"{path.relative_to(ROOT)}: {message}")


def frontmatter(path):
    """Returns the frontmatter as a dict of top-level keys (values as raw text)."""
    text = path.read_text(encoding="utf-8")
    if not text.startswith("---\n"):
        error(path, "no frontmatter")
        return {}
    end = text.find("\n---", 4)
    if end == -1:
        error(path, "frontmatter is not closed")
        return {}
    fields, key = {}, None
    for line in text[4:end].splitlines():
        match = re.match(r"^([A-Za-z_-]+):\s*(.*)$", line)
        if match:
            key = match.group(1)
            fields[key] = match.group(2).strip()
        elif key and line.startswith((" ", "\t")):
            fields[key] += "\n" + line.strip()
    return fields


def description_of(fields):
    """The description as text: a YAML block scalar (| or >) is joined from its indented lines."""
    value = fields.get("description", "").strip()
    first, _, rest = value.partition("\n")
    if first in ("|", ">", "|-", ">-", "|+", ">+"):
        return " ".join(line.strip() for line in rest.splitlines()).strip()
    return value.strip("\"'")


# Manifests
plugin_path = ROOT / ".claude-plugin" / "plugin.json"
market_path = ROOT / ".claude-plugin" / "marketplace.json"
try:
    plugin = json.loads(plugin_path.read_text())
    market = json.loads(market_path.read_text())
    if not NAME.match(plugin.get("name", "")):
        error(plugin_path, "name must be kebab-case")
    entry = next((p for p in market.get("plugins", []) if p.get("name") == plugin.get("name")), None)
    if entry is None:
        error(market_path, f"no entry named {plugin.get('name')!r}, the name in plugin.json")
    elif "version" in entry and "version" in plugin:
        error(market_path, "version is set in both marketplace.json and plugin.json; keep it in plugin.json only")
    version = plugin.get("version")
    if version and not re.match(r"^\d+\.\d+\.\d+$", version):
        error(plugin_path, f"version {version!r} is not MAJOR.MINOR.PATCH")
    prefix = plugin.get("name", "agent-kit")
    changelog = ROOT / "CHANGELOG.md"
    if version and (not changelog.exists() or f"## {version}" not in changelog.read_text()):
        error(plugin_path, f"version {version} has no '## {version}' section in CHANGELOG.md")
except (OSError, json.JSONDecodeError) as exc:
    errors.append(f".claude-plugin: {exc}")
    prefix = "agent-kit"

# Skills
skills_dir = ROOT / "skills"
skills = set()
for folder in sorted(p for p in skills_dir.iterdir() if p.is_dir()):
    skill_md = folder / "SKILL.md"
    if not NAME.match(folder.name):
        error(folder, "folder name must be kebab-case")
    if not skill_md.exists():
        error(folder, "missing SKILL.md")
        continue
    skills.add(folder.name)
    fields = frontmatter(skill_md)
    if fields.get("name") != folder.name:
        error(skill_md, f"name {fields.get('name')!r} must equal the folder name {folder.name!r}")
    description = description_of(fields)
    if not description:
        error(skill_md, "missing description")
    if "<" in description or ">" in description:
        error(skill_md, "description must not contain angle brackets")
    if len(description) > 1024:
        error(skill_md, f"description is {len(description)} characters; the limit is 1024")

# Agents
agents_dir = ROOT / "agents"
for agent in sorted(agents_dir.glob("*.md")):
    fields = frontmatter(agent)
    if fields.get("name") != agent.stem:
        error(agent, f"name {fields.get('name')!r} must equal the file name {agent.stem!r}")
    if not description_of(fields):
        error(agent, "missing description")
    for line in fields.get("skills", "").splitlines():
        ref = line.strip().lstrip("- ").strip()
        if not ref:
            continue
        name = ref.split(":", 1)[1] if ref.startswith(prefix + ":") else None
        if name is None:
            error(agent, f"preloaded skill {ref!r} must be written as {prefix}:<skill>")
        elif name not in skills:
            error(agent, f"preloads {ref!r}, but skills/{name} doesn't exist")

# Markdown: relative links, referenced skill files, plugin-prefixed names, placeholders
own_markdown = [p for p in ROOT.rglob("*.md") if ".git" not in p.parts]
LINK = re.compile(r"\[[^\]]*\]\(([^)\s]+)\)")
SKILL_FILE = re.compile(r"`((?:references|scripts|templates)/[\w./-]+)`")
PREFIXED = re.compile(re.escape(prefix) + r":([a-z0-9-]+)")
for doc in own_markdown:
    text = doc.read_text(encoding="utf-8")
    # Code blocks hold examples, not links.
    prose = re.sub(r"```.*?```", "", text, flags=re.S)
    for target in LINK.findall(prose):
        if re.match(r"^[a-z]+:", target) or target.startswith("#"):
            continue
        path = target.split("#", 1)[0]
        if path and not (doc.parent / path).exists():
            error(doc, f"broken link to {target}")
    if doc.name == "SKILL.md":
        for ref in SKILL_FILE.findall(prose):
            if not (doc.parent / ref).exists() and not (ROOT / ref).exists() and "<" not in ref:
                error(doc, f"refers to {ref}, which exists neither in this skill nor in the repository")
    for name in PREFIXED.findall(prose):
        if name not in skills and not (agents_dir / f"{name}.md").exists():
            error(doc, f"refers to {prefix}:{name}, which is neither a skill nor an agent")
    # stack-template's placeholders are the point; the changelog may describe removed ones.
    if re.search(r"<placeholder|<!--\s*placeholder", text, re.I) and "stack-template" not in doc.parts and doc.name != "CHANGELOG.md":
        error(doc, "contains a <placeholder>")

# README lists every skill and agent
readme = ROOT / "README.md"
readme_text = readme.read_text(encoding="utf-8")
for name in sorted(skills):
    if not re.search(rf"(?<![\w-]){re.escape(name)}(?![\w-])", readme_text):
        error(readme, f"doesn't list the skill {name}")
for agent in sorted(agents_dir.glob("*.md")):
    if not re.search(rf"^\|\s*`?{re.escape(agent.stem)}`?\s*\|", readme_text, re.M):
        error(readme, f"doesn't list the agent {agent.stem}")

if errors:
    print("\n".join(errors))
    print(f"\n{len(errors)} problem(s)")
    sys.exit(1)
print(f"ok: {len(skills)} skills, {len(list(agents_dir.glob('*.md')))} agents")
