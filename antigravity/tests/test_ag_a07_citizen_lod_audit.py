#!/usr/bin/env python3
"""Unit tests for AG-A07 citizen LOD & geometry audit."""

from __future__ import annotations

import hashlib
import json
import struct
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import ag_a07_citizen_lod_audit as cla  # noqa: E402


def make_citizen_glb(include_degenerate: bool = False) -> bytes:
    positions = [
        (0.0, 0.0, 0.0),
        (1.0, 0.0, 0.0),
        (0.0, 1.0, 0.0),
    ]
    uvs = [(0.0, 0.0), (1.0, 0.0), (0.0, 1.0)]
    joints = [(0, 1, 0, 0), (0, 1, 0, 0), (0, 1, 0, 0)]
    weights = [(0.5, 0.5, 0.0, 0.0), (1.0, 0.0, 0.0, 0.0), (0.25, 0.75, 0.0, 0.0)]
    indices = [0, 1, 2]
    if include_degenerate:
        indices.extend([0, 0, 1])

    buf = bytearray()
    views = []
    accessors = []

    def push_view(raw: bytes) -> int:
        while len(buf) % 4 != 0:
            buf.append(0)
        offset = len(buf)
        buf.extend(raw)
        idx = len(views)
        views.append({"buffer": 0, "byteOffset": offset, "byteLength": len(raw)})
        return idx

    pos_raw = b"".join(struct.pack("<fff", *p) for p in positions)
    accessors.append({"bufferView": push_view(pos_raw), "componentType": 5126, "count": 3, "type": "VEC3"})
    uv_raw = b"".join(struct.pack("<ff", *u) for u in uvs)
    accessors.append({"bufferView": push_view(uv_raw), "componentType": 5126, "count": 3, "type": "VEC2"})
    j_raw = b"".join(struct.pack("<BBBB", *j) for j in joints)
    accessors.append({"bufferView": push_view(j_raw), "componentType": 5121, "count": 3, "type": "VEC4"})
    w_raw = b"".join(struct.pack("<ffff", *w) for w in weights)
    accessors.append({"bufferView": push_view(w_raw), "componentType": 5126, "count": 3, "type": "VEC4"})
    i_raw = b"".join(struct.pack("<H", x) for x in indices)
    accessors.append({"bufferView": push_view(i_raw), "componentType": 5123, "count": len(indices), "type": "SCALAR"})

    while len(buf) % 4 != 0:
        buf.append(0)

    gltf = {
        "asset": {"version": "2.0"},
        "buffers": [{"byteLength": len(buf)}],
        "bufferViews": views,
        "accessors": accessors,
        "meshes": [{
            "name": "CIT-TEST__R0",
            "primitives": [{
                "mode": 4,
                "attributes": {"POSITION": 0, "TEXCOORD_0": 1, "JOINTS_0": 2, "WEIGHTS_0": 3},
                "indices": 4,
            }],
        }],
    }
    j_bytes = json.dumps(gltf).encode("utf-8")
    j_bytes += b" " * ((4 - (len(j_bytes) % 4)) % 4)
    total = 12 + 8 + len(j_bytes) + 8 + len(buf)
    return (
        struct.pack("<III", cla.GLB_MAGIC, 2, total)
        + struct.pack("<II", len(j_bytes), cla.GLB_CHUNK_JSON) + j_bytes
        + struct.pack("<II", len(buf), cla.GLB_CHUNK_BIN) + bytes(buf)
    )


class TestCitizenLodAudit(unittest.TestCase):
    def test_valid_and_degenerate_geometry(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            glb_ok = root / "assets" / "ok.glb"
            glb_ok.parent.mkdir(parents=True, exist_ok=True)
            data_ok = make_citizen_glb(include_degenerate=False)
            glb_ok.write_bytes(data_ok)

            glb_deg = root / "assets" / "deg.glb"
            data_deg = make_citizen_glb(include_degenerate=True)
            glb_deg.write_bytes(data_deg)

            reg_path = root / "reg.json"
            reg_path.write_text(json.dumps({
                "archetypes": [
                    {
                        "id": "CIT-OK",
                        "stage": "adult",
                        "sex": "female",
                        "species_id": "SPC-1",
                        "lods": {
                            "R0": {
                                "repo_path": "assets/ok.glb",
                                "triangles": 1,
                                "sha256": hashlib.sha256(data_ok).hexdigest(),
                                "visible_mesh": "CIT-TEST__R0",
                            }
                        },
                    },
                    {
                        "id": "CIT-DEG",
                        "stage": "adult",
                        "sex": "male",
                        "species_id": "SPC-1",
                        "lods": {
                            "R0": {
                                "repo_path": "assets/deg.glb",
                                "triangles": 1,  # deliberate mismatch vs 2
                                "sha256": "0" * 64,  # deliberate sha mismatch
                                "visible_mesh": "CIT-TEST__R0",
                            }
                        },
                    },
                ]
            }), encoding="utf-8")

            res = cla.audit_registry(root, "reg.json", "Test")
            self.assertEqual(res["archetype_count"], 2)
            self.assertEqual(res["missing_r2_count"], 2)
            self.assertEqual(res["sha_mismatches_count"], 1)
            self.assertEqual(res["tri_mismatches_count"], 1)
            self.assertEqual(res["geometry_issues"]["degenerate_triangles"], 1)
            self.assertEqual(res["geometry_issues"]["invalid_skin_weights"], 0)
            self.assertEqual(res["geometry_issues"]["primitives_missing_uv"], 0)


if __name__ == "__main__":
    unittest.main()
