#!/usr/bin/env python3
"""Unit tests for AG-M01 data-only pack validator & transactional loader."""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "antigravity/tools"))
import ag_m01_data_pack_validator as dpv  # noqa: E402


def make_pack(pack_id: str, kind: str = "biome", deps: list[str] | None = None, ids: list[str] | None = None) -> dict:
    return {
        "schema": 1,
        "pack_id": pack_id,
        "version": "1.0.0",
        "kind": kind,
        "name": f"Pack {pack_id}",
        "author": "OriginFall Community",
        "license": "CC-BY-4.0",
        "dependencies": deps or [],
        "entries": {
            "biomes": [{"id": eid} for eid in (ids if ids is not None else [f"{pack_id}:meadow"])]
        },
    }


class TestDataPackValidator(unittest.TestCase):
    def test_valid_dependency_order_and_rollback(self) -> None:
        loader = dpv.SafePackLoader(base_ids={"BLD-000001"})
        order = loader.apply_packs([make_pack("alpine_ext", deps=["core_biome"]), make_pack("core_biome")])
        self.assertEqual(order, ["core_biome", "alpine_ext"])

        # Bad update must fail WITHOUT mutating active state
        bad = make_pack("bad_pack")
        bad["entries"]["biomes"].append({"id": "bad_pack:evil", "script": "res://evil.gd"})
        with self.assertRaises(ValueError):
            loader.apply_packs([bad])
        self.assertEqual(loader.active_order, ["core_biome", "alpine_ext"])

        self.assertTrue(loader.rollback())
        self.assertEqual(loader.active_order, [])
        self.assertFalse(loader.rollback())

    def test_rejects_executable_payloads_cycles_missing_deps_and_collisions(self) -> None:
        # Executable extension
        bad_ext = make_pack("exec_pack")
        bad_ext["entries"]["biomes"][0]["asset"] = "mods/hook.gd"
        with self.assertRaises(ValueError):
            dpv.validate_pack_manifest(bad_ext)

        # Un-namespaced ID
        bad_ns = make_pack("ns_pack", ids=["BLD-000001"])
        with self.assertRaises(ValueError):
            dpv.validate_pack_manifest(bad_ns)

        # Missing dependency
        with self.assertRaises(KeyError):
            dpv.resolve_load_order([dpv.validate_pack_manifest(make_pack("solo_ext", deps=["missing_base"]))])

        # Circular dependency
        p_a = dpv.validate_pack_manifest(make_pack("pack_a", deps=["pack_b"]))
        p_b = dpv.validate_pack_manifest(make_pack("pack_b", deps=["pack_a"]))
        with self.assertRaises(ValueError):
            dpv.resolve_load_order([p_a, p_b])

        # Collision with base catalog
        p_base = dpv.validate_pack_manifest(make_pack("pack_c", ids=["pack_c:hut"]))
        with self.assertRaises(ValueError):
            dpv.resolve_load_order([p_base], base_ids={"pack_c:hut"})


if __name__ == "__main__":
    unittest.main()
