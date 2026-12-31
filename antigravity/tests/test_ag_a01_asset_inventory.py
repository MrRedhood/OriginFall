#!/usr/bin/env python3
"""Unit tests for AG-A01 exact asset inventory checker (including negative cases)."""

from __future__ import annotations

import json
import struct
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import ag_a01_asset_inventory as inv  # noqa: E402


def make_valid_glb(gltf_obj: dict, bin_payload: bytes = b"\x00\x00\x00\x00") -> bytes:
    json_bytes = json.dumps(gltf_obj).encode("utf-8")
    pad = (4 - (len(json_bytes) % 4)) % 4
    json_bytes += b" " * pad
    bin_pad = (4 - (len(bin_payload) % 4)) % 4
    bin_bytes = bin_payload + (b"\x00" * bin_pad)
    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_bytes)
    header = struct.pack("<III", inv.GLB_MAGIC, 2, total_len)
    chunk0 = struct.pack("<II", len(json_bytes), inv.GLB_CHUNK_JSON) + json_bytes
    chunk1 = struct.pack("<II", len(bin_bytes), inv.GLB_CHUNK_BIN) + bin_bytes
    return header + chunk0 + chunk1


def write_json(path: Path, data: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, indent=2), encoding="utf-8")


def build_minimal_repo(root: Path) -> None:
    glb = make_valid_glb({
        "asset": {"version": "2.0"},
        "meshes": [{"primitives": [{"attributes": {"POSITION": 0}}]}],
        "materials": [{}],
        "textures": [{}],
        "images": [{"bufferView": 0, "mimeType": "image/png"}],
        "nodes": [{}],
    })
    (root / "assets" / "runtime" / "buildings").mkdir(parents=True, exist_ok=True)
    (root / "assets" / "runtime" / "buildings" / "Test_001.glb").write_bytes(glb)

    write_json(
        root / "world_generation" / "game" / "data" / "asset_connections.json",
        {
            "schema": 1,
            "primary_count": 1,
            "age_variant_count": 1,
            "rows": {
                "BLD-000001": [[], -1, ""],
                "JUV-FAU-000001": [[], -1, ""],
            },
        },
    )
    write_json(
        root / "world_generation" / "game" / "data" / "asset_profiles" / "index.json",
        {
            "schema": 1,
            "primary_count": 1,
            "age_variant_count": 1,
            "counts": {"BLD_0": 1, "JUV": 1},
        },
    )
    write_json(
        root / "world_generation" / "game" / "data" / "asset_profiles" / "BLD_0.json",
        {
            "schema": 1,
            "records": {
                "BLD-000001": {"name": "Test Hut", "source": "assets/runtime/buildings/Test_001.glb"},
            },
        },
    )
    write_json(
        root / "world_generation" / "game" / "data" / "asset_profiles" / "JUV.json",
        {
            "schema": 1,
            "records": {
                "JUV-FAU-000001": {"name": "Test Calf", "source": "assets/runtime/buildings/Test_001.glb"},
            },
        },
    )
    write_json(
        root / "world_generation" / "game" / "data" / "asset_profiles" / "search_index.json",
        {
            "schema": 1,
            "rows": [
                ["BLD-000001", "Test Hut"],
                ["JUV-FAU-000001", "Test Calf"],
            ],
        },
    )


class TestAssetInventory(unittest.TestCase):
    def test_valid_minimal_repo_passes(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            build_minimal_repo(root)
            report = inv.build_inventory_report(root, hash_glbs=True)
            self.assertEqual(report["status"], "pass")
            self.assertEqual(report["error_count"], 0)
            self.assertEqual(report["registry"]["reconciliation"]["actual_primary_count"], 1)
            self.assertEqual(report["registry"]["reconciliation"]["actual_juvenile_count"], 1)
            self.assertEqual(report["runtime_glb_audit"]["valid_count"], 1)
            self.assertEqual(report["runtime_glb_audit"]["totals"]["meshes"], 1)
            self.assertEqual(report["directories"]["runtime"]["duplicates"], [])

    def test_detects_corrupt_glb_and_duplicate_glb(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            build_minimal_repo(root)
            src = root / "assets" / "runtime" / "buildings" / "Test_001.glb"
            (root / "assets" / "runtime" / "buildings" / "Test_001_copy.glb").write_bytes(src.read_bytes())
            (root / "assets" / "runtime" / "buildings" / "Broken.glb").write_bytes(b"NOT_A_GLB_HEADER")

            report = inv.build_inventory_report(root, hash_glbs=True)
            self.assertEqual(report["status"], "issues_found")
            self.assertEqual(len(report["runtime_glb_audit"]["invalid"]), 1)
            self.assertEqual(len(report["directories"]["runtime"]["duplicates"]), 1)

    def test_detects_duplicate_id_and_missing_source_ref(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            build_minimal_repo(root)
            write_json(
                root / "world_generation" / "game" / "data" / "asset_profiles" / "JUV.json",
                {
                    "schema": 1,
                    "records": {
                        "BLD-000001": {"name": "Dup", "source": "assets/runtime/missing.glb"},
                        "JUV-FAU-000001": {"name": "Test Calf", "source": "assets/runtime/missing_calf.glb"},
                    },
                },
            )
            report = inv.build_inventory_report(root, hash_glbs=False)
            kinds = {i["kind"] for i in report["registry"]["issues"]}
            self.assertIn("duplicate_profile_id", kinds)
            self.assertIn("missing_source_ref", kinds)
            self.assertIn("shard_count_mismatch", kinds)

    def test_detects_connection_vs_profile_mismatch(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            build_minimal_repo(root)
            write_json(
                root / "world_generation" / "game" / "data" / "asset_connections.json",
                {
                    "schema": 1,
                    "primary_count": 2,
                    "age_variant_count": 1,
                    "rows": {
                        "BLD-000001": [[], -1, ""],
                        "BLD-999999": [[], -1, ""],
                        "JUV-FAU-000001": [[], -1, ""],
                    },
                },
            )
            report = inv.build_inventory_report(root, hash_glbs=False)
            self.assertEqual(report["registry"]["reconciliation"]["in_connections_not_profiles"], ["BLD-999999"])
            kinds = {i["kind"] for i in report["registry"]["issues"]}
            self.assertIn("connections_only_ids", kinds)

    def test_parse_glb_rejects_bad_length(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            p = Path(tmp) / "bad_len.glb"
            p.write_bytes(make_valid_glb({"asset": {"version": "2.0"}}) + b"\x00\x00")
            res = inv.parse_glb_header(p)
            self.assertFalse(res["valid"])
            self.assertIn("declared length", res["error"])

    def test_markdown_summary_renders(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            build_minimal_repo(root)
            report = inv.build_inventory_report(root, hash_glbs=False)
            md = inv.render_markdown_summary(report)
            self.assertIn("# AG-A01", md)
            self.assertIn("`pass`", md)


if __name__ == "__main__":
    unittest.main()
