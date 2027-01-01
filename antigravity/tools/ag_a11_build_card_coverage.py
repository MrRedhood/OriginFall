#!/usr/bin/env python3
"""AG-A11: Build-card, category taxonomy & thumbnail coverage manifest.

Read-only reconciliation for all live playable construction plans from:
  - world_generation/tests/fixtures/city_playability_manifest.json
against:
  - world_generation/game/data/v1_build_card_index.json (compact V1 authored cards)
  - world_generation/game/ui/developer_card_*.webp (standalone exact dev cards)
  - world_generation/game/data/exterior_previews.json (category & gallery index)
  - world_generation/game/data/asset_profiles/*.json (concise profile cards)

Produces:
  - build_card_coverage.json (exact per-ID coverage + category tree + missing-card manifest)
  - build_card_coverage.md (compact human-readable report for Dot)

Zero edits to live UI, atlases, or registries.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
from collections import Counter, defaultdict
from pathlib import Path
from typing import Any

DEV_CARD_RE = re.compile(r"\Adeveloper_card_([A-Z]+-\d+)\.webp\Z")


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as fh:
        for chunk in iter(lambda: fh.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def load_profiles(profiles_dir: Path) -> dict[str, dict[str, Any]]:
    out: dict[str, dict[str, Any]] = {}
    if not profiles_dir.exists():
        return out
    for shard in sorted(profiles_dir.glob("*.json")):
        if shard.name in {"index.json", "search_index.json"}:
            continue
        data = json.loads(shard.read_text(encoding="utf-8"))
        for k, v in (data.get("records") or {}).items():
            if isinstance(v, dict):
                out[k] = v
    return out


def build_coverage_report(repo_root: Path) -> dict[str, Any]:
    mf_path = repo_root / "world_generation/tests/fixtures/city_playability_manifest.json"
    v1_cards_path = repo_root / "world_generation/game/data/v1_build_card_index.json"
    ext_prev_path = repo_root / "world_generation/game/data/exterior_previews.json"
    ui_dir = repo_root / "world_generation/game/ui"
    profiles_dir = repo_root / "world_generation/game/data/asset_profiles"

    mf = json.loads(mf_path.read_text(encoding="utf-8"))
    playable_ids: list[str] = sorted(mf["domains"]["buildings"]["playable_ids"])

    v1_doc = json.loads(v1_cards_path.read_text(encoding="utf-8")) if v1_cards_path.exists() else {}
    v1_cards: dict[str, Any] = v1_doc.get("cards") or {}

    dev_card_ids: dict[str, str] = {}
    if ui_dir.exists():
        for p in sorted(ui_dir.glob("developer_card_*.webp")):
            m = DEV_CARD_RE.match(p.name)
            if m:
                dev_card_ids[m.group(1)] = p.relative_to(repo_root).as_posix()

    ext_preview_map: dict[str, dict[str, str]] = {}
    if ext_prev_path.exists():
        for row in json.loads(ext_prev_path.read_text(encoding="utf-8")):
            if isinstance(row, list) and len(row) >= 4 and isinstance(row[0], str):
                ext_preview_map[row[0]] = {
                    "name": str(row[1]),
                    "category": str(row[2]) or "Uncategorized",
                    "era": str(row[3]),
                }

    profiles = load_profiles(profiles_dir)

    coverage_counts = Counter()
    category_counts: dict[str, Counter[str]] = defaultdict(Counter)
    missing_authored_ids: list[dict[str, str]] = []
    compact_cards: list[dict[str, Any]] = []

    for pid in playable_ids:
        ep = ext_preview_map.get(pid)
        prof = profiles.get(pid) or {}
        cat = (ep["category"] if ep else "") or str(prof.get("category", "Uncategorized"))
        name = (ep["name"] if ep else "") or str(prof.get("name", pid))
        era = (ep["era"] if ep else "") or str(prof.get("era", ""))
        desc_short = str(prof.get("description", ""))[:120].strip()

        if pid in v1_cards:
            card_status = "v1_atlas_card"
            card_kind = str(v1_cards[pid].get("kind", "authored_render"))
            card_ref = f"v1_build_card_index.json#page={v1_cards[pid].get('page')},cell={v1_cards[pid].get('cell')}"
        elif pid in dev_card_ids:
            card_status = "developer_exact_webp"
            card_kind = "developer_card"
            card_ref = dev_card_ids[pid]
        elif ep is not None:
            card_status = "exterior_preview_only"
            card_kind = "gallery_fallback"
            card_ref = "exterior_previews.json"
        else:
            card_status = "missing_card"
            card_kind = "none"
            card_ref = ""

        coverage_counts[card_status] += 1
        category_counts[cat][card_status] += 1

        if card_status in ("exterior_preview_only", "missing_card"):
            missing_authored_ids.append({
                "id": pid,
                "name": name,
                "category": cat,
                "era": era,
                "card_status": card_status,
                "prefix": pid.split("-", 1)[0],
            })

        compact_cards.append({
            "id": pid,
            "name": name,
            "category": cat,
            "era": era,
            "card_status": card_status,
            "card_kind": card_kind,
            "card_ref": card_ref,
            "summary": desc_short,
        })

    return {
        "schema": 1,
        "task_id": "AG-A11",
        "scope": "read_only_build_card_coverage_manifest",
        "source_manifest_sha256": sha256_file(mf_path),
        "v1_atlas_bytes": v1_doc.get("runtime_atlas_bytes"),
        "v1_card_count": len(v1_cards),
        "developer_exact_card_count": len(dev_card_ids),
        "playable_plan_count": len(playable_ids),
        "coverage_counts": dict(sorted(coverage_counts.items())),
        "category_tree": {
            cat: dict(sorted(cnts.items())) for cat, cnts in sorted(category_counts.items())
        },
        "missing_authored_card_count": len(missing_authored_ids),
        "missing_authored_cards": missing_authored_ids,
        "playable_cards": compact_cards,
    }


def render_markdown(rep: dict[str, Any]) -> str:
    cc = rep["coverage_counts"]
    lines = [
        "# AG-A11 — Build-Card, Category Taxonomy & Missing-Card Manifest",
        "",
        f"- **Source manifest SHA-256:** `{rep['source_manifest_sha256']}`",
        f"- **Live playable plans analyzed:** **`{rep['playable_plan_count']}`**",
        f"- **V1 atlas card index:** `{rep['v1_card_count']}` cards (`{rep['v1_atlas_bytes']:,}` bytes)" if rep.get("v1_atlas_bytes") else f"- **V1 atlas card index:** `{rep['v1_card_count']}` cards",
        f"- **Standalone `developer_card_*.webp`:** `{rep['developer_exact_card_count']}`",
        f"- **Coverage breakdown:** `{cc}`",
        f"- **Playable plans lacking dedicated authored/dev card:** **`{rep['missing_authored_card_count']}`**",
        "",
        "## Category Tree Coverage",
        "",
        "| Category | v1_atlas_card | developer_exact_webp | exterior_preview_only | missing_card | Total |",
        "|---|---:|---:|---:|---:|---:|",
    ]
    for cat, cnts in rep["category_tree"].items():
        v1c = cnts.get("v1_atlas_card", 0)
        dvc = cnts.get("developer_exact_webp", 0)
        epc = cnts.get("exterior_preview_only", 0)
        msc = cnts.get("missing_card", 0)
        lines.append(f"| `{cat}` | {v1c} | {dvc} | {epc} | {msc} | {v1c + dvc + epc + msc} |")

    only_missing = [m for m in rep["missing_authored_cards"] if m["card_status"] == "missing_card"]
    if only_missing:
        lines.extend(["", "## Completely Missing Cards (`missing_card`)", "", "| ID | Name | Category | Era |", "|---|---|---|---|"])
        for m in only_missing[:80]:
            lines.append(f"| `{m['id']}` | {m['name']} | `{m['category']}` | {m['era']} |")
    return "\n".join(lines) + "\n"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="AG-A11 build-card & category coverage manifest")
    parser.add_argument("--repo-root", type=Path, default=Path("."))
    parser.add_argument("--out-dir", type=Path, default=Path("antigravity/modules/AG-A11"))
    args = parser.parse_args(argv)

    repo_root = args.repo_root.resolve()
    out_dir = args.out_dir if args.out_dir.is_absolute() else (repo_root / args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    rep = build_coverage_report(repo_root)
    (out_dir / "build_card_coverage.json").write_text(
        json.dumps(rep, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    (out_dir / "build_card_coverage.md").write_text(render_markdown(rep), encoding="utf-8")

    cc = rep["coverage_counts"]
    print(
        f"AG-A11 playable={rep['playable_plan_count']} "
        f"v1_atlas={cc.get('v1_atlas_card', 0)} dev_webp={cc.get('developer_exact_webp', 0)} "
        f"ext_prev={cc.get('exterior_preview_only', 0)} missing={cc.get('missing_card', 0)}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
