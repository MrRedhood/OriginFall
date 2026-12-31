#!/usr/bin/env python3
"""AG-A05: Runtime-reconciled material & asset evidence for five historical targets.

Read-only audit covering:
- cast_bronze blockers: LGT-000011, LGT-000019, LGT-000022
- aluminum_ingot blockers: BLD-000928, BLD-000929

Cross-references:
- world_generation/data/production_catalog.json (resources, recipes, workstations)
- world_generation/game/data/asset_profiles/*.json (verified visual profiles)
- assets/manifests/refined_metal_material_visual_resolver.json (visual resolver mappings)
- world_generation/game/data/city_outdoor_lighting.json (LGT construction/material metadata if present)
- world_generation/game/data/building_definitions.json (BLD construction/material metadata if present)

Does NOT modify any live catalog, recipe, save, or asset file.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import sys
from pathlib import Path, PurePosixPath
from typing import Any

from ag_runtime_evidence import EvidenceError, RuntimeEvidence

TARGET_PLAN_IDS = ("LGT-000011", "LGT-000019", "LGT-000022", "BLD-000928", "BLD-000929")

BRONZE_CHAIN_ASSETS = (
    "PRS-000139", "PRS-000140", "PRS-000143", "PRS-000182",
    "BLD-000182", "BLD-000183",
    "BLD-000201", "BLD-000202", "BLD-000203",
    "BLD-000211", "BLD-000212", "BLD-000213",
    "BLD-000221", "BLD-000222", "BLD-000223",
    "BLD-000231", "BLD-000232", "BLD-000233",
)

ALUMINUM_CHAIN_ASSETS = (
    "PRS-000070", "PRS-000152",
    "BLD-000210", "BLD-000220", "BLD-000230",
    "BLD-000240", "BLD-000250", "BLD-005616",
)

TARGET_RESOURCES = (
    "cast_bronze", "bronze_ingot", "copper_ingot", "refined_copper",
    "native_copper", "malachite", "malachite_ore", "malachite_concentrate",
    "tin_ingot", "cassiterite", "cassiterite_ore", "cassiterite_concentrate",
    "cassiterite_placer_concentrate",
    "aluminum_ingot", "bauxite", "space_grade_aluminum_panel",
)


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as fh:
        for chunk in iter(lambda: fh.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def load_all_profiles(profiles_dir: Path) -> dict[str, dict[str, Any]]:
    out: dict[str, dict[str, Any]] = {}
    if not profiles_dir.exists():
        return out
    for shard in sorted(profiles_dir.glob("*.json")):
        if shard.name in {"index.json", "search_index.json"}:
            continue
        data = json.loads(shard.read_text(encoding="utf-8"))
        records = data.get("records")
        if isinstance(records, dict):
            for k, v in records.items():
                if isinstance(v, dict):
                    rec = dict(v)
                    rec["_shard"] = shard.name
                    out[k] = rec
    return out


def extract_visual_file_evidence(repo_root: Path, profile: dict[str, Any]) -> dict[str, Any]:
    path_keys = ("verified_visual_path", "profile_visual_manifest", "source")
    files: list[dict[str, Any]] = []
    seen: set[str] = set()
    for key in path_keys:
        val = profile.get(key)
        if not isinstance(val, str):
            continue
        clean = val.split("#", 1)[0].strip()
        if not clean or clean in seen or ".." in PurePosixPath(clean).parts or not clean.startswith(("assets/", "docs/", "world_generation/")):
            continue
        seen.add(clean)
        full = repo_root / clean
        if full.exists() and full.is_file():
            files.append({
                "field": key,
                "path": clean,
                "exists": True,
                "bytes": full.stat().st_size,
                "sha256": sha256_file(full),
            })
        else:
            files.append({
                "field": key,
                "path": clean,
                "exists": False,
            })
    return {
        "name": profile.get("name"),
        "category": profile.get("category"),
        "shard": profile.get("_shard"),
        "era": profile.get("era"),
        "status": profile.get("status"),
        "files": files,
    }


def analyze_static_material_evidence(repo_root: Path) -> dict[str, Any]:
    pc_path = repo_root / "world_generation" / "data" / "production_catalog.json"
    profiles_dir = repo_root / "world_generation" / "game" / "data" / "asset_profiles"
    resolver_path = repo_root / "assets" / "manifests" / "refined_metal_material_visual_resolver.json"

    pc = json.loads(pc_path.read_text(encoding="utf-8"))
    profiles = load_all_profiles(profiles_dir)
    resolver = json.loads(resolver_path.read_text(encoding="utf-8")) if resolver_path.exists() else {}

    resources = pc.get("resources") or {}
    recipes = pc.get("recipes") or []
    workstations = pc.get("workstations") or {}

    producers: dict[str, list[dict[str, Any]]] = {r: [] for r in TARGET_RESOURCES}
    consumers: dict[str, list[dict[str, Any]]] = {r: [] for r in TARGET_RESOURCES}

    for rec in recipes:
        if not isinstance(rec, dict):
            continue
        inputs = rec.get("inputs") or {}
        outputs = rec.get("outputs") or {}
        summary = {
            "id": rec.get("id"),
            "workstation": rec.get("workstation"),
            "era": rec.get("era"),
            "technology": rec.get("tech", rec.get("technology")),
            "inputs": inputs,
            "outputs": outputs,
        }
        for res_id in TARGET_RESOURCES:
            if res_id in outputs:
                producers[res_id].append(summary)
            if res_id in inputs:
                consumers[res_id].append(summary)

    resource_audit: dict[str, Any] = {}
    for res_id in TARGET_RESOURCES:
        meta = resources.get(res_id)
        resource_audit[res_id] = {
            "present_in_catalog": meta is not None,
            "era": meta.get("era") if isinstance(meta, dict) else None,
            "category": meta.get("category") if isinstance(meta, dict) else None,
            "source_text": meta.get("source") if isinstance(meta, dict) else None,
            "producer_recipes": producers[res_id],
            "consumer_recipes": consumers[res_id],
        }

    # Resolver mappings for target metal resources
    resolver_mappings = resolver.get("resource_mappings") or {}
    target_resolver: dict[str, Any] = {}
    for k in ("cast_bronze", "bronze_ingot", "copper_ingot", "refined_copper", "tin_ingot", "aluminum_ingot"):
        if k in resolver_mappings:
            target_resolver[k] = resolver_mappings[k]

    target_plans: dict[str, Any] = {}
    missing_profiles: list[str] = []
    for pid in TARGET_PLAN_IDS:
        prof = profiles.get(pid)
        if prof is None:
            missing_profiles.append(pid)
            target_plans[pid] = {"found": False}
        else:
            ev = extract_visual_file_evidence(repo_root, prof)
            ev["found"] = True
            ev["expected_blocker"] = (
                "cast_bronze" if pid.startswith("LGT-") else "aluminum_ingot"
            )
            target_plans[pid] = ev

    def collect_chain(asset_ids: tuple[str, ...]) -> dict[str, Any]:
        out: dict[str, Any] = {}
        for aid in asset_ids:
            prof = profiles.get(aid)
            if prof is None:
                out[aid] = {"found": False}
            else:
                ev = extract_visual_file_evidence(repo_root, prof)
                ev["found"] = True
                ev["registered_workstation"] = aid in workstations
                out[aid] = ev
        return out

    # Explicit gap classification
    gaps = [
        {
            "material": "cast_bronze",
            "blocked_plans": ["LGT-000011", "LGT-000019", "LGT-000022"],
            "existing_downstream_recipes": ["copper_ingot", "bronze_stock", "cast_bronze_stock"],
            "missing_upstream_recipes_for": ["refined_copper", "tin_ingot"],
            "missing_raw_sources": [
                "finite copper ore extraction (native_copper / malachite / malachite_ore)",
                "finite tin ore extraction (cassiterite / cassiterite_ore / cassiterite_placer_concentrate)",
            ],
            "existing_workstations_in_catalog": ["BLD-000221", "BLD-000223"],
            "owner_for_closure": "Dot (live production catalog & geology)",
        },
        {
            "material": "aluminum_ingot",
            "blocked_plans": ["BLD-000928", "BLD-000929"],
            "existing_downstream_recipes": [],
            "missing_upstream_recipes_for": ["aluminum_ingot"],
            "missing_raw_sources": [
                "finite bauxite extraction (bauxite / PRS-000070)",
                "industrial alumina refining + electrolytic smelting route (requires power gating coordinated with Astra)",
            ],
            "existing_workstations_in_catalog": [],
            "owner_for_closure": "Dot (live production catalog) + Astra (powered industrial dispatch)",
        },
    ]

    return {
        "schema": 1,
        "task_id": "AG-A05",
        "scope": "read_only_handoff_evidence",
        "production_catalog_sha256": sha256_file(pc_path),
        "resolver_sha256": sha256_file(resolver_path) if resolver_path.exists() else None,
        "missing_target_profiles": missing_profiles,
        "target_plans": target_plans,
        "resource_audit": resource_audit,
        "resolver_mappings": target_resolver,
        "bronze_chain_assets": collect_chain(BRONZE_CHAIN_ASSETS),
        "aluminum_chain_assets": collect_chain(ALUMINUM_CHAIN_ASSETS),
        "gaps": gaps,
    }


def analyze_material_closure(repo_root: Path, full_report: Path | None = None, *, require_full: bool = False) -> dict[str, Any]:
    runtime = RuntimeEvidence(repo_root, full_report, require_full=require_full)
    report = analyze_static_material_evidence(repo_root)
    report["schema"] = 2
    report["scope"] = "runtime_reconciled_material_provenance_and_separate_historical_static_evidence"
    report["runtime_evidence"] = runtime.metadata
    report["runtime_domain_counts"] = runtime.ledger["counts"]
    report["file_evidence_scope"] = "Presence and hash in the local checkout only; absence in a sparse checkout does not prove a missing Git source."
    report["historical_static_hypotheses"] = report.pop("gaps")
    for id, plan in report["target_plans"].items():
        material = "cast_bronze" if id.startswith("LGT-") else "aluminum_ingot"
        plan.pop("expected_blocker", None)
        plan["historical_material_concern"] = material
        plan["runtime_status"] = runtime.status("buildings", id)
        plan["runtime_evidence"] = runtime.row("buildings", id)
        plan["material_provenance"] = runtime.resource_provenance(material)
    for id, res in report["resource_audit"].items():
        res["runtime_status"] = runtime.status("resources", id)
        res["runtime_evidence"] = runtime.row("resources", id)
        res["runtime_provenance"] = runtime.resource_provenance(id)
        for recipe in res["producer_recipes"] + res["consumer_recipes"]:
            recipe["runtime_status"] = runtime.status("recipes", recipe["id"])
            recipe["runtime_evidence"] = runtime.row("recipes", recipe["id"])
    report["runtime_material_summary"] = runtime.material_summary()
    report["current_target_materials"] = {}
    for material in ("cast_bronze", "aluminum_ingot"):
        plans = [id for id, plan in report["target_plans"].items() if plan["historical_material_concern"] == material]
        report["current_target_materials"][material] = {
            "plan_ids": plans,
            "playable_plan_ids": [id for id in plans if runtime.status("buildings", id) == "playable"],
            "reference_plan_ids": [id for id in plans if runtime.status("buildings", id) == "reference_only"],
            "runtime_resource_status": runtime.status("resources", material),
            "runtime_resource_provenance": runtime.resource_provenance(material),
            "runtime_resource_evidence": runtime.row("resources", material),
            "plans_with_unwitnessed_stage_material": None if runtime.full is None or any(runtime.row("buildings", id) is None for id in plans) else [id for id in plans if material in (runtime.row("buildings", id) or {}).get("unwitnessed_material_routes", [])],
        }
    return report


def render_markdown(report: dict[str, Any]) -> str:
    evidence = report["runtime_evidence"]
    lines = [
        "# AG-A05 — Runtime-reconciled material provenance",
        "",
        f"- **Runtime ledger SHA-256:** `{evidence['ledger_sha256']}`",
        f"- **Expected full report SHA-256:** `{evidence['expected_full_report_sha256']}`",
        f"- **Evidence level:** `{evidence['verification']}`",
        f"- **production_catalog.json SHA-256:** `{report['production_catalog_sha256']}`",
        f"- **Visual resolver SHA-256:** `{report['resolver_sha256']}`",
        "- Runtime capabilities, construction-stage material reachability, finite external stock and commissioning are distinct evidence. No import is described as domestic sourcing or replenishing stock.",
        "- The original static AG-A05 outputs remain historical evidence. Their five-plan blocker hypothesis is not today's runtime classification.",
        "- Local visual file presence is scoped to the available checkout, not a proof of absence from Git.",
        "",
        "## Historical five plans, reconciled against the runtime ledger",
        "",
        "| Plan | Former material concern | Current classification | Construction-stage bill from finite import | Unwitnessed construction-stage materials |",
        "|---|---|---|---|---|",
    ]
    for id, plan in sorted(report["target_plans"].items()):
        b = plan["runtime_evidence"]
        bill = json.dumps(b.get("finite_external_material_requirements", {}), sort_keys=True) if b is not None else "unverified"
        missing = (", ".join(b.get("unwitnessed_material_routes", [])) or "none") if b is not None and b.get("definition") else "not a construction definition" if b is not None else "unverified"
        lines.append(f"| `{id}` | `{plan['historical_material_concern']}` | {plan['runtime_status']} | {bill} | {missing} |")
    material = report["runtime_material_summary"]
    if material is None:
        lines.extend(["", "**Exact source and quantity evidence unavailable.** The checked-in compact ledger classifies the plans but does not contain individual material receipts, source routes or commissioning demand. Generate the matching full Godot report before making material-closure or domestic-source claims."])
    else:
        lines.extend(["", "## Finite imported stock: stages and commissioning separately", "", "Each demand assumes one copy of every relevant current playable plan, not simultaneous affordability or an unlimited building allowance. Multiple listed trade endpoints share a finite offer; they are not independent stocks. The residual is initial allotment minus this abstract one-each demand, not a current player balance.", "", "| Material | Initial finite offer | Stage total | Commissioning total | Single-offer residual | Runtime producer bindings |", "|---|---:|---:|---:|---:|---|"])
        for id, row in sorted(material["finite_external_requirements"].items()):
            offers = ", ".join(str(o["finite_initial_units"]) for o in row["offers"])
            residual = row["single_offer_remaining_after_one_each"]
            producers = ", ".join(row["runtime_producers"]) or "none"
            lines.append(f"| `{id}` | {offers} | {row['stage_total_one_each']} | {row['commissioning_total_one_each']} | {residual if residual is not None else 'unknown'} | {producers} |")
        lines.extend(["", "### Exact import research and era gates", ""])
        for id, row in sorted(material["finite_external_requirements"].items()):
            for offer in row["offers"]:
                extra = f" + `{offer['additional_research_id']}`" if offer.get("additional_research_id") else ""
                lines.append(f"- `{id}`: {offer['finite_initial_units']} units; {offer['era']}; `{offer['research_id']}`{extra}; eligible endpoints `{', '.join(offer['building_ids'])}`.")
        lines.extend(["", "### Conditional commissioning (not construction-stage costs)", ""])
        for id, row in sorted(material["finite_external_requirements"].items()):
            for plan, units in sorted(row["commissioning_requirements_by_playable_plan"].items()):
                caveat = material["commissioning_caveats"].get(plan, "") if id == "insulated_cable" else ""
                lines.append(f"- `{plan}`: {units} `{id}`. {caveat}".rstrip())
        lines.extend(["", "## Remaining actual route gaps", "", f"- Playable plans with an unwitnessed construction-stage material: **{material['construction_stage_missing_plan_counts']['playable']}**.", f"- Reference-only plans with an unwitnessed construction-stage material: **{material['construction_stage_missing_plan_counts']['reference_only']}** (not operational blockers for playable plans).", f"- Playable resource IDs without abstract source-chain witness: **{len(material['playable_resources_without_abstract_source_chain'])}**.", f"- Playable recipe IDs without abstract input-chain witness: **{len(material['playable_recipes_without_abstract_input_chain'])}**.", "- An abstract witness is not a quantity, site, research, replenishment, or domestic end-to-end availability guarantee."])
        for plan, missing in sorted(material["construction_stage_missing_routes_by_status"]["reference_only"].items()):
            lines.append(f"  - `{plan}` — {', '.join(missing)}")
    lines.extend(["", "## Exact targeted upstream evidence", "", "| Resource | Current runtime status | Provenance (not static recipe count) | Executable producers |", "|---|---|---|---|"])
    for id, row in report["resource_audit"].items():
        detail = row["runtime_evidence"]
        producers = ", ".join(detail["producers"]) or "none" if detail is not None else "unverified"
        lines.append(f"| `{id}` | {row['runtime_status']} | {row['runtime_provenance']} | {producers} |")
    lines.extend(["", "The machine-readable report retains the original static recipe consumers/producers and visual-file evidence; each recipe now carries its actual runtime status. No new smelting, mining, generation, research capacity, or infinite supply is asserted by the audit."])
    return "\n".join(lines) + "\n"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="AG-A05 runtime-reconciled material evidence")
    parser.add_argument("--repo-root", type=Path, default=Path("."))
    parser.add_argument("--out-dir", type=Path, default=Path("antigravity/audits/AG-A05"))
    parser.add_argument("--full-report", type=Path, help="Exact fresh Godot compiler full report")
    parser.add_argument("--require-full-report", action="store_true")
    parser.add_argument("--check-output", action="store_true", help="Check generated reconciled outputs without rewriting them")
    args = parser.parse_args(argv)
    repo_root = args.repo_root.resolve()
    out_dir = args.out_dir if args.out_dir.is_absolute() else (repo_root / args.out_dir)
    try:
        report = analyze_material_closure(repo_root, args.full_report, require_full=args.require_full_report)
        outputs = {"runtime_reconciled_material_evidence.json": json.dumps(report, indent=2, sort_keys=True, ensure_ascii=False) + "\n", "runtime_reconciled_material_evidence.md": render_markdown(report)}
        if args.check_output:
            for name, text in outputs.items():
                if (out_dir / name).read_text(encoding="utf-8") != text:
                    raise EvidenceError(f"Stale reconciled output: {name}")
        else:
            out_dir.mkdir(parents=True, exist_ok=True)
            for name, text in outputs.items():
                (out_dir / name).write_text(text, encoding="utf-8")
    except (EvidenceError, OSError) as exc:
        print(f"AG-A05 evidence error: {exc}", file=sys.stderr)
        return 2
    current = sum(len(row["playable_plan_ids"]) for row in report["current_target_materials"].values())
    print(f"AG-A05 target_playable={current}/{len(TARGET_PLAN_IDS)} missing_target_profiles={len(report['missing_target_profiles'])} evidence={report['runtime_evidence']['verification']}")
    return 0 if not report["missing_target_profiles"] else 2


if __name__ == "__main__":
    sys.exit(main())
