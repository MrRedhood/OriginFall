#!/usr/bin/env python3
"""Unit tests for AG-M01 (v2 hardened) data-only pack validator — covers all 7 Dot probes."""

from __future__ import annotations

import math
import sys
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "antigravity/tools"))
import ag_m01_data_pack_validator as dpv  # noqa: E402


def make_pack(
    pack_id: str,
    version: str = "1.0.0",
    kind: str = "biome",
    deps: dict[str, str] | None = None,
    ids: list[str] | None = None,
) -> dict:
    return {
        "schema": 1,
        "pack_id": pack_id,
        "version": version,
        "kind": kind,
        "name": f"Pack {pack_id}",
        "author": "OriginFall Community",
        "license": "CC-BY-4.0",
        "dependencies": deps or {},
        "entries": {
            "biomes": [{"id": eid} for eid in (ids if ids is not None else [f"{pack_id}:meadow"])]
        },
    }


class TestDataPackValidatorHardened(unittest.TestCase):
    def test_valid_pinned_order_and_immutable_rollback(self) -> None:
        loader = dpv.SafePackLoader(base_ids={"core_biome:base"})
        p1 = make_pack("alpine_ext", version="1.2.0", deps={"core_biome": "1.0.0"})
        p2 = make_pack("core_biome", version="1.0.0")
        order = loader.apply_packs([p1, p2])
        self.assertEqual(order, ["core_biome", "alpine_ext"])

        # Mutate caller dict after load — rollback must stay clean and immutable
        p2["entries"]["biomes"].append({"id": "core_biome:base"})
        bad = make_pack("bad_pack")
        bad["entries"]["biomes"][0]["asset_ref"] = "../outside/scene.tscn"
        with self.assertRaises(ValueError):
            loader.apply_packs([bad])
        self.assertEqual(loader.active_order, ["core_biome", "alpine_ext"])
        self.assertTrue(loader.rollback())
        self.assertEqual(loader.active_order, [])

    def test_rejects_all_seven_dot_probes(self) -> None:
        # 1. Arbitrary/unsafe paths & unknown keys
        p_path = make_pack("path_pack")
        p_path["entries"]["biomes"][0]["asset_ref"] = "https://evil.example/a.gd?x=1"
        with self.assertRaises(ValueError):
            dpv.validate_pack_manifest(p_path)
        p_extra = make_pack("extra_pack")
        p_extra["unknown"] = math.nan
        with self.assertRaises(ValueError):
            dpv.validate_pack_manifest(p_extra)

        # 2. Bool schema & trailing newline
        p_bool = make_pack("bool_pack")
        p_bool["schema"] = True
        with self.assertRaises(ValueError):
            dpv.validate_pack_manifest(p_bool)
        p_nl = make_pack("nl_pack\n")
        with self.assertRaises(ValueError):
            dpv.validate_pack_manifest(p_nl)

        # 3. Empty suffix & bidi char in entry ID
        with self.assertRaises(ValueError):
            dpv.validate_pack_manifest(make_pack("bidi_pack", ids=["bidi_pack:"]))
        with self.assertRaises(ValueError):
            dpv.validate_pack_manifest(make_pack("bidi_pack", ids=["bidi_pack:a\u202eb"]))

        # 4. Version pin mismatch
        with self.assertRaises(ValueError):
            dpv.resolve_load_order([
                make_pack("dep_a", version="1.0.0", deps={"dep_b": "2.0.0"}),
                make_pack("dep_b", version="1.0.0"),
            ])

        # 5. Bounds: >16 packs and >256 entries
        with self.assertRaises(ValueError):
            dpv.resolve_load_order([make_pack(f"pack_{i:02d}") for i in range(17)])
        with self.assertRaises(ValueError):
            dpv.validate_pack_manifest(make_pack("big_pack", ids=[f"big_pack:e_{i}" for i in range(257)]))

        # 6. Forged pre-validated summary passed directly to resolve_load_order
        with self.assertRaises(ValueError):
            dpv.resolve_load_order([{"pack_id": "../bad", "entry_ids": ["wrong:ns"]}])


if __name__ == "__main__":
    unittest.main()
