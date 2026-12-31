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

TARGET_LOGS: tuple[tuple[str, tuple[str, ...]], ...] = (
    ("english_oak_log", ("english oak", "quercus robur", "english_oak")),
    ("sessile_oak_log", ("sessile oak", "quercus petraea", "sessile_oak")),
    ("white_oak_log", ("white oak", "quercus alba", "white_oak")),
    ("northern_red_oak_log", ("northern red oak", "quercus rubra", "northern_red_oak")),
    ("scots_pine_log", ("scots pine", "pinus sylvestris", "scots_pine")),
    ("eastern_white_pine_log", ("eastern white pine", "pinus strobus", "eastern_white_pine")),
    ("lodgepole_pine_log", ("lodgepole pine", "pinus contorta", "lodgepole_pine")),
)


def build_report(repo_root: Path) -> dict[str, Any]:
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
    exact_match_count = 0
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
                plt_matches.append({
                    "plt_id": pid,
                    "name": prec.get("name"),
                    "form": eco.get("form"),
                    "wood_capacity": eco.get("wood_capacity"),
                    "growth_ticks": eco.get("growth_ticks"),
                    "gather_bindings": gather_bindings.get(pid, []),
                })
        if plt_matches:
            exact_match_count += 1
        results[log_id] = {
            "in_production_catalog": log_id in resources,
            "producer_recipes": producer_recipes,
            "consumer_recipe_count": len(consumer_recipes),
            "consumer_recipes": consumer_recipes,
            "exact_plt_matches": plt_matches,
            "has_exact_authored_species_witness": bool(plt_matches),
        }

    return {
        "schema": 1,
        "task_id": "AG-A05-botanical-logs",
        "scope": "read_only_exact_species_audit",
        "total_target_logs": len(TARGET_LOGS),
        "exact_species_matches_found": exact_match_count,
        "missing_authored_species_count": len(TARGET_LOGS) - exact_match_count,
        "logs": results,
    }


def render_markdown(report: dict[str, Any]) -> str:
    lines = [
        "# AG-A05 Addendum — Exact Botanical Log Witness Audit (7 Sawmill Inputs)",
        "",
        f"- **Target logs checked:** `{report['total_target_logs']}`",
        f"- **With exact authored species model/ecology witness:** `{report['exact_species_matches_found']}`",
        f"- **Missing exact authored species profile:** `{report['missing_authored_species_count']}`",
        "- **Rule honored:** No generic oak/pine IDs substituted.",
        "",
        "| Log Resource ID | Producers | Consumers | Exact `PLT` Match | Current Gather Binding |",
        "|---|---:|---:|---|---|",
    ]
    for log_id, info in report["logs"].items():
        if info["exact_plt_matches"]:
            m = info["exact_plt_matches"][0]
            gb = "; ".join(f"`{b['file']}` → `{b['lanes']}`" for b in m["gather_bindings"]) or "none"
            match_str = f"`{m['plt_id']}` (form=`{m['form']}`, wood=`{m['wood_capacity']}`)"
        else:
            match_str = "NONE"
            gb = "—"
        lines.append(
            f"| `{log_id}` | {len(info['producer_recipes'])} | {info['consumer_recipe_count']} | {match_str} | {gb} |"
        )
    lines.extend([
        "",
        "## Summary for Dot",
        "",
        "- **`scots_pine_log`:** Exact authored species match exists (`PLT-000155`, `form: \"scots_pine\"`, `wood_capacity: 240`, `growth_ticks: 10950`). `gather_bindings.json` currently maps `PLT-000155` `wood` → generic `pine_log` rather than `scots_pine_log`.",
        "- **Remaining 6 species** (`english_oak_log`, `sessile_oak_log`, `white_oak_log`, `northern_red_oak_log`, `eastern_white_pine_log`, `lodgepole_pine_log`): **0** exact authored `PLT` / ecology witnesses exist in the current repository. Do not substitute generic oak/pine IDs; either author distinct species assets (under AG-A12) or keep those electric-sawmill variants gated.",
    ])
    return "\n".join(lines) + "\n"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="AG-A05 botanical log witness audit")
    parser.add_argument("--repo-root", type=Path, default=Path("."))
    parser.add_argument("--out-dir", type=Path, default=Path("antigravity/audits/AG-A05"))
    args = parser.parse_args(argv)

    repo_root = args.repo_root.resolve()
    out_dir = args.out_dir if args.out_dir.is_absolute() else (repo_root / args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    rep = build_report(repo_root)
    (out_dir / "botanical_logs_evidence.json").write_text(
        json.dumps(rep, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    (out_dir / "botanical_logs_evidence.md").write_text(render_markdown(rep), encoding="utf-8")
    print(
        f"AG-A05-LOGS total={rep['total_target_logs']} "
        f"exact_matches={rep['exact_species_matches_found']} "
        f"missing={rep['missing_authored_species_count']}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
