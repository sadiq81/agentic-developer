#!/usr/bin/env python3
"""Checks the kit: manifests and versions, skills, agents and their permissions, hooks,
third-party skills, documentation, links and leftover placeholders.

Usage: python3 scripts/validate-kit.py [--root DIR] [--tag vX.Y.Z]
  --root  the kit to check (default: the repository this script is in)
  --tag   a release tag that must match the version in plugin.json (CI passes it on tag pushes)
Exit code 0 when everything passes, 1 otherwise. Standard library only.
"""
import argparse
import json
import os
import re
import sys
from pathlib import Path

NAME = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
VERSION = re.compile(r"^\d+\.\d+\.\d+$")
KNOWN_TOOLS = {
    "Read", "Grep", "Glob", "Bash", "Write", "Edit", "MultiEdit", "NotebookEdit",
    "WebSearch", "WebFetch", "Skill", "Agent", "Task", "TodoWrite", "TaskCreate", "TaskUpdate",
}
WRITE_TOOLS = {"Write", "Edit", "MultiEdit", "NotebookEdit"}
MAX_TURNS = range(10, 201)


class Kit:
    def __init__(self, root):
        self.root = Path(root).resolve()
        self.errors = []
        self.prefix = "agent-kit"
        self.version = None
        self.skills = set()
        self.agents = {}

    def error(self, path, message):
        try:
            where = Path(path).resolve().relative_to(self.root)
        except ValueError:
            where = path
        self.errors.append(f"{where}: {message}")

    # Helpers

    def frontmatter(self, path):
        """The frontmatter as a dict of top-level keys (values as raw text)."""
        text = path.read_text(encoding="utf-8")
        if not text.startswith("---\n"):
            self.error(path, "no frontmatter")
            return {}
        end = text.find("\n---", 4)
        if end == -1:
            self.error(path, "frontmatter is not closed")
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

    @staticmethod
    def description_of(fields):
        """A YAML block scalar (| or >) is joined from its indented lines."""
        value = fields.get("description", "").strip()
        first, _, rest = value.partition("\n")
        if first in ("|", ">", "|-", ">-", "|+", ">+"):
            return " ".join(line.strip() for line in rest.splitlines()).strip()
        return value.strip("\"'")

    @staticmethod
    def tool_list(value):
        return {t.strip() for t in value.split(",") if t.strip()}

    # Checks

    def check_manifests(self, tag=None):
        plugin_path = self.root / ".claude-plugin" / "plugin.json"
        market_path = self.root / ".claude-plugin" / "marketplace.json"
        try:
            plugin = json.loads(plugin_path.read_text())
            market = json.loads(market_path.read_text())
        except (OSError, json.JSONDecodeError) as exc:
            self.errors.append(f".claude-plugin: {exc}")
            return
        name = plugin.get("name", "")
        if not NAME.match(name):
            self.error(plugin_path, "name must be kebab-case")
        self.prefix = name or self.prefix
        entry = next((p for p in market.get("plugins", []) if p.get("name") == name), None)
        if entry is None:
            self.error(market_path, f"no entry named {name!r}, the name in plugin.json")
        elif "version" in entry:
            self.error(market_path, "set the version in plugin.json only, not in marketplace.json")

        self.version = plugin.get("version")
        if not self.version:
            self.error(plugin_path, "version is required (installed copies only update when it changes)")
            return
        if not VERSION.match(self.version):
            self.error(plugin_path, f"version {self.version!r} is not MAJOR.MINOR.PATCH")
        changelog = self.root / "CHANGELOG.md"
        if not changelog.exists() or not re.search(rf"^## {re.escape(self.version)}\s*$", changelog.read_text(), re.M):
            self.error(plugin_path, f"version {self.version} has no '## {self.version}' section in CHANGELOG.md")
        if tag is not None and tag != f"v{self.version}":
            self.error(plugin_path, f"release tag {tag} doesn't match version {self.version} (expected v{self.version})")

    def check_skills(self):
        for folder in sorted(p for p in (self.root / "skills").iterdir() if p.is_dir()):
            skill_md = folder / "SKILL.md"
            if not NAME.match(folder.name):
                self.error(folder, "folder name must be kebab-case")
            if not skill_md.exists():
                self.error(folder, "missing SKILL.md")
                continue
            self.skills.add(folder.name)
            fields = self.frontmatter(skill_md)
            if fields.get("name") != folder.name:
                self.error(skill_md, f"name {fields.get('name')!r} must equal the folder name {folder.name!r}")
            description = self.description_of(fields)
            if not description:
                self.error(skill_md, "missing description")
            if "<" in description or ">" in description:
                self.error(skill_md, "description must not contain angle brackets")
            if len(description) > 1024:
                self.error(skill_md, f"description is {len(description)} characters; the limit is 1024")

    def check_agents(self):
        sys.path.insert(0, str(self.root / "skills" / "worktree-workflow" / "scripts"))
        try:
            import path_policy
            read_only = {n for n, r in path_policy.ROLES.items() if r == "read-only"}
        except ImportError:
            self.errors.append("skills/worktree-workflow/scripts/path_policy.py: missing")
            read_only = set()
        finally:
            sys.path.pop(0)

        for agent in sorted((self.root / "agents").glob("*.md")):
            fields = self.frontmatter(agent)
            self.agents[agent.stem] = fields
            if fields.get("name") != agent.stem:
                self.error(agent, f"name {fields.get('name')!r} must equal the file name {agent.stem!r}")
            if not self.description_of(fields):
                self.error(agent, "missing description")
            if fields.get("isolation") == "worktree":
                self.error(agent, "isolation: worktree branches from the default branch; the lead creates worktrees instead")

            tools = self.tool_list(fields.get("tools", ""))
            disallowed = self.tool_list(fields.get("disallowedTools", ""))
            if not tools:
                self.error(agent, "needs an explicit tools list")
            for tool in sorted((tools | disallowed) - KNOWN_TOOLS):
                self.error(agent, f"unknown tool {tool!r}")
            if tools and "Skill" not in tools:
                self.error(agent, "needs the Skill tool to load skills on demand")
            if agent.stem in read_only and (tools - disallowed) & WRITE_TOOLS:
                self.error(agent, f"is read-only but has {sorted((tools - disallowed) & WRITE_TOOLS)}")

            turns = fields.get("maxTurns", "")
            if not turns.isdigit():
                self.error(agent, "needs maxTurns, a whole number")
            elif int(turns) not in MAX_TURNS:
                self.error(agent, f"maxTurns {turns} is outside {MAX_TURNS.start}-{MAX_TURNS.stop - 1}")

            for line in fields.get("skills", "").splitlines():
                ref = line.strip().lstrip("- ").strip()
                if not ref:
                    continue
                name = ref.split(":", 1)[1] if ref.startswith(self.prefix + ":") else None
                if name is None:
                    self.error(agent, f"preloaded skill {ref!r} must be written as {self.prefix}:<skill>")
                elif name not in self.skills:
                    self.error(agent, f"preloads {ref!r}, but skills/{name} doesn't exist")

    def check_hooks(self):
        hooks_json = self.root / "hooks" / "hooks.json"
        if not hooks_json.exists():
            return
        try:
            hooks = json.loads(hooks_json.read_text()).get("hooks", {})
        except json.JSONDecodeError as exc:
            self.error(hooks_json, f"invalid JSON: {exc}")
            return
        for event, groups in hooks.items():
            for group in groups:
                for hook in group.get("hooks", []):
                    for script in re.findall(r"\$\{CLAUDE_PLUGIN_ROOT\}/([\w./-]+)", hook.get("command", "")):
                        path = self.root / script
                        if not path.exists():
                            self.error(hooks_json, f"{event} runs {script}, which doesn't exist")
                        elif not os.access(path, os.X_OK):
                            self.error(hooks_json, f"{event} runs {script}, which isn't executable")

    def check_third_party(self):
        doc = self.root / "docs" / "third-party-skills.md"
        if not doc.exists():
            return
        for row in re.findall(r"^\|\s*([a-z0-9-]+)\s*\|\s*\[", doc.read_text(), re.M):
            folder = self.root / "skills" / row
            if not folder.exists():
                self.error(doc, f"lists {row}, but skills/{row} doesn't exist")
            elif not any(folder.glob("LICENSE*")):
                self.error(folder, "a copied third-party skill needs its licence file")

    def check_markdown(self):
        link = re.compile(r"\[[^\]]*\]\(([^)\s]+)\)")
        skill_file = re.compile(r"`((?:references|scripts|templates)/[\w./-]+)`")
        prefixed = re.compile(re.escape(self.prefix) + r":([a-z0-9-]+)")
        for doc in (p for p in self.root.rglob("*.md") if ".git" not in p.parts):
            text = doc.read_text(encoding="utf-8")
            prose = re.sub(r"```.*?```", "", text, flags=re.S)  # code blocks hold examples, not links
            for target in link.findall(prose):
                if re.match(r"^[a-z]+:", target) or target.startswith("#"):
                    continue
                path = target.split("#", 1)[0]
                if path and not (doc.parent / path).exists():
                    self.error(doc, f"broken link to {target}")
            if doc.name == "SKILL.md":
                for ref in skill_file.findall(prose):
                    if not (doc.parent / ref).exists() and not (self.root / ref).exists() and "<" not in ref:
                        self.error(doc, f"refers to {ref}, which exists neither in this skill nor in the repository")
            for name in prefixed.findall(prose):
                if name not in self.skills and not (self.root / "agents" / f"{name}.md").exists():
                    self.error(doc, f"refers to {self.prefix}:{name}, which is neither a skill nor an agent")
            # stack-template's placeholders are the point; the changelog may describe removed ones.
            if (re.search(r"<placeholder|<!--\s*placeholder", text, re.I)
                    and "stack-template" not in doc.parts and doc.name != "CHANGELOG.md"):
                self.error(doc, "contains a <placeholder>")

    def check_readme(self):
        readme = self.root / "README.md"
        text = readme.read_text(encoding="utf-8")
        section = re.search(r"^## Skills\s*$(.*?)(?=^## |\Z)", text, re.M | re.S)
        if not section:
            self.error(readme, "has no '## Skills' section")
        listed = section.group(1) if section else ""
        for name in sorted(self.skills):
            if not re.search(rf"(?<![\w-]){re.escape(name)}(?![\w-])", listed):
                self.error(readme, f"doesn't list the skill {name} in its Skills section")
        for name in sorted(self.agents):
            if not re.search(rf"^\|\s*`?{re.escape(name)}`?\s*\|", text, re.M):
                self.error(readme, f"doesn't list the agent {name}")

    def run(self, tag=None):
        self.check_manifests(tag)
        self.check_skills()
        self.check_agents()
        self.check_hooks()
        self.check_third_party()
        self.check_markdown()
        self.check_readme()
        return self.errors


def main():
    parser = argparse.ArgumentParser(description="Check the agent kit.")
    parser.add_argument("--root", default=Path(__file__).resolve().parent.parent)
    parser.add_argument("--tag")
    args = parser.parse_args()
    kit = Kit(args.root)
    errors = kit.run(args.tag)
    if errors:
        print("\n".join(errors))
        print(f"\n{len(errors)} problem(s)")
        return 1
    print(f"ok: version {kit.version}, {len(kit.skills)} skills, {len(kit.agents)} agents")
    return 0


if __name__ == "__main__":
    sys.exit(main())
