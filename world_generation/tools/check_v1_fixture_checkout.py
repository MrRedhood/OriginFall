#!/usr/bin/env python3
"""Fail early if a literal V1 regression fixture is omitted by sparse checkout."""
from __future__ import annotations
import argparse
from pathlib import Path
import re
import subprocess

FIXTURE = "world_generation/tests/fixtures/"
WORKFLOW = ".github/workflows/android-v1-preview.yml"

def contracts(text: str) -> tuple[set[str], set[str], dict[str, str]]:
    """Extract the literal fixture sources, sparse patterns and immutable pins.

    The workflow's shell uses single literal paths or brace expansion; reject
    unsupported fixture expressions rather than silently misclassifying them.
    """
    patterns: set[str] = set()
    sources: set[str] = set()
    pins: dict[str, str] = {}
    in_sparse = False
    sparse_indent = -1
    for line in text.splitlines():
        if re.match(r"^\s+sparse-checkout:\s*\|\s*$", line):
            in_sparse = True
            sparse_indent = len(line) - len(line.lstrip())
            continue
        if in_sparse:
            if not line.strip():
                continue
            if len(line) - len(line.lstrip()) <= sparse_indent:
                in_sparse = False
            elif line.strip().startswith("/"):
                patterns.add(line.strip().lstrip("/"))
                continue
        line = line.strip()
        if line.startswith("cp " + FIXTURE):
            raw = line[len("cp " + FIXTURE):].split()[0]
            if raw.startswith("{") and raw.endswith("}"):
                names = raw[1:-1].split(",")
            else:
                names = [raw]
            for name in names:
                if not re.fullmatch(r"[A-Za-z0-9_./-]+", name) or ".." in Path(name).parts:
                    raise ValueError("Unsupported V1 fixture copy: " + raw)
                sources.add(FIXTURE + name)
        m = re.fullmatch(r'test "\$\(git hash-object (' + re.escape(FIXTURE) + r'[A-Za-z0-9_./-]+)\)" = ([0-9a-f]{40})', line)
        if m:
            if m[1] in pins and pins[m[1]] != m[2]:
                raise ValueError("Conflicting fixture pin: " + m[1])
            pins[m[1]] = m[2]
    if not patterns or not sources:
        raise ValueError("V1 sparse/fixture copy contract not found")
    return sources, patterns, pins

def verify(text: str, repo: Path, require_present: bool) -> tuple[int, int]:
    sources, patterns, pins = contracts(text)
    required = sources | pins.keys()
    missing = sorted(path for path in required if not any(
        path == pattern or (pattern.endswith("/") and path.startswith(pattern))
        for pattern in patterns))
    if missing:
        raise ValueError("V1 sparse checkout lacks fixture: " + ", ".join(missing))
    for path in sorted(required):
        entry = subprocess.check_output(["git", "-C", str(repo), "ls-tree", "HEAD", "--", path],
                                        text=True).strip()
        if not entry:
            raise ValueError("V1 regression fixture not in exact source tree: " + path)
        sha = entry.split()[2]
        if path in pins and pins[path] != sha:
            raise ValueError("V1 historical fixture pin differs: " + path)
        if require_present:
            local = repo / path
            if not local.is_file() or local.is_symlink():
                raise ValueError("V1 sparse worktree fixture missing: " + path)
            actual = subprocess.check_output(["git", "hash-object", str(local)], text=True).strip()
            if actual != sha:
                raise ValueError("V1 fixture worktree bytes differ: " + path)
    return len(required), len(pins)

def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--repo-root", type=Path, default=Path.cwd())
    parser.add_argument("--require-present", action="store_true")
    args = parser.parse_args()
    repo = args.repo_root.resolve()
    count, pins = verify((repo / WORKFLOW).read_text(), repo, args.require_present)
    print(f"V1_FIXTURE_CHECKOUT_OK fixtures={count} pinned={pins} require_present={int(args.require_present)}")

if __name__ == "__main__":
    main()
