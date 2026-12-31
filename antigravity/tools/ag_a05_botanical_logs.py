#!/usr/bin/env python3
"""AG-A05 addendum: Exact botanical log & electrical component source evidence.

Checks Dot's 7 exact sawmill botanical log inputs against:
- world_generation/data/production_catalog.json
- world_generation/game/data/asset_profiles/PLT.json
- world_generation/data/plant_ecology_profiles.json
- world_generation/data/gather_bindings*.json

Does NOT substitute generic oak/pine IDs and does NOT modify any live file.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any

from ag_runtime_evidence import EvidenceError, RuntimeEvidence

TARGET_LOGS: tuple[tuple[str, tuple[str, ...]], ...] = (
    ("english_oak_log", ("english oak", "quercus robur", "english_oak")),
    ("sessile_oak_log", ("sessile oak", "quercus petraea", "sessile_oak")),
    ("white_oak_log", ("white oak", "quercus alba", "white_oak")),
    ("northern_red_oak_log", ("northern red oak", "quercus rubra", "northern_red_oak")),
    ("scots_pine_log", ("scots pine", "pinus sylvestris", "scots_pine")),
    ("eastern_white_pine_log", ("eastern white pine", "pinus strobus", "eastern_white_pine")),
    ("lodgepole_pine_log", ("lodgepole pine", "pinus contorta", "lodgepole_pine")),
)


def build_visual_candidate_report(repo_root: Path) -> dict[str, Any]:
    pc = json.loads((repo_root / "world_generation/data/production_catalog.json").read_text(encoding="utf-8"))
    plt_path = repo_root / "world_generation/game/data/asset_profiles/PLT.json"
    plt_records = json.loads(plt_path.read_text(encoding="utf-8")).get("records", {}) if plt_path.exists() else {}
    pep_path = repo_root / "world_generation/data/plant_ecology_profiles.json"
    pep = json.loads(pep_path.read_text(encoding="utf-8")) if pep_path.exists() else {}

    gather_bindings: dict[str, list[dict[str, Any]]] = {}
    for gp in sorted((repo_root / "world_generation/data").glob("gather_bindings*.json")):
        gd = json.loads(gp.read_text(encoding="utf-8"))
        for pid, pinfo in (gd.get("profiles") or {}).items():
            gather_bindings.setdefault(pid, []).append({
                "file": gp.relative_to(repo_root).as_posix(),
                "lanes": pinfo.get("lanes"),
            })

    resources = pc.get("resources") or {}
    recipes = pc.get("recipes") or []

    results: dict[str, Any] = {}
    visual_candidate_count = 0
    specific_name_count = 0
    exact_binding_count = 0
    for log_id, kws in TARGET_LOGS:
        consumer_recipes = [
            {"id": r.get("id"), "workstation": r.get("workstation"), "inputs": r.get("inputs"), "outputs": r.get("outputs")}
            for r in recipes
            if isinstance(r, dict) and log_id in (r.get("inputs") or {})
        ]
        producer_recipes = [
            r.get("id") for r in recipes if isinstance(r, dict) and log_id in (r.get("outputs") or {})
        ]
        plt_matches = []
        for pid, prec in sorted(plt_records.items()):
            txt = (str(prec.get("name", "")) + " " + str(prec.get("description", ""))).lower()
            eco = pep.get(pid) or {}
            form = str(eco.get("form", "")).lower()
            if any(kw in txt or kw == form for kw in kws):
                name = str(prec.get("name", "")).strip().lower()
                # Description/form strings describe artwork, not a verified
                # taxonomic identity. A common archetype named simply Pine
                # cannot be promoted to Pinus sylvestris by a form tag.
                specific_name = name in kws
                bindings = gather_bindings.get(pid, [])
                exact_wood = any(isinstance(b.get("lanes"), dict) and b["lanes"].get("wood") == log_id for b in bindings)
                access = prec.get("plant_access") or {}
                actions = (access.get("current_actions") or []) + (access.get("later_era_actions") or [])
                exact_access = any(isinstance(action, dict) and action.get("kind") == "wood" and action.get("resource_id") == log_id for action in actions)
                plt_matches.append({
                    "plt_id": pid,
                    "name": prec.get("name"),
                    "form": eco.get("form"),
                    "wood_capacity": eco.get("wood_capacity"),
                    "growth_ticks": eco.get("growth_ticks"),
                    "gather_bindings": bindings,
                    "profile_declares_specific_name": specific_name,
                    "exact_wood_binding": exact_wood,
                    "exact_profile_access_action": exact_access,
                    "specific_named_wood_lane_candidate": bool(specific_name and exact_wood and exact_access and isinstance(eco.get("wood_capacity"), (int, float)) and eco["wood_capacity"] > 0),
                })
        if plt_matches:
            visual_candidate_count += 1
        if any(row["profile_declares_specific_name"] for row in plt_matches):
            specific_name_count += 1
        if any(row["specific_named_wood_lane_candidate"] for row in plt_matches):
            exact_binding_count += 1
        results[log_id] = {
            "in_production_catalog": log_id in resources,
            "producer_recipes": producer_recipes,
            "consumer_recipe_count": len(consumer_recipes),
            "consumer_recipes": consumer_recipes,
            "visual_form_candidates": plt_matches,
            "has_visual_form_candidate": bool(plt_matches),
            "has_specific_named_wood_lane_candidate": any(row["specific_named_wood_lane_candidate"] for row in plt_matches),
        }

    return {
        "schema": 2,
        "task_id": "AG-A05-botanical-logs",
        "scope": "read_only_visual_form_and_named_wood_lane_candidates",
        "total_target_logs": len(TARGET_LOGS),
        "visual_form_candidate_count": visual_candidate_count,
        "without_visual_form_candidate_count": len(TARGET_LOGS) - visual_candidate_count,
        "profile_declared_specific_name_count": specific_name_count,
        "specific_named_wood_lane_candidate_count": exact_binding_count,
        "logs": results,
    }


def build_report(repo_root: Path, full_report: Path | None = None, *, require_full: bool = False) -> dict[str, Any]:
    runtime = RuntimeEvidence(repo_root, full_report, require_full=require_full)
    report = build_visual_candidate_report(repo_root)
    report["scope"] = "runtime_reconciled_visual_form_and_wood_lane_candidates"
    report["runtime_evidence"] = runtime.metadata
    report["runtime_reference_log_count"] = 0
    report["powered_sawmill_consumer_runtime_statuses"] = {}
    report["validated_exact_living_harvest_lane_count"] = None if runtime.full is None else 0
    for id, row in report["logs"].items():
        row["runtime_status"] = runtime.status("resources", id)
        row["runtime_evidence"] = runtime.row("resources", id)
        row["runtime_provenance"] = runtime.resource_provenance(id)
        row["producer_runtime_statuses"] = {rid: runtime.status("recipes", rid) for rid in row["producer_recipes"]}
        for rec in row["consumer_recipes"]:
            rec["runtime_status"] = runtime.status("recipes", rec["id"])
            if rec.get("workstation") == "BLD-000139":
                report["powered_sawmill_consumer_runtime_statuses"][rec["id"]] = rec["runtime_status"]
        if row["runtime_status"] == "reference_only":
            report["runtime_reference_log_count"] += 1
        detail = row["runtime_evidence"]
        validated = None if runtime.full is None else bool(detail and detail["status"] == "playable" and "plant" in detail["source_kinds"] and detail["source_chain_witness"] and row["has_specific_named_wood_lane_candidate"])
        row["validated_exact_living_harvest_lane"] = validated
        if validated:
            report["validated_exact_living_harvest_lane_count"] += 1
    return report


def render_markdown(report: dict[str, Any]) -> str:
    lines = [
        "# AG-A05 Addendum — Runtime-reconciled botanical log evidence",
        "",
        f"- **Target logs:** {report['total_target_logs']}",
        f"- **Visual-form candidates:** {report['visual_form_candidate_count']}",
        f"- **Profile-declared specific-name candidates:** {report['profile_declared_specific_name_count']}",
        f"- **Specific-named wood lane candidates:** {report['specific_named_wood_lane_candidate_count']}",
        f"- **Validated exact living harvest lanes:** {report['validated_exact_living_harvest_lane_count'] if report['validated_exact_living_harvest_lane_count'] is not None else 'unverified without matching full report'}",
        f"- **Runtime reference-only log IDs:** {report['runtime_reference_log_count']}",
        f"- **Runtime evidence level:** `{report['runtime_evidence']['verification']}`",
        "- A visual form label is an art/model candidate, not proof of botanical taxonomy or an exact resource harvest. No generic oak/pine ID is substituted or promoted.",
        "- The earlier botanical report is retained as historical static evidence; its exact-species terminology is not treated as current proof.",
        "",
        "| Log resource | Visual-form candidates | Declared name | Gathered wood IDs | Exact living harvest lane | Runtime status |",
        "|---|---|---|---|---|---|",
    ]
    for id, row in report["logs"].items():
        candidates = row["visual_form_candidates"]
        ids = ", ".join(f"{m['plt_id']} ({m['form']})" for m in candidates) or "none"
        names = ", ".join(str(m["name"]) for m in candidates) or "none"
        wood = sorted({str(b["lanes"]["wood"]) for m in candidates for b in m["gather_bindings"] if isinstance(b.get("lanes"), dict) and b["lanes"].get("wood")})
        lane = row["validated_exact_living_harvest_lane"]
        lines.append(f"| `{id}` | {ids} | {names} | {', '.join(wood) or 'none'} | {'yes' if lane is True else 'no' if lane is False else 'unverified'} | {row['runtime_status']} |")
    lines.extend(["", "## Exact powered sawmill consumer recipes", ""] )
    for id, status in sorted(report["powered_sawmill_consumer_runtime_statuses"].items()):
        lines.append(f"- `{id}`: {status}.")
    lines.extend(["", "An apparent form match without a specific named profile, explicit exact wood binding, exact player harvest action and current runtime plant route remains only a candidate. A corroborated lane means matching static identity/binding and a runtime plant route, not an observed player harvest receipt, natural abundance or full taxonomic verification. The original seven exact-log sawmill recipes must remain gated unless their own runtime producer and input evidence changes."])
    return "\n".join(lines) + "\n"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="AG-A05 runtime-reconciled botanical log evidence")
    parser.add_argument("--repo-root", type=Path, default=Path("."))
    parser.add_argument("--out-dir", type=Path, default=Path("antigravity/audits/AG-A05"))
    parser.add_argument("--full-report", type=Path, help="Exact fresh Godot compiler full report")
    parser.add_argument("--require-full-report", action="store_true")
    parser.add_argument("--check-output", action="store_true")
    args = parser.parse_args(argv)
    repo_root = args.repo_root.resolve()
    out_dir = args.out_dir if args.out_dir.is_absolute() else (repo_root / args.out_dir)
    try:
        report = build_report(repo_root, args.full_report, require_full=args.require_full_report)
        outputs = {"runtime_reconciled_botanical_logs.json": json.dumps(report, indent=2, sort_keys=True, ensure_ascii=False) + "\n", "runtime_reconciled_botanical_logs.md": render_markdown(report)}
        if args.check_output:
            for name, text in outputs.items():
                if (out_dir / name).read_text(encoding="utf-8") != text:
                    raise EvidenceError(f"Stale reconciled output: {name}")
        else:
            out_dir.mkdir(parents=True, exist_ok=True)
            for name, text in outputs.items():
                (out_dir / name).write_text(text, encoding="utf-8")
    except (EvidenceError, OSError) as exc:
        print(f"AG-A05-LOGS evidence error: {exc}", file=sys.stderr)
        return 2
    print(f"AG-A05-LOGS total={report['total_target_logs']} visual_candidates={report['visual_form_candidate_count']} validated_exact_lanes={report['validated_exact_living_harvest_lane_count']} runtime_reference={report['runtime_reference_log_count']}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
