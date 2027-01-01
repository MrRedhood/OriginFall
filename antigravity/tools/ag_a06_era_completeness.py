#!/usr/bin/env python3
"""AG-A06: Era & technology-token completeness audit for OriginFall.

Reconciles:
- world_generation/data/production_catalog.json (11 eras, 42 tech tokens, 2,583 resources, 855 recipes)
- world_generation/tests/fixtures/city_playability_manifest.json (live playable vs reference-only IDs)

Outputs exact per-era and per-technology-token playable vs reference-only counts
and highlights zero-playable eras / blocked tokens without editing any live file.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import sys
from collections import Counter, defaultdict
from pathlib import Path
from typing import Any


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as fh:
        for chunk in iter(lambda: fh.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def build_report(repo_root: Path) -> dict[str, Any]:
    pc_path = repo_root / "world_generation/data/production_catalog.json"
    mf_path = repo_root / "world_generation/tests/fixtures/city_playability_manifest.json"
    pc = json.loads(pc_path.read_text(encoding="utf-8"))
    mf = json.loads(mf_path.read_text(encoding="utf-8"))

    eras: list[str] = list(pc.get("eras") or [])
    technologies: dict[str, str] = dict(pc.get("technologies") or {})
    resources: dict[str, dict[str, Any]] = pc.get("resources") or {}
    recipes: list[dict[str, Any]] = pc.get("recipes") or []

    play_recipes = set(mf["domains"]["recipes"]["playable_ids"])
    play_resources = set(mf["domains"]["resources"]["playable_ids"])
    play_tokens = set(mf["domains"]["technology_tokens"]["playable_ids"])
    ref_tokens = set(mf["domains"]["technology_tokens"]["reference_only_ids"])

    era_rows: dict[str, dict[str, int]] = {
        era: {
            "recipes_total": 0,
            "recipes_playable": 0,
            "recipes_reference_only": 0,
            "resources_total": 0,
            "resources_playable": 0,
            "resources_reference_only": 0,
        }
        for era in eras
    }
    unmapped_era_recipes = 0
    unmapped_era_resources = 0

    token_usage: dict[str, Counter[str]] = defaultdict(Counter)

    for rec in recipes:
        if not isinstance(rec, dict):
            continue
        rid = str(rec.get("id", ""))
        era = str(rec.get("era", ""))
        is_play = rid in play_recipes
        if era in era_rows:
            era_rows[era]["recipes_total"] += 1
            era_rows[era]["recipes_playable" if is_play else "recipes_reference_only"] += 1
        else:
            unmapped_era_recipes += 1
        tok = rec.get("technology")
        if isinstance(tok, str) and tok:
            token_usage[tok]["recipes_total"] += 1
            token_usage[tok]["recipes_playable" if is_play else "recipes_reference_only"] += 1

    for res_id, res in resources.items():
        if not isinstance(res, dict):
            continue
        era = str(res.get("era", ""))
        is_play = res_id in play_resources
        if era in era_rows:
            era_rows[era]["resources_total"] += 1
            era_rows[era]["resources_playable" if is_play else "resources_reference_only"] += 1
        else:
            unmapped_era_resources += 1

    token_rows: list[dict[str, Any]] = []
    for tok_id in sorted(set(technologies.keys()) | play_tokens | ref_tokens):
        status = "playable" if tok_id in play_tokens else ("reference_only" if tok_id in ref_tokens else "unclassified")
        u = token_usage.get(tok_id, Counter())
        token_rows.append({
            "token_id": tok_id,
            "label": technologies.get(tok_id, tok_id),
            "status": status,
            "recipes_total": u.get("recipes_total", 0),
            "recipes_playable": u.get("recipes_playable", 0),
            "recipes_reference_only": u.get("recipes_reference_only", 0),
        })

    zero_playable_eras = [e for e in eras if era_rows[e]["recipes_playable"] == 0]
    ref_only_tokens = [t["token_id"] for t in token_rows if t["status"] == "reference_only"]

    return {
        "schema": 1,
        "task_id": "AG-A06",
        "scope": "read_only_era_technology_completeness",
        "production_catalog_sha256": sha256_file(pc_path),
        "playability_manifest_sha256": sha256_file(mf_path),
        "era_count": len(eras),
        "technology_token_count": len(token_rows),
        "playable_token_count": len(play_tokens),
        "reference_only_token_count": len(ref_only_tokens),
        "zero_playable_recipe_eras": zero_playable_eras,
        "reference_only_token_ids": ref_only_tokens,
        "unmapped_era_recipes": unmapped_era_recipes,
        "unmapped_era_resources": unmapped_era_resources,
        "by_era": era_rows,
        "by_token": token_rows,
    }


def render_markdown(rep: dict[str, Any]) -> str:
    lines = [
        "# AG-A06 — Era & Technology-Token Completeness Audit",
        "",
        f"- **production_catalog.json SHA-256:** `{rep['production_catalog_sha256']}`",
        f"- **city_playability_manifest.json SHA-256:** `{rep['playability_manifest_sha256']}`",
        f"- **Eras:** `{rep['era_count']}` · **Zero-playable-recipe eras:** `{rep['zero_playable_recipe_eras']}`",
        f"- **Technology tokens:** `{rep['technology_token_count']}` (`playable={rep['playable_token_count']}`, `reference_only={rep['reference_only_token_count']}`)",
        "",
        "## Coverage by Era",
        "",
        "| Era | Recipes Playable | Recipes Ref-Only | Recipes Total | Resources Playable | Resources Ref-Only | Resources Total |",
        "|---|---:|---:|---:|---:|---:|---:|",
    ]
    for era, d in rep["by_era"].items():
        lines.append(
            f"| `{era}` | {d['recipes_playable']} | {d['recipes_reference_only']} | {d['recipes_total']} | "
            f"{d['resources_playable']} | {d['resources_reference_only']} | {d['resources_total']} |"
        )
    lines.extend(["", "## Reference-Only Technology Tokens", ""])
    if rep["reference_only_token_ids"]:
        for t in rep["reference_only_token_ids"]:
            lines.append(f"- `{t}`")
    else:
        lines.append("- None")
    return "\n".join(lines) + "\n"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="AG-A06 era & technology-token completeness audit")
    parser.add_argument("--repo-root", type=Path, default=Path("."))
    parser.add_argument("--out-dir", type=Path, default=Path("antigravity/modules/AG-A06"))
    args = parser.parse_args(argv)

    repo_root = args.repo_root.resolve()
    out_dir = args.out_dir if args.out_dir.is_absolute() else (repo_root / args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    rep = build_report(repo_root)
    (out_dir / "era_completeness.json").write_text(
        json.dumps(rep, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    (out_dir / "era_completeness.md").write_text(render_markdown(rep), encoding="utf-8")
    print(
        f"AG-A06 eras={rep['era_count']} tokens={rep['playable_token_count']}/{rep['technology_token_count']} "
        f"zero_recipe_eras={len(rep['zero_playable_recipe_eras'])}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
