#!/usr/bin/env python3
"""AG-A08: Build SHA-256-pinned Cohort 2 canopy flora far-tier proposal manifest.

Reads antigravity/modules/AG-A09/flora_primary_lod_reconciliation.json (Dot's
verified baseline of all 271 primary flora) and selects all remaining unattempted
non-approved canopy species (binding.kind in {'tree', 'palm'}).

Does NOT modify any live GLB, policy, stage, or flora binding.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import sys
from collections import Counter, defaultdict
from pathlib import Path
from typing import Any

CANOPY_KINDS = ("tree", "palm")
MAX_R2_TRIS = 200
MIN_R2_TRIS = 7  # strictly > 6 (excludes tiny cutout cards)
MAX_R2_RATIO_OF_R1 = 0.75


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as fh:
        for chunk in iter(lambda: fh.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def build_cohort2_manifest(repo_root: Path, verify_disk_sha: bool = True) -> dict[str, Any]:
    rec_path = repo_root / "antigravity/modules/AG-A09/flora_primary_lod_reconciliation.json"
    rec = json.loads(rec_path.read_text(encoding="utf-8"))
    rows = rec.get("rows") or []

    by_pack: dict[str, list[dict[str, Any]]] = defaultdict(list)
    pack_pins: dict[str, dict[str, Any]] = {}
    kind_counts = Counter()
    status_counts = Counter()
    skipped_already_approved = 0
    skipped_cohort1 = 0
    skipped_non_canopy = 0

    for row in rows:
        if row.get("approved_far"):
            skipped_already_approved += 1
            continue
        if row.get("future_selected"):
            skipped_cohort1 += 1
            continue
        binding = row.get("binding") or {}
        kind = str(binding.get("kind", "unknown"))
        if kind not in CANOPY_KINDS:
            skipped_non_canopy += 1
            continue

        src_path = str(row["source_path"])
        if src_path not in pack_pins:
            pins = dict(row.get("source_pins") or {})
            if verify_disk_sha:
                full = repo_root / src_path
                if not full.exists():
                    raise FileNotFoundError(f"Missing flora source pack: {full}")
                actual_sha = sha256_file(full)
                if pins.get("sha256") and actual_sha != pins["sha256"]:
                    raise RuntimeError(
                        f"SHA-256 mismatch for {src_path}: manifest={pins['sha256']} disk={actual_sha}"
                    )
                pins["disk_verified"] = True
            else:
                pins["disk_verified"] = False
            pack_pins[src_path] = pins

        r1_tris = int(((row.get("tiers") or {}).get("R1") or {}).get("triangles", 0))
        r2_tris = int(((row.get("tiers") or {}).get("R2") or {}).get("triangles", 0))
        target_cap = min(MAX_R2_TRIS, max(MIN_R2_TRIS, int(r1_tris * MAX_R2_RATIO_OF_R1)))

        kind_counts[kind] += 1
        status_counts[str(row.get("status", "unknown"))] += 1
        by_pack[src_path].append({
            "id": row["id"],
            "name": row.get("name"),
            "kind": kind,
            "form": binding.get("form"),
            "phenology": binding.get("phenology"),
            "autumn_palette": binding.get("autumn_palette"),
            "can_fell": bool(binding.get("can_fell", False)),
            "status": row.get("status"),
            "r1_triangles": r1_tris,
            "current_r2_triangles": r2_tris,
            "target_r2_node": f"{row['id']}_R2_mobile_v1",
            "min_r2_triangles": MIN_R2_TRIS,
            "max_r2_triangles": target_cap,
            "preserve_original_r2_card": True,
        })

    packs_out = []
    for src_path in sorted(by_pack):
        roles = sorted(by_pack[src_path], key=lambda x: x["id"])
        packs_out.append({
            "source_path": src_path,
            "output_filename": Path(src_path).name,
            "source_pins": pack_pins[src_path],
            "target_count": len(roles),
            "roles": roles,
        })

    total_targets = sum(p["target_count"] for p in packs_out)
    return {
        "schema": 1,
        "task_id": "AG-A08-FLORA-C2",
        "scope": "future_only_canopy_flora_r2_proposal",
        "execution_status": "unrun_Dot_cloud_required",
        "baseline_reconciliation": "antigravity/modules/AG-A09/flora_primary_lod_reconciliation.json",
        "policy_gate": {
            "max_r2_triangles": MAX_R2_TRIS,
            "min_r2_triangles": MIN_R2_TRIS,
            "max_r2_ratio_of_r1": MAX_R2_RATIO_OF_R1,
            "height_ratio": [0.85, 1.15],
            "horizontal_ratio": [0.65, 1.35],
            "max_ground_drift_ratio": 0.12,
            "preserve_wind_shader_compatibility": True,
        },
        "skipped": {
            "already_approved_far": skipped_already_approved,
            "cohort1_already_selected": skipped_cohort1,
            "remaining_non_canopy_deferred": skipped_non_canopy,
        },
        "total_packs": len(packs_out),
        "total_targets": total_targets,
        "counts_by_kind": dict(sorted(kind_counts.items())),
        "counts_by_status": dict(sorted(status_counts.items())),
        "packs": packs_out,
    }


def render_markdown(manifest: dict[str, Any]) -> str:
    lines = [
        "# AG-A08 — Canopy Flora Far-Tier Cohort 2 Proposal",
        "",
        f"- **Status:** `{manifest['execution_status']}` (data/manifest only; **NOT live**)",
        f"- **Packs:** `{manifest['total_packs']}` · **Target roles:** **`{manifest['total_targets']}`** (`{manifest['counts_by_kind']}`)",
        f"- **Prior status breakdown:** `{manifest['counts_by_status']}`",
        f"- **Skipped:** `{manifest['skipped']}`",
        f"- **Policy gate:** `R2` in `[7, min(200, floor(0.75 * R1))]`, height ratio `0.85–1.15`, horizontal `0.65–1.35`, ground drift `<= 12%`, original wind shader & cards preserved.",
        "",
        "## Packs & SHA-256 Pins",
        "",
        "| Source Pack | Targets | Bytes | Disk SHA Verified | SHA-256 |",
        "|---|---:|---:|---|---|",
    ]
    for p in manifest["packs"]:
        sp = p["source_pins"]
        lines.append(
            f"| `{p['source_path']}` | {p['target_count']} | {sp.get('bytes', 0):,} | `{sp.get('disk_verified')}` | `{sp.get('sha256')}` |"
        )
    lines.extend(["", "## Target Canopy Flora Roles", "", "| ID | Name | Kind | Form | R1 Tris | Current R2 | Target Max R2 | Status |", "|---|---|---|---|---:|---:|---:|---|"])
    for p in manifest["packs"]:
        for r in p["roles"]:
            lines.append(
                f"| `{r['id']}` | {r['name']} | `{r['kind']}` | `{r['form']}` | {r['r1_triangles']} | {r['current_r2_triangles']} | {r['max_r2_triangles']} | `{r['status']}` |"
            )
    lines.extend([
        "",
        "## Notes for Dot Execution",
        "",
        "- Execute via Dot's pinned Blender 4.3.2 canopy simplification pipeline (modeled on `antigravity/tools/ag_flora_tree_future_r2.py`), preserving all original R0/R1/R2 card nodes, UVs, textures, materials, transforms, and wind shader compatibility.",
        "- **Deferred non-canopy backlog:** `117` remaining ground-cover/shrub/herb/flexible/stiff/aquatic flora stay untouched until canopy Cohort 2 completes.",
    ])
    return "\n".join(lines) + "\n"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="AG-A08 canopy flora Cohort 2 manifest builder")
    parser.add_argument("--repo-root", type=Path, default=Path("."))
    parser.add_argument("--out-dir", type=Path, default=Path("antigravity/modules/AG-A08"))
    parser.add_argument("--no-verify-disk", action="store_true")
    args = parser.parse_args(argv)

    repo_root = args.repo_root.resolve()
    out_dir = args.out_dir if args.out_dir.is_absolute() else (repo_root / args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    manifest = build_cohort2_manifest(repo_root, verify_disk_sha=not args.no_verify_disk)
    (out_dir / "flora_canopy_cohort2_manifest.json").write_text(
        json.dumps(manifest, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    (out_dir / "flora_canopy_cohort2_manifest.md").write_text(
        render_markdown(manifest), encoding="utf-8"
    )
    print(
        f"AG-A08-FLORA-C2 packs={manifest['total_packs']} targets={manifest['total_targets']} "
        f"kinds={manifest['counts_by_kind']}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
