#!/usr/bin/env python3
"""Unit tests for AG-A10 building alignment & texture audit."""

from __future__ import annotations

import json
import struct
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import ag_a10_building_alignment_textures as bat  # noqa: E402


def make_fake_png(w: int, h: int) -> bytes:
    return b"\x89PNG\r\n\x1a\n" + struct.pack(">I", 13) + b"IHDR" + struct.pack(">II", w, h) + b"\x08\x02\x00\x00\x00"


def make_bldg_glb(ymin: float, cx: float, img_w: int, img_h: int) -> bytes:
    png = make_fake_png(img_w, img_h)
    pad = (4 - (len(png) % 4)) % 4
    bin_bytes = png + b"\x00" * pad
    gltf = {
        "asset": {"version": "2.0"},
        "buffers": [{"byteLength": len(bin_bytes)}],
        "bufferViews": [{"buffer": 0, "byteOffset": 0, "byteLength": len(png)}],
        "accessors": [
            {"count": 3, "componentType": 5126, "type": "VEC3",
             "min": [cx - 1.0, ymin, -1.0], "max": [cx + 1.0, ymin + 3.0, 1.0]}
        ],
        "meshes": [{"name": "BLD-TEST_R0", "primitives": [{"mode": 4, "attributes": {"POSITION": 0}}]}],
        "images": [{"bufferView": 0, "mimeType": "image/png"}],
        "materials": [{"alphaMode": "OPAQUE", "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}}}],
    }
    j_bytes = json.dumps(gltf).encode("utf-8")
    j_bytes += b" " * ((4 - (len(j_bytes) % 4)) % 4)
    total = 12 + 8 + len(j_bytes) + 8 + len(bin_bytes)
    return (
        struct.pack("<III", bat.GLB_MAGIC, 2, total)
        + struct.pack("<II", len(j_bytes), bat.GLB_CHUNK_JSON) + j_bytes
        + struct.pack("<II", len(bin_bytes), bat.GLB_CHUNK_BIN) + bin_bytes
    )


class TestBuildingAlignmentTextures(unittest.TestCase):
    def test_detects_alignment_and_oversized_png(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            bdir = root / "assets/runtime/buildings"
            bdir.mkdir(parents=True, exist_ok=True)
            (bdir / "Aligned.glb").write_bytes(make_bldg_glb(0.0, 0.0, 512, 512))
            (bdir / "Bad.glb").write_bytes(make_bldg_glb(-0.25, 2.0, 2048, 1000))

            rep = bat.build_report(root)
            t = rep["totals"]
            self.assertEqual(t["packs_valid"], 2)
            self.assertEqual(t["y_aligned"], 1)
            self.assertEqual(t["y_below_ground"], 1)
            self.assertEqual(t["off_center_xz"], 1)
            self.assertEqual(t["images_over_1024"], 1)
            self.assertEqual(t["images_non_pow2"], 1)
            self.assertEqual(rep["alpha_modes"], {"OPAQUE": 2})


if __name__ == "__main__":
    unittest.main()
