#!/usr/bin/env python3
"""Check for version drift between global and project-local agent skills.

Compares only skill names that exist in BOTH the user's global skills directory
and the current project. Repo-specific skills and global-only skills are ignored.

Usage:
  agent-skills-check.py [PROJECT_DIR] [--agent all|claude|codex] [--json]
  agent-skills-check.py --claude-hook
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import sys
from dataclasses import dataclass
from pathlib import Path

IGNORED_NAMES = {".DS_Store", "__pycache__"}
IGNORED_SUFFIXES = (".pyc",)


@dataclass(frozen=True)
class DriftItem:
    agent: str
    skill: str
    global_path: str
    project_path: str
    changed_files: tuple[str, ...]
    only_in_global: tuple[str, ...]
    only_in_project: tuple[str, ...]


def find_search_roots(start: Path) -> list[Path]:
    """Return directories from start up to the nearest git root (or just start)."""
    resolved = start.resolve()
    roots = [resolved]
    for parent in resolved.parents:
        roots.append(parent)
        if (parent / ".git").exists():
            return roots
    # Not inside a git repository; only inspect the target directory itself.
    return [resolved]


def discover_skills(skills_dir: Path) -> dict[str, Path]:
    """Return {skill_name: path} for subdirectories containing SKILL.md."""
    if not skills_dir.is_dir():
        return {}
    found: dict[str, Path] = {}
    try:
        entries = sorted(skills_dir.iterdir(), key=lambda p: p.name)
    except OSError:
        return {}
    for entry in entries:
        if entry.name.startswith("."):
            continue
        try:
            if entry.is_dir() and (entry / "SKILL.md").is_file():
                found[entry.name] = entry
        except OSError:
            continue
    return found


def hash_skill_tree(root: Path) -> dict[str, str]:
    """Hash all regular files in a skill directory, following symlinks safely."""
    files: dict[str, str] = {}
    visited_dirs: set[tuple[int, int]] = set()

    def walk(current: Path, prefix: str) -> None:
        try:
            stat = current.stat()
        except OSError:
            return
        dir_key = (stat.st_dev, stat.st_ino)
        if dir_key in visited_dirs:
            return
        visited_dirs.add(dir_key)

        try:
            entries = sorted(current.iterdir(), key=lambda p: p.name)
        except OSError:
            return

        for entry in entries:
            name = entry.name
            if name in IGNORED_NAMES or name.endswith(IGNORED_SUFFIXES):
                continue
            rel = f"{prefix}/{name}" if prefix else name
            try:
                if entry.is_dir():
                    walk(entry, rel)
                elif entry.is_file():
                    digest = hashlib.sha256()
                    with entry.open("rb") as handle:
                        for chunk in iter(lambda: handle.read(65536), b""):
                            digest.update(chunk)
                    files[rel] = digest.hexdigest()
            except OSError:
                continue

    walk(root, "")
    return files


def check_agent(
    agent: str,
    global_dir: Path,
    project_rel_dirs: tuple[str, ...],
    project_start: Path,
) -> tuple[list[str], list[DriftItem]]:
    """Return (matched_skills, drifted_items) for overlapping skills."""
    global_skills = discover_skills(global_dir)
    if not global_skills:
        return [], []

    global_resolved = global_dir.resolve()
    project_skills: dict[str, Path] = {}

    for root in find_search_roots(project_start):
        for rel_dir in project_rel_dirs:
            candidate_dir = root / rel_dir
            if not candidate_dir.is_dir():
                continue
            try:
                if candidate_dir.resolve() == global_resolved:
                    continue
            except OSError:
                continue
            for name, path in discover_skills(candidate_dir).items():
                project_skills.setdefault(name, path)

    matched: list[str] = []
    drifted: list[DriftItem] = []

    for name in sorted(global_skills.keys() & project_skills.keys()):
        g_path = global_skills[name]
        p_path = project_skills[name]
        try:
            if g_path.resolve() == p_path.resolve():
                matched.append(name)
                continue
        except OSError:
            pass

        g_tree = hash_skill_tree(g_path)
        p_tree = hash_skill_tree(p_path)
        if g_tree == p_tree:
            matched.append(name)
            continue

        only_global = tuple(sorted(g_tree.keys() - p_tree.keys()))
        only_project = tuple(sorted(p_tree.keys() - g_tree.keys()))
        changed = tuple(
            sorted(k for k in (g_tree.keys() & p_tree.keys()) if g_tree[k] != p_tree[k])
        )
        drifted.append(
            DriftItem(
                agent=agent,
                skill=name,
                global_path=str(g_path),
                project_path=str(p_path),
                changed_files=changed,
                only_in_global=only_global,
                only_in_project=only_project,
            )
        )

    return matched, drifted


def default_global_dir(agent: str) -> Path:
    home = Path.home()
    if agent == "claude":
        config_dir = os.environ.get("CLAUDE_CONFIG_DIR")
        return Path(config_dir) / "skills" if config_dir else home / ".claude" / "skills"
    if agent == "codex":
        codex_home = os.environ.get("CODEX_HOME")
        return Path(codex_home) / "skills" if codex_home else home / ".codex" / "skills"
    raise ValueError(f"Unsupported agent: {agent}")


def read_claude_hook_cwd() -> Path | None:
    if sys.stdin.isatty():
        return None
    try:
        raw = sys.stdin.read().strip()
        if not raw:
            return None
        payload = json.loads(raw)
        cwd = payload.get("cwd") if isinstance(payload, dict) else None
        if isinstance(cwd, str) and cwd:
            return Path(cwd)
    except (OSError, json.JSONDecodeError):
        return None
    return None


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Detect version drift between global and project-local agent skills."
    )
    parser.add_argument(
        "project",
        nargs="?",
        default=None,
        help="Project directory to inspect (defaults to current directory).",
    )
    parser.add_argument(
        "--agent",
        choices=("all", "claude", "codex"),
        default=None,
        help="Which agent's global skills to compare (default: all, or claude with --claude-hook).",
    )
    parser.add_argument(
        "--global-dir",
        type=Path,
        default=None,
        help="Override global skills directory (only valid with a single --agent).",
    )
    parser.add_argument(
        "--claude-hook",
        action="store_true",
        help="Emit Claude Code SessionStart JSON when drift is detected and always exit 0.",
    )
    parser.add_argument(
        "--json",
        action="store_true",
        help="Output machine-readable JSON.",
    )
    args = parser.parse_args(argv)

    agent_mode = args.agent or ("claude" if args.claude_hook else "all")
    if args.global_dir is not None and agent_mode == "all":
        parser.error("--global-dir requires --agent claude or --agent codex")

    if args.project is not None:
        project_dir = Path(args.project)
    elif args.claude_hook:
        project_dir = read_claude_hook_cwd() or Path.cwd()
    else:
        project_dir = Path.cwd()

    specs: list[tuple[str, Path, tuple[str, ...]]] = []
    if agent_mode in ("all", "claude"):
        g_dir = args.global_dir if args.global_dir else default_global_dir("claude")
        specs.append(("claude", g_dir, (".claude/skills", ".agents/skills")))
    if agent_mode in ("all", "codex"):
        g_dir = args.global_dir if args.global_dir else default_global_dir("codex")
        specs.append(("codex", g_dir, (".codex/skills", ".agents/skills")))

    all_matched: dict[str, list[str]] = {}
    all_drifted: list[DriftItem] = []

    for agent, g_dir, rel_dirs in specs:
        matched, drifted = check_agent(agent, g_dir, rel_dirs, project_dir)
        all_matched[agent] = matched
        all_drifted.extend(drifted)

    if args.claude_hook:
        if all_drifted:
            names = ", ".join(item.skill for item in all_drifted)
            system_msg = (
                f"Skill drift between ~/.claude/skills and project skills: {names}. "
                "Claude uses your global copies while collaborators get the project copies; "
                "run `agentsync plugin update` (or rebuild dotfiles) to sync."
            )
            context_msg = (
                f"Skill version drift detected for: {names}. "
                "The user's global ~/.claude/skills copies differ from the project's .claude/skills copies. "
                "Claude Code is loading the global copies (which shadow project copies), while collaborators "
                "without the user's global dotfiles will use the project copies. "
                "Run `dotfiles-skills-check` to inspect which files differ."
            )
            payload = {
                "systemMessage": system_msg,
                "hookSpecificOutput": {
                    "hookEventName": "SessionStart",
                    "additionalContext": context_msg,
                },
            }
            print(json.dumps(payload))
        return 0

    if args.json:
        print(
            json.dumps(
                {
                    "project": str(project_dir.resolve()),
                    "matched": all_matched,
                    "drifted": [
                        {
                            "agent": item.agent,
                            "skill": item.skill,
                            "global_path": item.global_path,
                            "project_path": item.project_path,
                            "changed_files": list(item.changed_files),
                            "only_in_global": list(item.only_in_global),
                            "only_in_project": list(item.only_in_project),
                        }
                        for item in all_drifted
                    ],
                },
                indent=2,
            )
        )
        return 1 if all_drifted else 0

    if not all_drifted:
        total_matched = sum(len(v) for v in all_matched.values())
        if total_matched == 0:
            print("OK: no overlapping global/project skills")
        else:
            summary = ", ".join(
                f"{agent}={len(names)}" for agent, names in all_matched.items() if names
            )
            print(f"OK: overlapping global/project skills match ({summary})")
        return 0

    print("DRIFT: overlapping global and project skills differ:", file=sys.stderr)
    for item in all_drifted:
        details: list[str] = []
        if item.changed_files:
            details.append(f"changed: {', '.join(item.changed_files)}")
        if item.only_in_global:
            details.append(f"only in global: {', '.join(item.only_in_global)}")
        if item.only_in_project:
            details.append(f"only in project: {', '.join(item.only_in_project)}")
        detail_str = f" ({'; '.join(details)})" if details else ""
        print(f"  [{item.agent}] {item.skill}{detail_str}", file=sys.stderr)
    print(
        "Run `agentsync plugin update` in this project or rebuild dotfiles to sync.",
        file=sys.stderr,
    )
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
