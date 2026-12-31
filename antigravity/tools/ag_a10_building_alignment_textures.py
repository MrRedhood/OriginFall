#!/usr/bin/env python3
"""AG-A10: Read-only building base/pivot alignment & embedded texture audit.

Scans all .glb files under assets/runtime/buildings/ using direct binary glTF 2.0
and PNG/JPEG header parsing (no Blender, Godot, or Pillow required):
- Per-mesh POSITION accessor min/max bounds (Y_min vs 0.0 ± 0.001 m, X/Z center offset, footprint)
- Embedded image dimensions (PNG/JPEG) vs cap thresholds (>1024, >512) and power-of-two check
- Material alphaMode distribution (OPAQUE / MASK / BLEND) and PBR texture slot usage

Preserves all original GLB/Blend files (read-only).
"""

from __future__ import annotations

import argparse
import json
import struct
import sys
from collections import Counter
from pathlib import Path
from typing import Any

GLB_MAGIC = 0x46546C67
GLB_CHUNK_JSON = 0x4E4F534A
GLB_CHUNK_BIN = 0x004E4942
Y_TOL_M = 0.001
CENTER_TOL_M = 0.5


def is_pow2(n: int) -> bool:
    return n > 0 and (n & (n - 1)) == 0


def parse_image_size(data: bytes, mime: str) -> tuple[int, int] | None:
    """Parse PNG or JPEG dimensions directly from raw bytes."""
    if data.startswith(b"\x89PNG\r\n\x1a\n") and len(data) >= 24:
        w, h = struct.unpack_from(">II", data, 16)
        return int(w), int(h)
    if data.startswith(b"\xff\xd8") or "jpeg" in mime.lower():
        i = 2
        n = len(data)
        while i + 4 < n:
            if data[i] != 0xFF:
                i += 1
                continue
            marker = data[i + 1]
            i += 2
            if marker in (0xD8, 0xD9, 0x01) or (0xD0 <= marker <= 0xD7):
                continue
            if i + 2 > n:
                break
            seg_len = struct.unpack_from(">H", data, i)[0]
            if marker in (0xC0, 0xC1, 0xC2, 0xC3, 0xC5, 0xC6, 0xC7, 0xC9, 0xCA, 0xCB, 0xCD, 0xCE, 0xCF):
                if i + 7 <= n:
                    h, w = struct.unpack_from(">HH", data, i + 3)
                    return int(w), int(h)
                return None
            i += seg_len
    return None


def audit_building_glb(path: Path) -> dict[str, Any]:
    raw = path.read_bytes()
    if len(raw) < 20:
        return {"valid": False, "error": "GLB too small"}
    magic, version, total_len = struct.unpack_from("<III", raw, 0)
    if magic != GLB_MAGIC or version != 2 or total_len != len(raw):
        return {"valid": False, "error": "invalid GLB header"}
    j_len, j_type = struct.unpack_from("<II", raw, 12)
    if j_type != GLB_CHUNK_JSON:
        return {"valid": False, "error": "first chunk not JSON"}
    gltf = json.loads(raw[20 : 20 + j_len].decode("utf-8"))
    offset = 20 + j_len
    bin_bytes = b""
    if offset + 8 <= len(raw):
        b_len, b_type = struct.unpack_from("<II", raw, offset)
        if b_type == GLB_CHUNK_BIN:
            bin_bytes = raw[offset + 8 : offset + 8 + b_len]

    accessors = gltf.get("accessors") or []
    buffer_views = gltf.get("bufferViews") or []

    # Mesh alignment audit from POSITION accessor min/max
    meshes_checked = 0
    y_aligned = 0
    y_below_ground = 0
    y_above_ground = 0
    off_center_xz = 0
    bad_meshes_sample: list[dict[str, Any]] = []

    for m in gltf.get("meshes") or []:
        xmin = ymin = zmin = float("inf")
        xmax = ymax = zmax = float("-inf")
        has_bounds = False
        for prim in m.get("primitives") or []:
            pos_idx = (prim.get("attributes") or {}).get("POSITION")
            if pos_idx is None or pos_idx >= len(accessors):
                continue
            acc = accessors[pos_idx]
            mn, mx = acc.get("min"), acc.get("max")
            if isinstance(mn, list) and len(mn) == 3 and isinstance(mx, list) and len(mx) == 3:
                has_bounds = True
                xmin, ymin, zmin = min(xmin, mn[0]), min(ymin, mn[1]), min(zmin, mn[2])
                xmax, ymax, zmax = max(xmax, mx[0]), max(ymax, mx[1]), max(zmax, mx[2])
        if not has_bounds:
            continue
        meshes_checked += 1
        cx = 0.5 * (xmin + xmax)
        cz = 0.5 * (zmin + zmax)
        if abs(ymin) <= Y_TOL_M:
            y_aligned += 1
        elif ymin < -Y_TOL_M:
            y_below_ground += 1
        else:
            y_above_ground += 1
        if abs(cx) > CENTER_TOL_M or abs(cz) > CENTER_TOL_M:
            off_center_xz += 1
        if (abs(ymin) > Y_TOL_M or abs(cx) > CENTER_TOL_M or abs(cz) > CENTER_TOL_M) and len(bad_meshes_sample) < 3:
            bad_meshes_sample.append({
                "mesh": m.get("name"),
                "y_min": round(ymin, 4),
                "center_xz": [round(cx, 4), round(cz, 4)],
                "footprint_xz": [round(xmax - xmin, 3), round(zmax - zmin, 3)],
            })

    # Embedded image resolution audit
    images_checked = 0
    images_over_1024 = 0
    images_over_512 = 0
    images_non_pow2 = 0
    max_dim = 0
    img_sizes: list[str] = []

    for img in gltf.get("images") or []:
        if not isinstance(img, dict):
            continue
        bv_idx = img.get("bufferView")
        if bv_idx is None or bv_idx >= len(buffer_views):
            continue
        bv = buffer_views[bv_idx]
        start = int(bv.get("byteOffset", 0))
        length = int(bv.get("byteLength", 0))
        mime = str(img.get("mimeType", ""))
        dims = parse_image_size(bin_bytes[start : start + length], mime)
        if dims is None:
            continue
        w, h = dims
        images_checked += 1
        md = max(w, h)
        max_dim = max(max_dim, md)
        img_sizes.append(f"{w}x{h}")
        if md > 1024:
            images_over_1024 += 1
        elif md > 512:
            images_over_512 += 1
        if not (is_pow2(w) and is_pow2(h)):
            images_non_pow2 += 1

    # Material alpha & PBR slot usage
    alpha_modes = Counter()
    pbr_slots = Counter()
    for mat in gltf.get("materials") or []:
        if not isinstance(mat, dict):
            continue
        alpha_modes[str(mat.get("alphaMode", "OPAQUE"))] += 1
        pbr = mat.get("pbrMetallicRoughness") or {}
        if "baseColorTexture" in pbr:
            pbr_slots["baseColorTexture"] += 1
        if "metallicRoughnessTexture" in pbr:
            pbr_slots["metallicRoughnessTexture"] += 1
        if "normalTexture" in mat:
            pbr_slots["normalTexture"] += 1
        if "emissiveTexture" in mat:
            pbr_slots["emissiveTexture"] += 1
        if "occlusionTexture" in mat:
            pbr_slots["occlusionTexture"] += 1

    return {
        "valid": True,
        "bytes": len(raw),
        "meshes_checked": meshes_checked,
        "y_aligned": y_aligned,
        "y_below_ground": y_below_ground,
        "y_above_ground": y_above_ground,
        "off_center_xz": off_center_xz,
        "bad_meshes_sample": bad_meshes_sample,
        "images_checked": images_checked,
        "images_over_1024": images_over_1024,
        "images_over_512": images_over_512,
        "images_non_pow2": images_non_pow2,
        "max_image_dim": max_dim,
        "image_sizes": sorted(set(img_sizes)),
        "alpha_modes": dict(sorted(alpha_modes.items())),
        "pbr_slots": dict(sorted(pbr_slots.items())),
    }


def build_report(repo_root: Path) -> dict[str, Any]:
    bdir = repo_root / "assets/runtime/buildings"
    glb_files = sorted(bdir.rglob("*.glb")) if bdir.exists() else []

    totals = Counter()
    alpha_totals = Counter()
    pbr_totals = Counter()
    over_1024_packs: list[str] = []
    non_pow2_packs: list[str] = []
    misaligned_y_packs: list[dict[str, Any]] = []
    invalid_packs: list[dict[str, str]] = []

    for glb in glb_files:
        rel = glb.relative_to(repo_root).as_posix()
        res = audit_building_glb(glb)
        if not res["valid"]:
            invalid_packs.append({"path": rel, "error": res["error"]})
            continue
        totals["packs_valid"] += 1
        for k in ("bytes", "meshes_checked", "y_aligned", "y_below_ground", "y_above_ground", "off_center_xz",
                  "images_checked", "images_over_1024", "images_over_512", "images_non_pow2"):
            totals[k] += res[k]
        for k, v in res["alpha_modes"].items():
            alpha_totals[k] += v
        for k, v in res["pbr_slots"].items():
            pbr_totals[k] += v
        if res["images_over_1024"] > 0:
            over_1024_packs.append(rel)
        if res["images_non_pow2"] > 0:
            non_pow2_packs.append(rel)
        if res["y_below_ground"] > 0 or res["y_above_ground"] > 0:
            misaligned_y_packs.append({
                "path": rel,
                "y_below_ground": res["y_below_ground"],
                "y_above_ground": res["y_above_ground"],
                "sample": res["bad_meshes_sample"],
            })

    return {
        "schema": 1,
        "task_id": "AG-A10",
        "scope": "read_only_building_alignment_and_texture_audit",
        "y_tolerance_m": Y_TOL_M,
        "center_tolerance_m": CENTER_TOL_M,
        "glb_count": len(glb_files),
        "totals": dict(sorted(totals.items())),
        "alpha_modes": dict(sorted(alpha_totals.items())),
        "pbr_slots": dict(sorted(pbr_totals.items())),
        "over_1024_packs": over_1024_packs,
        "non_pow2_packs_count": len(non_pow2_packs),
        "non_pow2_packs_sample": non_pow2_packs[:30],
        "misaligned_y_packs_count": len(misaligned_y_packs),
        "misaligned_y_packs_sample": misaligned_y_packs[:30],
        "invalid_packs": invalid_packs,
    }


def render_markdown(report: dict[str, Any]) -> str:
    t = report["totals"]
    lines = [
        "# AG-A10 — Building Alignment & Embedded Texture Audit",
        "",
        f"- **GLB packs scanned:** `{t.get('packs_valid', 0)}/{report['glb_count']}` (`invalid={len(report['invalid_packs'])}`)",
        f"- **Total runtime building GLB bytes:** `{t.get('bytes', 0):,}`",
        f"- **Meshes checked:** `{t.get('meshes_checked', 0):,}`",
        f"  - `Y_min` within `0 ± {report['y_tolerance_m']} m`: **`{t.get('y_aligned', 0):,}`**",
        f"  - `Y_min < -{report['y_tolerance_m']} m` (below ground / foundation candidate): **`{t.get('y_below_ground', 0):,}`**",
        f"  - `Y_min > +{report['y_tolerance_m']} m` (floating / raised): **`{t.get('y_above_ground', 0):,}`**",
        f"  - `|center X/Z| > {report['center_tolerance_m']} m`: **`{t.get('off_center_xz', 0):,}`**",
        f"- **Packs with misaligned `Y_min`:** `{report['misaligned_y_packs_count']}`",
        "",
        "## Embedded Textures",
        "",
        f"- **Images checked (PNG/JPEG headers):** `{t.get('images_checked', 0):,}`",
        f"- **Over 1024 px (`cap violation`):** **`{t.get('images_over_1024', 0)}`** (`packs={len(report['over_1024_packs'])}`)",
        f"- **513–1024 px (atlas tier):** `{t.get('images_over_512', 0)}`",
        f"- **Non-power-of-two:** `{t.get('images_non_pow2', 0)}` (`packs={report['non_pow2_packs_count']}`)",
        "",
        "## Materials & PBR Slot Usage",
        "",
        f"- **alphaMode totals:** `{report['alpha_modes']}`",
        f"- **PBR texture slots:** `{report['pbr_slots']}`",
    ]
    if report["over_1024_packs"]:
        lines.extend(["", "## Packs With Images > 1024 px", ""])
        for p in report["over_1024_packs"][:30]:
            lines.append(f"- `{p}`")
    return "\n".join(lines) + "\n"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="AG-A10 building alignment and texture audit")
    parser.add_argument("--repo-root", type=Path, default=Path("."))
    parser.add_argument("--out-dir", type=Path, default=Path("antigravity/audits/AG-A10"))
    args = parser.parse_args(argv)

    repo_root = args.repo_root.resolve()
    out_dir = args.out_dir if args.out_dir.is_absolute() else (repo_root / args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    rep = build_report(repo_root)
    (out_dir / "building_alignment_textures.json").write_text(
        json.dumps(rep, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    (out_dir / "building_alignment_textures.md").write_text(render_markdown(rep), encoding="utf-8")

    t = rep["totals"]
    print(
        f"AG-A10 packs={t.get('packs_valid', 0)}/{rep['glb_count']} "
        f"meshes={t.get('meshes_checked', 0)} y_ok={t.get('y_aligned', 0)} "
        f"y_below={t.get('y_below_ground', 0)} y_above={t.get('y_above_ground', 0)} "
        f"imgs={t.get('images_checked', 0)} over_1024={t.get('images_over_1024', 0)}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
