#!/usr/bin/env python3
"""AG-A09: Non-destructive Blender 4.x headless generator for vehicle R2 LODs.

UNRUN in Antigravity environment (no Blender available). Execute on Dot's cloud:
  blender --background --python antigravity/tools/ag_a09_blender_generate_vehicle_r2.py -- \\
    --manifest antigravity/modules/AG-A09/vehicle_r2_cohort1_manifest.json \\
    --repo-root . --out-dir /tmp/ag_a09_cohort1_out

Contract:
- Verifies exact SHA-256 of every input GLB before processing.
- Never overwrites source files under assets/runtime/.
- Preserves all existing R0, R1, used, damaged, and maintenance meshes intact.
- Creates <VEH-ID>_R2 (or decimates existing <VEH-ID>_R2) to <= max_r2_triangles (200)
  while preserving origin/pivot, scale, UV layers, and shared material assignment.
- Emits a deterministic receipt JSON with exact triangle counts & output SHA-256 hashes.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import sys
from pathlib import Path
from typing import Any


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as fh:
        for chunk in iter(lambda: fh.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def parse_args() -> argparse.Namespace:
    argv = sys.argv
    if "--" in argv:
        argv = argv[argv.index("--") + 1 :]
    else:
        argv = []
    p = argparse.ArgumentParser(description="Generate non-destructive vehicle R2 GLB derivatives")
    p.add_argument("--manifest", type=Path, required=True)
    p.add_argument("--repo-root", type=Path, default=Path("."))
    p.add_argument("--out-dir", type=Path, required=True)
    return p.parse_args(argv)


def count_tris(obj: Any) -> int:
    mesh = obj.data
    mesh.calc_loop_triangles()
    return len(mesh.loop_triangles)


def decimate_to_budget(bpy_mod: Any, obj: Any, max_tris: int) -> int:
    current = count_tris(obj)
    if current <= max_tris:
        return current
    ratio = max(0.05, min(0.99, (max_tris - 2) / float(max(current, 1))))
    bpy_mod.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy_mod.context.view_layer.objects.active = obj
    mod = obj.modifiers.new(name="AG_R2_Decimate", type="DECIMATE")
    mod.decimate_type = "COLLAPSE"
    mod.ratio = ratio
    mod.use_collapse_triangulate = True
    bpy_mod.ops.object.modifier_apply(modifier=mod.name)
    return count_tris(obj)


def process_pack(bpy_mod: Any, pack: dict[str, Any], repo_root: Path, out_dir: Path) -> dict[str, Any]:
    src = (repo_root / pack["pack_rel_path"]).resolve()
    actual_sha = sha256_file(src)
    if actual_sha != pack["source_sha256"]:
        raise RuntimeError(
            f"SHA-256 mismatch for {src}: expected {pack['source_sha256']}, got {actual_sha}"
        )

    bpy_mod.ops.wm.read_factory_settings(use_empty=True)
    bpy_mod.ops.import_scene.gltf(filepath=str(src))

    results = []
    for target in pack["targets"]:
        src_name = target["source_mesh"]
        dst_name = target["target_mesh"]
        max_tris = int(target["max_r2_triangles"])

        if target["action"] == "decimate_r2" and dst_name in bpy_mod.data.objects:
            r2_obj = bpy_mod.data.objects[dst_name]
        else:
            src_obj = bpy_mod.data.objects.get(src_name)
            if src_obj is None:
                results.append({"id": target["id"], "status": "missing_source_mesh", "source_mesh": src_name})
                continue
            r2_obj = src_obj.copy()
            r2_obj.data = src_obj.data.copy()
            r2_obj.name = dst_name
            r2_obj.data.name = dst_name
            bpy_mod.context.collection.objects.link(r2_obj)

        before = count_tris(r2_obj)
        after = decimate_to_budget(bpy_mod, r2_obj, max_tris)
        # Preserve exact transform/pivot and verify budget
        results.append({
            "id": target["id"],
            "status": "ok" if after <= max_tris else "over_budget",
            "before_triangles": before,
            "after_triangles": after,
            "budget": max_tris,
        })

    out_dir.mkdir(parents=True, exist_ok=True)
    dst_glb = out_dir / pack["output_filename"]
    if dst_glb.resolve() == src.resolve():
        raise RuntimeError("Refusing to overwrite source GLB")

    bpy_mod.ops.export_scene.gltf(
        filepath=str(dst_glb),
        export_format="GLB",
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
        export_yup=True,
    )
    return {
        "pack_rel_path": pack["pack_rel_path"],
        "source_sha256": actual_sha,
        "output_glb": str(dst_glb),
        "output_bytes": dst_glb.stat().st_size,
        "output_sha256": sha256_file(dst_glb),
        "targets": results,
    }


def main() -> int:
    import bpy  # type: ignore[import-not-found]

    args = parse_args()
    manifest = json.loads(args.manifest.read_text(encoding="utf-8"))
    receipts = []
    failures = 0
    for pack in manifest["packs"]:
        rec = process_pack(bpy, pack, args.repo_root.resolve(), args.out_dir.resolve())
        receipts.append(rec)
        failures += sum(1 for t in rec["targets"] if t["status"] != "ok")

    receipt_path = args.out_dir.resolve() / "vehicle_r2_generation_receipt.json"
    receipt_path.write_text(
        json.dumps({"schema": 1, "task_id": manifest["task_id"], "failures": failures, "packs": receipts}, indent=2)
        + "\n",
        encoding="utf-8",
    )
    print(f"AG-A09-BLENDER packs={len(receipts)} failures={failures} receipt={receipt_path}")
    return 0 if failures == 0 else 2


if __name__ == "__main__":
    sys.exit(main())
