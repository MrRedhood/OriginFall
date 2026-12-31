#!/usr/bin/env python3
"""AG-A09: Build SHA-256-pinned first-cohort vehicle R2 repair manifest.

Reads antigravity/audits/AG-A09/vehicle_geometry_audit.json and hashes the
selected early-era source GLB packs to produce a deterministic, action-ready
manifest for Dot's cloud Blender execution.

Cohort 1 = the 30 earliest civilian vehicles across:
  - assets/runtime/vehicles/Vehicles_HumanPowered_001.glb
  - assets/runtime/vehicles/Vehicles_Cycles_AnimalDrawn_002.glb
  - assets/runtime/vehicles/Vehicles_Wagons_Rivercraft_003.glb
"""

from __future__ import annotations

import argparse
import hashlib
import json
import sys
from pathlib import Path
from typing import Any

COHORT1_PACKS: tuple[str, ...] = (
    "vehicles/Vehicles_HumanPowered_001.glb",
    "vehicles/Vehicles_Cycles_AnimalDrawn_002.glb",
    "vehicles/Vehicles_Wagons_Rivercraft_003.glb",
)
R2_BUDGET = 200


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as fh:
        for chunk in iter(lambda: fh.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def build_manifest(repo_root: Path, packs: tuple[str, ...] = COHORT1_PACKS) -> dict[str, Any]:
    audit_path = repo_root / "antigravity/audits/AG-A09/vehicle_geometry_audit.json"
    audit = json.loads(audit_path.read_text(encoding="utf-8"))
    vehicles = audit.get("vehicles") or {}

    pack_entries: list[dict[str, Any]] = []
    total_targets = 0

    for rel_pack in packs:
        full_pack = repo_root / "assets/runtime" / rel_pack
        if not full_pack.exists():
            raise FileNotFoundError(f"Missing source pack: {full_pack}")
        targets = []
        for vid in sorted(vehicles):
            vinfo = vehicles[vid]
            if rel_pack not in (vinfo.get("packs") or []):
                continue
            tiers = vinfo.get("tiers") or {}
            r2 = tiers.get("R2")
            if r2 is None or r2 > R2_BUDGET:
                targets.append({
                    "id": vid,
                    "source_mesh": f"{vid}_R1",
                    "target_mesh": f"{vid}_R2",
                    "action": "create_r2_from_r1" if r2 is None else "decimate_r2",
                    "r0_triangles": tiers.get("R0"),
                    "r1_triangles": tiers.get("R1"),
                    "current_r2_triangles": r2,
                    "max_r2_triangles": R2_BUDGET,
                })
        total_targets += len(targets)
        pack_entries.append({
            "pack_rel_path": f"assets/runtime/{rel_pack}",
            "output_filename": Path(rel_pack).name,
            "source_bytes": full_pack.stat().st_size,
            "source_sha256": sha256_file(full_pack),
            "target_count": len(targets),
            "targets": targets,
        })

    return {
        "schema": 1,
        "task_id": "AG-A09-PIPELINE",
        "cohort": "cohort1_early_civilian_vehicles",
        "r2_budget": R2_BUDGET,
        "execution_status": "unrun_Dot_cloud_required",
        "generator_script": "antigravity/tools/ag_a09_blender_generate_vehicle_r2.py",
        "dot_command": (
            "blender --background --python antigravity/tools/ag_a09_blender_generate_vehicle_r2.py -- "
            "--manifest antigravity/modules/AG-A09/vehicle_r2_cohort1_manifest.json "
            "--repo-root . --out-dir $TMPDIR/ag_a09_cohort1_out"
        ),
        "total_packs": len(pack_entries),
        "total_targets": total_targets,
        "packs": pack_entries,
    }


def render_markdown(manifest: dict[str, Any]) -> str:
    lines = [
        "# AG-A09 — Vehicle R2 Derivative Pipeline (Cohort 1)",
        "",
        f"- **Original planning status (immutable manifest input):** `{manifest['execution_status']}`",
        "- **Actual execution evidence:** See [verified cohort receipt](vehicle_r2_cohort1_receipt.json) and [execution report](vehicle_r2_cohort1_execution.md) when available. This manifest is an input proposal, not a live-runtime admission record.",
        f"- **Target budget:** `R2 <= {manifest['r2_budget']}` triangles per vehicle",
        f"- **Packs:** `{manifest['total_packs']}` · **Target vehicles:** `{manifest['total_targets']}`",
        f"- **Generator script:** `{manifest['generator_script']}`",
        "",
        "## Reproducible Command for Dot (Cloud Blender)",
        "",
        "```bash",
        manifest["dot_command"],
        "```",
        "",
        "## Packs & SHA-256 Pins",
        "",
        "| Source Pack | Bytes | SHA-256 | Targets |",
        "|---|---:|---|---:|",
    ]
    for p in manifest["packs"]:
        lines.append(
            f"| `{p['pack_rel_path']}` | {p['source_bytes']:,} | `{p['source_sha256']}` | {p['target_count']} |"
        )
    return "\n".join(lines) + "\n"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="AG-A09 vehicle R2 cohort 1 manifest builder")
    parser.add_argument("--repo-root", type=Path, default=Path("."))
    parser.add_argument("--out-dir", type=Path, default=Path("antigravity/modules/AG-A09"))
    args = parser.parse_args(argv)

    repo_root = args.repo_root.resolve()
    out_dir = args.out_dir if args.out_dir.is_absolute() else (repo_root / args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    manifest = build_manifest(repo_root)
    (out_dir / "vehicle_r2_cohort1_manifest.json").write_text(
        json.dumps(manifest, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    (out_dir / "vehicle_r2_cohort1_manifest.md").write_text(
        render_markdown(manifest), encoding="utf-8"
    )
    print(f"AG-A09-MANIFEST packs={manifest['total_packs']} targets={manifest['total_targets']}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
