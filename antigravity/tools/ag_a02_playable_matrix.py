#!/usr/bin/env python3
"""AG-A02: Deterministic playable / reference-only matrix for OriginFall.

Read-only cross-reference of all 4,275 registered asset identities and all
production_catalog.json resources, recipes, workstations, and technologies
against actual data-owner witness files.

Does NOT modify any live registry, definition, recipe, or asset file.
"""

from __future__ import annotations

import argparse
import json
import sys
from collections import Counter, defaultdict
from pathlib import Path
from typing import Any

KNOWN_MATERIAL_BLOCKERS: dict[str, str] = {
    "LGT-000011": "cast_bronze",
    "LGT-000019": "cast_bronze",
    "LGT-000022": "cast_bronze",
    "BLD-000928": "aluminum_ingot",
    "BLD-000929": "aluminum_ingot",
}

CONSTRUCTION_WITNESS_FILES: tuple[str, ...] = (
    "world_generation/game/data/building_definitions.json",
    "world_generation/game/data/civic_buildings.json",
    "world_generation/game/data/city_housing_expansion.json",
    "world_generation/game/data/city_masonry_workshops.json",
    "world_generation/game/data/city_material_stockpiles.json",
    "world_generation/game/data/city_outdoor_lighting.json",
    "world_generation/game/data/city_portable_shelters.json",
    "world_generation/game/data/city_recipe_variants.json",
    "world_generation/game/data/city_specialized_storage.json",
    "world_generation/game/data/city_surface_worksites.json",
    "world_generation/game/data/early_workplaces.json",
    "world_generation/game/data/river_workplace.json",
)


def _extract_ids(obj: Any) -> set[str]:
    ids: set[str] = set()
    if isinstance(obj, list):
        for item in obj:
            if isinstance(item, dict):
                for key in ("id", "building_id", "asset_id", "plan_id", "species_id", "variant_id", "archetype_id"):
                    val = item.get(key)
                    if isinstance(val, str) and val:
                        ids.add(val)
                        break
    elif isinstance(obj, dict):
        for key, val in obj.items():
            if isinstance(key, str) and "-" in key:
                ids.add(key)
            elif isinstance(val, dict):
                for ik in ("id", "building_id", "asset_id"):
                    iv = val.get(ik)
                    if isinstance(iv, str) and iv:
                        ids.add(iv)
                        break
    return ids


def _load_json(path: Path) -> Any:
    return json.loads(path.read_text(encoding="utf-8"))


def build_matrix(repo_root: Path) -> dict[str, Any]:
    data_dir = repo_root / "world_generation" / "game" / "data"
    wd_data = repo_root / "world_generation" / "data"

    conn = _load_json(data_dir / "asset_connections.json")
    conn_rows: dict[str, Any] = conn.get("rows") or {}

    pc = _load_json(wd_data / "production_catalog.json")
    resources: dict[str, Any] = pc.get("resources") or {}
    recipes: list[dict[str, Any]] = pc.get("recipes") or []
    workstations: dict[str, Any] = pc.get("workstations") or {}
    technologies: dict[str, Any] = pc.get("technologies") or {}

    dep_path = wd_data / "production_dependency_report.json"
    dep_report = _load_json(dep_path) if dep_path.exists() else {}

    # Collect construction witness mapping: asset_id -> list of relative witness files
    witnesses: dict[str, list[str]] = defaultdict(list)
    witness_file_counts: dict[str, int] = {}

    for rel in CONSTRUCTION_WITNESS_FILES:
        full = repo_root / rel
        if not full.exists():
            continue
        doc = _load_json(full)
        recs = doc.get("records") if isinstance(doc, dict) else doc
        found = _extract_ids(recs)
        witness_file_counts[Path(rel).name] = len(found)
        for aid in sorted(found):
            witnesses[aid].append(rel)

    for ws_id in sorted(workstations.keys()):
        witnesses[ws_id].append("world_generation/data/production_catalog.json#workstations")

    # Living/ecology witnesses
    living_witnesses: dict[str, list[str]] = defaultdict(list)
    for rel, key in (
        ("world_generation/game/data/animal_species.json", "records"),
        ("world_generation/game/data/juvenile_model_bindings.json", "variants"),
        ("world_generation/game/data/citizen_visual_registry.json", "archetypes"),
        ("world_generation/game/data/citizen_visual_registry_v1.json", "archetypes"),
    ):
        full = repo_root / rel
        if not full.exists():
            continue
        doc = _load_json(full)
        found = _extract_ids(doc.get(key) if isinstance(doc, dict) else doc)
        for aid in sorted(found):
            living_witnesses[aid].append(rel)

    pep_path = wd_data / "plant_ecology_profiles.json"
    if pep_path.exists():
        pep = _load_json(pep_path)
        for aid in sorted(_extract_ids(pep)):
            living_witnesses[aid].append("world_generation/data/plant_ecology_profiles.json")

    # Recipe producer/consumer map
    produced_by: dict[str, list[str]] = defaultdict(list)
    consumed_by: dict[str, list[str]] = defaultdict(list)
    recipe_status_counts: Counter[str] = Counter()

    for rec in recipes:
        if not isinstance(rec, dict):
            continue
        rid = str(rec.get("id", ""))
        ws = rec.get("workstation")
        for out_res in (rec.get("outputs") or {}):
            produced_by[out_res].append(rid)
        for in_res in (rec.get("inputs") or {}):
            consumed_by[in_res].append(rid)
        if ws and ws in workstations:
            recipe_status_counts["registered_workstation"] += 1
        else:
            recipe_status_counts["missing_workstation"] += 1

    # Classify every registered asset identity
    matrix_rows: dict[str, dict[str, Any]] = {}
    class_counts: Counter[str] = Counter()
    prefix_class_counts: dict[str, Counter[str]] = defaultdict(Counter)

    for aid in sorted(conn_rows.keys()):
        row = conn_rows[aid]
        linked_resources = row[0] if isinstance(row, list) and len(row) >= 1 and isinstance(row[0], list) else []
        conn_type = row[1] if isinstance(row, list) and len(row) >= 2 else -1
        prefix = aid.split("-", 1)[0]

        cw = witnesses.get(aid, [])
        lw = living_witnesses.get(aid, [])
        has_produced_res = any(bool(produced_by.get(r)) for r in linked_resources)
        blocker = KNOWN_MATERIAL_BLOCKERS.get(aid)

        if blocker:
            classification = "material_blocked"
        elif cw:
            classification = "executable_witnessed"
        elif lw:
            classification = "living_ecology"
        elif linked_resources and has_produced_res:
            classification = "stock_with_recipe"
        elif linked_resources:
            classification = "stock_external_or_reference"
        else:
            classification = "visual_only_reference"

        class_counts[classification] += 1
        prefix_class_counts[prefix][classification] += 1

        matrix_rows[aid] = {
            "prefix": prefix,
            "classification": classification,
            "conn_type": conn_type,
            "blocker": blocker,
            "linked_resources": linked_resources,
            "construction_witnesses": cw,
            "living_witnesses": lw,
        }

    # Resource summary
    res_class_counts: Counter[str] = Counter()
    for rid in resources:
        p = len(produced_by.get(rid, []))
        c = len(consumed_by.get(rid, []))
        if p > 0:
            res_class_counts["produced_by_recipe"] += 1
        elif c > 0:
            res_class_counts["external_input_only"] += 1
        else:
            res_class_counts["reference_only"] += 1

    return {
        "schema": 1,
        "task_id": "AG-A02",
        "scope": "read_only_owner_witness_matrix",
        "totals": {
            "asset_identities": len(matrix_rows),
            "by_classification": dict(sorted(class_counts.items())),
            "workstations": len(workstations),
            "technologies": len(technologies),
            "recipes": len(recipes),
            "recipes_by_workstation_status": dict(sorted(recipe_status_counts.items())),
            "resources": len(resources),
            "resources_by_recipe_status": dict(sorted(res_class_counts.items())),
            "dependency_report_cycles": dep_report.get("cycles"),
            "dependency_report_uncovered_resources": dep_report.get("uncovered_resource_count"),
        },
        "construction_witness_file_counts": witness_file_counts,
        "by_prefix": {p: dict(sorted(c.items())) for p, c in sorted(prefix_class_counts.items())},
        "material_blockers": dict(sorted(KNOWN_MATERIAL_BLOCKERS.items())),
        "rows": matrix_rows,
    }


def render_markdown(report: dict[str, Any]) -> str:
    t = report["totals"]
    lines = [
        "# AG-A02 — Playable / Reference-Only Matrix",
        "",
        f"- **Registered asset identities:** `{t['asset_identities']}`",
        f"- **Workstations (`production_catalog.json`):** `{t['workstations']}`",
        f"- **Technologies (`production_catalog.json`):** `{t['technologies']}`",
        f"- **Recipes:** `{t['recipes']}` (`{t['recipes_by_workstation_status']}`)",
        f"- **Resources:** `{t['resources']}` (`{t['resources_by_recipe_status']}`)",
        f"- **Dependency cycles:** `{t['dependency_report_cycles']}` · **Uncovered resources:** `{t['dependency_report_uncovered_resources']}`",
        "",
        "> **Note:** `executable_witnessed` here reflects strict static data-owner witness files (construction definitions, expansions, workplaces, workstations). Runtime playability checks (such as Dot's `CITY_PLAYABILITY_QA`: 852 playable / 1,512 reference-only construction plans) also evaluate dynamic research/material chains.",
        "",
        "## Asset Identities by Classification",
        "",
        "| Classification | Count |",
        "|---|---:|",
    ]
    for cls, cnt in t["by_classification"].items():
        lines.append(f"| `{cls}` | {cnt} |")

    lines.extend([
        "",
        "## Construction Witness Files",
        "",
        "| Witness File | Extracted IDs |",
        "|---|---:|",
    ])
    for fname, cnt in sorted(report["construction_witness_file_counts"].items()):
        lines.append(f"| `{fname}` | {cnt} |")

    lines.extend([
        "",
        "## Classification Breakdown by ID Prefix",
        "",
        "| Prefix | executable_witnessed | material_blocked | living_ecology | stock_with_recipe | stock_external_or_reference | visual_only_reference |",
        "|---|---:|---:|---:|---:|---:|---:|",
    ])
    for prefix, counts in report["by_prefix"].items():
        lines.append(
            f"| `{prefix}` | {counts.get('executable_witnessed', 0)} | "
            f"{counts.get('material_blocked', 0)} | {counts.get('living_ecology', 0)} | "
            f"{counts.get('stock_with_recipe', 0)} | {counts.get('stock_external_or_reference', 0)} | "
            f"{counts.get('visual_only_reference', 0)} |"
        )

    lines.extend([
        "",
        "## Known Material-Blocked Plans",
        "",
        "| Plan ID | Blocker |",
        "|---|---|",
    ])
    for pid, blocker in report["material_blockers"].items():
        lines.append(f"| `{pid}` | `{blocker}` |")

    return "\n".join(lines) + "\n"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="AG-A02 playable/reference-only matrix")
    parser.add_argument("--repo-root", type=Path, default=Path("."))
    parser.add_argument("--out-dir", type=Path, default=Path("antigravity/audits/AG-A02"))
    args = parser.parse_args(argv)

    repo_root = args.repo_root.resolve()
    out_dir = args.out_dir if args.out_dir.is_absolute() else (repo_root / args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    report = build_matrix(repo_root)
    (out_dir / "playable_matrix.json").write_text(
        json.dumps(report, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    (out_dir / "playable_matrix_summary.md").write_text(render_markdown(report), encoding="utf-8")

    t = report["totals"]
    print(
        f"AG-A02 assets={t['asset_identities']} "
        f"exec={t['by_classification'].get('executable_witnessed', 0)} "
        f"blocked={t['by_classification'].get('material_blocked', 0)} "
        f"living={t['by_classification'].get('living_ecology', 0)} "
        f"stock_recipe={t['by_classification'].get('stock_with_recipe', 0)} "
        f"stock_ref={t['by_classification'].get('stock_external_or_reference', 0)} "
        f"visual_ref={t['by_classification'].get('visual_only_reference', 0)}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
