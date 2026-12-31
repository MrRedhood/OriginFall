#!/usr/bin/env python3
"""Unit tests for AG-A09 vehicle geometry audit."""

from __future__ import annotations

import json
import struct
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import ag_a09_vehicle_geometry_audit as va  # noqa: E402


def make_veh_glb(mesh_specs: list[tuple[str, int]]) -> bytes:
    accessors = []
    meshes = []
    for name, tris in mesh_specs:
        acc_idx = len(accessors)
        accessors.append({"count": tris * 3, "componentType": 5126, "type": "VEC3"})
        meshes.append({"name": name, "primitives": [{"mode": 4, "attributes": {"POSITION": acc_idx}}]})
    gltf = {
        "asset": {"version": "2.0"},
        "accessors": accessors,
        "meshes": meshes,
        "materials": [{}],
        "textures": [{}],
    }
    j_bytes = json.dumps(gltf).encode("utf-8")
    j_bytes += b" " * ((4 - (len(j_bytes) % 4)) % 4)
    total = 12 + 8 + len(j_bytes)
    return struct.pack("<III", va.GLB_MAGIC, 2, total) + struct.pack("<II", len(j_bytes), va.GLB_CHUNK_JSON) + j_bytes


class TestVehicleGeometryAudit(unittest.TestCase):
    def test_detects_missing_r2_and_over_budget_r2(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            vdir = root / "assets/runtime/vehicles"
            vdir.mkdir(parents=True, exist_ok=True)
            (vdir / "Vehicles_Test_001.glb").write_bytes(make_veh_glb([
                ("VEH-000001_R0", 900),
                ("VEH-000001_R1", 400),
                ("VEH-000002_R0", 800),
                ("VEH-000002_R1", 300),
                ("VEH-000002_R2", 250),  # over 200 budget
            ]))
            prof = root / "world_generation/game/data/asset_profiles/VEH.json"
            prof.parent.mkdir(parents=True, exist_ok=True)
            prof.write_text(json.dumps({"records": {"VEH-000001": {}, "VEH-000002": {}}}), encoding="utf-8")

            rep = va.build_report(root)
            self.assertEqual(rep["registered_veh_count"], 2)
            self.assertEqual(rep["missing_r2_count"], 1)
            self.assertEqual(rep["missing_r2_ids"], ["VEH-000001"])
            self.assertEqual(rep["r2_over_budget_count"], 1)
            self.assertEqual(rep["max_materials_per_static_pack"], 1)


if __name__ == "__main__":
    unittest.main()
