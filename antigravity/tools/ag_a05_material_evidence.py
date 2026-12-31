#!/usr/bin/env python3
"""AG-A05: Deterministic material & asset evidence handoff for the 5 blocked plans.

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
from pathlib import Path
from typing import Any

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
        if not clean or clean in seen or not clean.startswith(("assets/", "docs/", "world_generation/")):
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


def analyze_material_closure(repo_root: Path) -> dict[str, Any]:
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
            "technology": rec.get("technology"),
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


def render_markdown(report: dict[str, Any]) -> str:
    lines = [
        "# AG-A05 — Material & Asset Evidence Handoff (5 Blocked Plans)",
        "",
        f"- **production_catalog.json SHA-256:** `{report['production_catalog_sha256']}`",
        f"- **refined_metal_material_visual_resolver.json SHA-256:** `{report['resolver_sha256']}`",
        f"- **Missing target profiles:** `{len(report['missing_target_profiles'])}`",
        "- **Boundary:** Read-only evidence handoff. Dot owns live `production_catalog.json`, geology, and the 5-plan closure. Astra owns powered industrial dispatch.",
        "",
        "## 1. Blocked Construction Plans",
        "",
        "| Plan ID | Name | Blocker | Shard | Verified Visual Files |",
        "|---|---|---|---|---|",
    ]
    for pid, info in report["target_plans"].items():
        if not info.get("found"):
            lines.append(f"| `{pid}` | MISSING | — | — | — |")
            continue
        f_ok = sum(1 for f in info["files"] if f.get("exists"))
        lines.append(
            f"| `{pid}` | {info.get('name')} | `{info.get('expected_blocker')}` | `{info.get('shard')}` | {f_ok}/{len(info['files'])} exist |"
        )

    lines.extend(["", "## 2. Exact Recipe Chain Status", ""])
    for gap in report["gaps"]:
        lines.append(f"### `{gap['material']}` — blocks {', '.join(f'`{p}`' for p in gap['blocked_plans'])}")
        lines.append(f"- **Existing recipes in catalog:** `{gap['existing_downstream_recipes']}`")
        lines.append(f"- **Missing upstream recipe producers:** `{gap['missing_upstream_recipes_for']}`")
        lines.append(f"- **Existing catalog workstations:** `{gap['existing_workstations_in_catalog']}`")
        lines.append(f"- **Owner:** {gap['owner_for_closure']}")
        lines.append("- **Missing raw/source steps:**")
        for s in gap["missing_raw_sources"]:
            lines.append(f"  - {s}")
        lines.append("")

    lines.extend([
        "## 3. Verified Existing Source/Asset Candidates",
        "",
        "### Bronze / Copper / Tin Chain",
        "",
        "| Asset ID | Name | Shard | In `workstations` |",
        "|---|---|---|---|",
    ])
    for aid, info in report["bronze_chain_assets"].items():
        lines.append(
            f"| `{aid}` | {info.get('name', 'MISSING')} | `{info.get('shard', '—')}` | `{info.get('registered_workstation', False)}` |"
        )

    lines.extend([
        "",
        "### Aluminum / Bauxite Chain",
        "",
        "| Asset ID | Name | Shard | In `workstations` |",
        "|---|---|---|---|",
    ])
    for aid, info in report["aluminum_chain_assets"].items():
        lines.append(
            f"| `{aid}` | {info.get('name', 'MISSING')} | `{info.get('shard', '—')}` | `{info.get('registered_workstation', False)}` |"
        )

    lines.extend([
        "",
        "## 4. Metal Visual Resolver Coverage",
        "",
        f"- Mapped keys found: `{sorted(report['resolver_mappings'].keys())}`",
        "",
        "## 5. Key Integration Recommendation for Dot",
        "",
        "1. **`cast_bronze` is closer than `aluminum_ingot`:** `copper_ingot`, `bronze_stock`, and `cast_bronze_stock` recipes already exist on `BLD-000221` and `BLD-000223`, and all ore/smelter/refinery/foundry visual assets (`PRS-000139/140/143`, `BLD-000182/183`, `BLD-000201–203`, `BLD-000211–213`, `BLD-000221–223`) are already verified. Only finite copper/tin ore extraction and recipes producing `refined_copper` and `tin_ingot` remain.",
        "2. **`aluminum_ingot` has verified visual assets (`PRS-000070/152`, `BLD-000210/220/230/240/250`, `BLD-005616`) but zero producer recipes and no registered workstation in `production_catalog.json`.** Real closure should wait for finite bauxite geology + industrial electricity gating (Astra AS-U01/U09) rather than inventing a non-powered placeholder route.",
    ])
    return "\n".join(lines) + "\n"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="AG-A05 material evidence handoff")
    parser.add_argument("--repo-root", type=Path, default=Path("."))
    parser.add_argument("--out-dir", type=Path, default=Path("antigravity/audits/AG-A05"))
    args = parser.parse_args(argv)

    repo_root = args.repo_root.resolve()
    out_dir = args.out_dir if args.out_dir.is_absolute() else (repo_root / args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    report = analyze_material_closure(repo_root)
    (out_dir / "material_evidence.json").write_text(
        json.dumps(report, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    (out_dir / "material_evidence.md").write_text(render_markdown(report), encoding="utf-8")

    bronze_found = sum(1 for v in report["bronze_chain_assets"].values() if v.get("found"))
    alum_found = sum(1 for v in report["aluminum_chain_assets"].values() if v.get("found"))
    print(
        f"AG-A05 missing_targets={len(report['missing_target_profiles'])} "
        f"bronze_assets={bronze_found}/{len(BRONZE_CHAIN_ASSETS)} "
        f"aluminum_assets={alum_found}/{len(ALUMINUM_CHAIN_ASSETS)} "
        f"resolver_keys={len(report['resolver_mappings'])}"
    )
    return 0 if not report["missing_target_profiles"] else 2


if __name__ == "__main__":
    sys.exit(main())
