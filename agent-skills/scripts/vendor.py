#!/usr/bin/env python3
"""Refresh vendored upstream skills from vendor/sources.toml.

Usage: vendor.py [SOURCE ...]

Each source is cloned at its configured ref. Every directory directly under
one of its `paths` that contains a SKILL.md is copied, flattened, into
vendor/<source>/skills/<name>. The previous copy is replaced wholesale, so
vendored skills must not be edited in place.
"""

from __future__ import annotations

import shutil
import subprocess
import sys
import tempfile
import tomllib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
VENDOR = ROOT / "vendor"


def git(*args: str) -> str:
    result = subprocess.run(["git", *args], check=True, capture_output=True, text=True)
    return result.stdout.strip()


def update(name: str, source: dict) -> None:
    with tempfile.TemporaryDirectory() as tmp:
        checkout = Path(tmp) / "checkout"
        ref = source.get("ref", "main")
        git("clone", "--quiet", "--depth", "1", "--branch", ref, source["repo"], str(checkout))
        commit = git("-C", str(checkout), "rev-parse", "HEAD")

        exclude = set(source.get("exclude", []))
        found: dict[str, Path] = {}
        for sub in source["paths"]:
            for skill_md in sorted((checkout / sub).glob("*/SKILL.md")):
                skill = skill_md.parent
                if skill.name in exclude:
                    continue
                if skill.name in found:
                    sys.exit(f"{name}: duplicate skill {skill.name!r} in {sub}")
                found[skill.name] = skill
        if not found:
            sys.exit(f"{name}: no skills found under {source['paths']}")

        dest = VENDOR / name
        if dest.exists():
            shutil.rmtree(dest)
        (dest / "skills").mkdir(parents=True)
        for skill_name, skill in sorted(found.items()):
            shutil.copytree(skill, dest / "skills" / skill_name)
        for license_file in source.get("license", ["LICENSE"]):
            shutil.copy2(checkout / license_file, dest / license_file)
        (dest / "UPSTREAM").write_text(f"repo: {source['repo']}\nref: {ref}\ncommit: {commit}\n")

    print(f"{name}: {len(found)} skills at {commit[:12]}")


def main() -> None:
    sources = tomllib.loads((VENDOR / "sources.toml").read_text())
    wanted = sys.argv[1:] or list(sources)
    unknown = [name for name in wanted if name not in sources]
    if unknown:
        sys.exit(f"unknown vendor source(s): {', '.join(unknown)}")
    for name in wanted:
        update(name, sources[name])


if __name__ == "__main__":
    main()
