#!/usr/bin/env python3
"""Fail early on missing tracked literal QA dependencies in an isolated V1 stage.

The production export does not include test fixtures. The QA stage explicitly
copies its contracts and their dependencies after import. A missing historical
fixture should not wait until a lengthy gameplay test fails at its last check.
"""
import argparse
import pathlib
import re
import subprocess

QA_REF = re.compile(r"""["']res://((?:game/tests|tests)/[^"'\n]+\.(?:gd|json|tscn|tres))["']""")


def verify(repo, stage):
    tracked = set(subprocess.check_output(
        ["git", "-C", str(repo), "ls-tree", "-r", "--name-only", "HEAD",
         "world_generation/game/tests", "world_generation/tests"],
        text=True).splitlines())
    missing = []
    referenced = set()
    tests = sorted(p for directory in ("game/tests", "tests") for p in (stage / directory).rglob("*") if p.is_file() and p.suffix in (".gd", ".tscn", ".tres"))
    if not list((stage / "game/tests").glob("*.gd")):
        raise RuntimeError("No V1 gameplay contracts staged")
    for test in tests:
        for rel in QA_REF.findall(test.read_text(encoding="utf-8")):
            path = pathlib.PurePosixPath(rel)
            if path.is_absolute() or ".." in path.parts:
                raise RuntimeError(f"Unsafe QA reference {rel}")
            # Tests can deliberately probe nonexistent fixture paths. Tracked
            # literal references are expected inputs, even with sparse checkout.
            if "world_generation/" + rel not in tracked:
                continue
            referenced.add(rel)
            if not (stage / rel).is_file():
                missing.append((test.relative_to(stage).as_posix(), rel))
    for name, rel in sorted(set(missing)):
        print(f"Missing V1 QA dependency: {name} -> {rel}")
    if missing:
        raise RuntimeError(f"{len(set(missing))} tracked QA dependencies not staged")
    print(f"V1_QA_DEPENDENCIES tests={len(tests)} tracked_literal_dependencies={len(referenced)} missing=0")


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--repo-root", required=True, type=pathlib.Path)
    p.add_argument("--stage", required=True, type=pathlib.Path)
    args = p.parse_args()
    verify(args.repo_root.resolve(), args.stage.resolve())


if __name__ == "__main__":
    main()
