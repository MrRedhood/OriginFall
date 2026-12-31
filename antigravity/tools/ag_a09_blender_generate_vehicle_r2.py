#!/usr/bin/env python3
"""AG-A09: strict non-destructive vehicle cohort creation (Blender 4.3.2).

Reuses the exact current approved V1 derivatives for 11 cohort vehicles and
adds only 19 missing, currently unadmitted future R2 roles. The two real haul
carriers already have approved V1 geometry; this tool does not modify the live
roster, geometry overlay, source packs or runtime. The old whole-scene Blender
gltf import/re-export approach is deliberately replaced by binary append-only
grafting via the existing canonical V1 optimizer.

Run in cloud Blender:
  blender -b --factory-startup --threads 2 --python-exit-code 2 --python \
    antigravity/tools/ag_a09_blender_generate_vehicle_r2.py -- \
    --manifest antigravity/modules/AG-A09/vehicle_r2_cohort1_manifest.json \
    --repo-root . --out-dir /tmp/ag_a09_cohort1_out --check-expected
"""
from __future__ import annotations
import argparse
import copy
import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
from ag_a09_vehicle_r2_contract import (  # noqa: E402
    BLENDER_VERSION, MAX_R2, GLB, approved_path, build_receipt, read_contract,
    require, sha, verify_file, verify_pack, verify_prefix,
)

# Same in-memory GLB append-only reduction used by V1. No import/export of
# original vehicle scene, materials, rig or original vertices occurs here.
from optimize_v1_lods_blender import prepare_one  # noqa: E402

RECEIPT_REL = "antigravity/modules/AG-A09/vehicle_r2_cohort1_receipt.json"


def parse_args():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--manifest", type=Path, required=True)
    p.add_argument("--repo-root", type=Path, default=Path("."))
    p.add_argument("--out-dir", type=Path, required=True)
    p.add_argument("--approved-geometry-root", type=Path,
                   help="Reuse existing generate_v1_geometry output; exact overlay hashes required")
    p.add_argument("--check-expected", action="store_true",
                   help="Require exact checked deterministic cohort receipt before publishing")
    return p.parse_args(args)


def prepare_approved(contract, work: Path) -> Path:
    """Reproduce only three approved source packs using the existing pipeline."""
    root = contract["root"]
    plan_file = work / "approved-plan.json"
    plan_file.write_text(json.dumps([r["plan"] for r in contract["rows"]], indent=2) + "\n")
    generated = work / "canonical-v1-optimizer"
    script = root / "world_generation/tools/optimize_v1_lods_blender.py"
    subprocess.run([
        bpy.app.binary_path, "-b", "--factory-startup", "--threads", "2",
        "--python-exit-code", "2", "--python", str(script), "--",
        "--plan", str(plan_file), "--root", str(root), "--out", str(generated),
    ], check=True)
    # Recreate the exact existing geometry-root contract. These temporary
    # baseline files are checked against pinned V1 hashes and not published.
    approved = work / "approved-geometry-root"
    for row in contract["rows"]:
        source = generated / row["manifest"]["pack_rel_path"]
        dest = approved / row["overlay"]["derivative_path"]
        verify_file(source, row["overlay"]["derivative_sha256"], row["overlay"]["bytes"])
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source, dest)
    return approved


def future_pack(row, approved: Path, output: Path):
    original, prior = GLB(row["source"]), GLB(approved)
    verify_prefix(original, prior, row["active_ids"])
    future_ids = set(row["targets"]) - row["active_ids"]
    result = GLB(approved)
    for aid in sorted(future_ids):
        source_id = result.mesh_node_id(aid + "_R1")
        require(source_id is not None and result.mesh_node_id(aid + "_R2") is None,
                f"Future role no longer genuinely missing: {aid}")
        q = result.quality(source_id)
        # Already-under-cap, healthy source geometry must not be unnecessarily
        # decimated. Duplicate its primitive references only, retaining the
        # byte-identical original positions, UVs, indices and material.
        if q["triangles"] <= MAX_R2 and q["degenerate"] == q["bad_skin_vertices"] == q["bad_uv_accessors"] == 0:
            result.append_lod_node(source_id, aid + "_R2", copy.deepcopy(result.mesh_primitives(source_id)))
            mode = "exact_R1_geometry_copy"
        else:
            report = prepare_one(result, aid, MAX_R2)
            require(report["status"] == "generated", f"Unexpected canonical reduction result: {aid}")
            mode = "canonical_Blender_decimation"
        print("AG_A09_FUTURE_R2", aid, mode, result.quality(result.mesh_node_id(aid + "_R2"))["triangles"], flush=True)
    result.save(output)
    return verify_pack(row, approved, output)


def publish_verified(temp: Path, out: Path, receipt: dict):
    # Never replace a changed user output; all cohort members are checked before
    # publication. Existing identically verified files are reusable.
    paths = [p["future_output_filename"] for p in receipt["packs"]] + ["vehicle_r2_generation_receipt.json"]
    out.mkdir(parents=True, exist_ok=True)
    for name in paths:
        dest = out / name
        require(dest.resolve().is_relative_to(out.resolve()), "Cohort output escaped destination")
        if dest.exists():
            require(dest.is_file() and sha(dest) == sha(temp / name), f"Existing cohort output differs: {name}")
    for name in paths:
        dest = out / name
        if not dest.exists():
            with (temp / name).open("rb") as src, dest.open("xb") as target:
                shutil.copyfileobj(src, target)


def main():
    require(tuple(bpy.app.version)[:3] == (4, 3, 2), f"Exact Blender {BLENDER_VERSION} required")
    args = parse_args()
    root, out = args.repo_root.resolve(), args.out_dir.resolve()
    # Generation never publishes into the project or source/archive paths.
    require(not out.is_relative_to(root) and not root.is_relative_to(out), "Use an isolated output directory outside the source repository")
    contract = read_contract(root, args.manifest.resolve())
    with tempfile.TemporaryDirectory(prefix="originfall_ag_a09_") as tmp:
        work = Path(tmp)
        approved_root = args.approved_geometry_root.resolve() if args.approved_geometry_root else prepare_approved(contract, work)
        output = work / "future-cohort"
        output.mkdir()
        packages = []
        for row in contract["rows"]:
            approved = approved_path(approved_root, row)
            target = output / row["manifest"]["output_filename"]
            packages.append(future_pack(row, approved, target))
        receipt = build_receipt(contract, packages)
        text = json.dumps(receipt, indent=2, sort_keys=True) + "\n"
        if args.check_expected:
            expected = (root / RECEIPT_REL).read_text(encoding="utf-8")
            require(text == expected, "Future cohort receipt drift; no outputs published")
        (output / "vehicle_r2_generation_receipt.json").write_text(text, encoding="utf-8")
        publish_verified(output, out, receipt)
    print(f"AG_A09_COHORT_VERIFIED packs={len(packages)} approved_reused={receipt['approved_v1_roles_preserved']} "
          f"future_generated={receipt['new_future_roles']} exact_copies={receipt['exact_under_cap_copies']} "
          f"decimated={receipt['canonical_decimations']} failures=0 live_promotions=0", flush=True)


if __name__ == "__main__":
    main()
