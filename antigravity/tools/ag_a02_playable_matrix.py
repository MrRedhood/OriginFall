#!/usr/bin/env python3
"""AG-A02: Deterministic playable / reference-only matrix for OriginFall.

Read-only cross-reference of registered assets and static registrations with
the authoritative runtime playability ledger. The static witness evidence is
retained only as historical context, not an executable capability claim.

Does NOT modify any live registry, definition, recipe, or asset file.
"""

from __future__ import annotations

import argparse
import json
import sys
from collections import Counter, defaultdict
from pathlib import Path
from typing import Any

from ag_runtime_evidence import EvidenceError, RuntimeEvidence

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


def build_static_witness_matrix(repo_root: Path) -> dict[str, Any]:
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


def build_matrix(repo_root: Path, full_report: Path | None = None, *, require_full: bool = False) -> dict[str, Any]:
    """Reconcile, never promote assets from their static registration alone."""
    runtime = RuntimeEvidence(repo_root, full_report, require_full=require_full)
    report = build_static_witness_matrix(repo_root)
    old_counts = report["totals"].pop("by_classification")
    old_prefix = report.pop("by_prefix")
    report["scope"] = "current_runtime_classification_and_separate_historical_static_witness"
    report["schema"] = 2
    report["runtime_evidence"] = runtime.metadata
    report["runtime_domain_counts"] = runtime.ledger["counts"]
    report["runtime_gameplay_only_building_ids"] = runtime.gameplay_only_building_ids
    report["historical_static_material_notes"] = report.pop("material_blockers")
    report["historical_static_classification_counts"] = old_counts
    report["historical_static_by_prefix"] = old_prefix
    counts: Counter[str] = Counter()
    by_prefix: dict[str, Counter[str]] = defaultdict(Counter)
    for id, row in report["rows"].items():
        row["historical_static_classification"] = row.pop("classification")
        row["historical_material_note"] = row.pop("blocker")
        status = runtime.status("buildings", id)
        linked = {res: runtime.status("resources", res) for res in row["linked_resources"]}
        row["runtime_building_status"] = status
        row["linked_resource_runtime_statuses"] = linked
        if status != "not_in_runtime_domain":
            classification = "runtime_building_" + status
            detail = runtime.row("buildings", id)
            if detail is not None:
                row["runtime_building_evidence"] = detail
        elif linked:
            # Runtime resource playability does not prove this visual has an
            # active scene, production binding, or independently playable role.
            classification = "linked_stock_resource_playable" if "playable" in linked.values() else "linked_stock_reference_or_unclassified"
        elif row["living_witnesses"]:
            classification = "living_registration_only"
        else:
            classification = "asset_not_classified_by_runtime_ledger"
        row["classification"] = classification
        counts[classification] += 1
        by_prefix[row["prefix"]][classification] += 1
    report["totals"]["by_classification"] = dict(sorted(counts.items()))
    report["by_prefix"] = {p: dict(sorted(c.items())) for p, c in sorted(by_prefix.items())}
    report["runtime_material_summary"] = runtime.material_summary()
    report["historical_target_reconciliation"] = {
        id: {
            "former_static_material_note": resource,
            "current_runtime_status": runtime.status("buildings", id),
            "current_resource_status": runtime.status("resources", resource),
            "current_material_provenance": runtime.resource_provenance(resource),
            "current_building_evidence": runtime.row("buildings", id),
        }
        for id, resource in sorted(KNOWN_MATERIAL_BLOCKERS.items())
    }
    return report


def render_markdown(report: dict[str, Any]) -> str:
    t = report["totals"]
    evidence = report["runtime_evidence"]
    lines = [
        "# AG-A02 — Runtime-reconciled asset matrix",
        "",
        f"- **Registered visual identities:** {t['asset_identities']}",
        f"- **Runtime ledger SHA-256:** `{evidence['ledger_sha256']}`",
        f"- **Evidence level:** `{evidence['verification']}`",
        f"- **Runtime input fingerprint:** `{evidence['runtime_source_fingerprint']['sha256']}` ({evidence['runtime_source_fingerprint']['file_count']} files)",
        "- The runtime ledger is conditional owner-backed capability, not a guarantee of stock availability, research eligibility or actual deployment. A full-report digest match verifies the evidence bytes; only a fresh Godot compiler invocation proves the current source reproduces them.",
        "- The separate historical AG-A02 outputs and static registration counts are preserved. A registered workstation or exterior definition is not evidence of a playable building or recipe.",
        "",
        "## Current runtime domain counts (authoritative compact ledger)",
        "",
        "| Domain | Playable | Reference-only |",
        "|---|---:|---:|",
    ]
    for domain, counts in report["runtime_domain_counts"].items():
        lines.append(f"| {domain} | {counts['playable']} | {counts['reference_only']} |")
    lines.extend(["", f"Gameplay-only building IDs absent from the visual register: `{', '.join(report['runtime_gameplay_only_building_ids'])}`. Do not compare the full building-domain count directly to the visual register.", "", "## Visual identity classification", "", "| Classification | Count |", "|---|---:|"])
    for name, count in t["by_classification"].items():
        lines.append(f"| `{name}` | {count} |")
    lines.extend(["", "`linked_stock_resource_playable` means at least one linked stock ID is runtime-playable, not that the visual itself has an implemented gameplay role. `living_registration_only` is static registry evidence, not a runtime population or mesh certification.", "", "## Former five material targets", "", "| Plan | Former static concern | Current runtime status | Current material provenance |", "|---|---|---|---|"])
    for id, row in report["historical_target_reconciliation"].items():
        lines.append(f"| `{id}` | `{row['former_static_material_note']}` | {row['current_runtime_status']} | {row['current_material_provenance']} |")
    material = report["runtime_material_summary"]
    if material is None:
        lines.extend(["", "**Material availability remains unverified here.** Supply an exact matching full runtime report to distinguish unwitnessed source chains, finite imports and commissioning; no static producer list can establish those facts."])
    else:
        lines.extend(["", "## Full-report source evidence", "", f"- Playable construction-stage gaps: {material['construction_stage_missing_plan_counts']['playable']}", f"- Reference-only construction-stage gaps: {material['construction_stage_missing_plan_counts']['reference_only']}", f"- Playable resources lacking abstract source-chain witness: {len(material['playable_resources_without_abstract_source_chain'])}", f"- Playable recipes lacking abstract input-chain witness: {len(material['playable_recipes_without_abstract_input_chain'])}", "- Finite import quantities and commissioning demands are not domestic supply or recurring stock. See AG-A05 for exact per-material evidence."])
    lines.extend(["", "## Historical static classification (not current runtime truth)", "", "| Original static label | Count |", "|---|---:|"])
    for name, count in report["historical_static_classification_counts"].items():
        lines.append(f"| `{name}` | {count} |")
    return "\n".join(lines) + "\n"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="AG-A02 runtime-reconciled asset matrix")
    parser.add_argument("--repo-root", type=Path, default=Path("."))
    parser.add_argument("--out-dir", type=Path, default=Path("antigravity/audits/AG-A02"))
    parser.add_argument("--full-report", type=Path, help="Exact fresh Godot compiler full report")
    parser.add_argument("--require-full-report", action="store_true")
    parser.add_argument("--check-output", action="store_true", help="Check generated reconciled outputs without rewriting them")
    args = parser.parse_args(argv)
    repo_root = args.repo_root.resolve()
    out_dir = args.out_dir if args.out_dir.is_absolute() else (repo_root / args.out_dir)
    try:
        report = build_matrix(repo_root, args.full_report, require_full=args.require_full_report)
        outputs = {"runtime_reconciled_matrix.json": json.dumps(report, indent=2, ensure_ascii=False, sort_keys=True) + "\n", "runtime_reconciled_summary.md": render_markdown(report)}
        if args.check_output:
            for name, text in outputs.items():
                if (out_dir / name).read_text(encoding="utf-8") != text:
                    raise EvidenceError(f"Stale reconciled output: {name}")
        else:
            out_dir.mkdir(parents=True, exist_ok=True)
            for name, text in outputs.items():
                (out_dir / name).write_text(text, encoding="utf-8")
    except (EvidenceError, OSError) as exc:
        print(f"AG-A02 evidence error: {exc}", file=sys.stderr)
        return 2
    t = report["runtime_domain_counts"]["buildings"]
    print(f"AG-A02 assets={report['totals']['asset_identities']} playable_buildings={t['playable']} reference_buildings={t['reference_only']} evidence={report['runtime_evidence']['verification']}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
