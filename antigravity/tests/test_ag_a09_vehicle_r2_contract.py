#!/usr/bin/env python3
"""Exact canonical cohort and adversarial append-only verification tests."""
from __future__ import annotations

import copy
import json
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "antigravity/tools"))
import ag_a09_vehicle_r2_contract as c  # noqa: E402

MANIFEST = ROOT / "antigravity/modules/AG-A09/vehicle_r2_cohort1_manifest.json"
RECEIPT = ROOT / "antigravity/modules/AG-A09/vehicle_r2_cohort1_receipt.json"


class TestVehicleCohortContract(unittest.TestCase):
    def setUp(self):
        self.work = tempfile.TemporaryDirectory()
        self.addCleanup(self.work.cleanup)
        self.tmp = Path(self.work.name)
        self.source = ROOT / c.COHORT_PACKS[0]

    def make_alias(self, aid="VEH-000003"):
        glb = c.GLB(self.source)
        r1 = glb.mesh_node_id(aid + "_R1")
        n2 = glb.append_lod_node(r1, aid + "_R2", copy.deepcopy(glb.mesh_primitives(r1)))
        return glb, n2

    def test_exact_current_cohort_and_no_live_promotion(self):
        actual = c.read_contract(ROOT, MANIFEST)
        self.assertEqual(len(actual["rows"]), 3)
        self.assertEqual(len(actual["active_ids"]), 11)
        self.assertEqual(len(actual["future_ids"]), 19)
        self.assertEqual(actual["live_ids"], {"VEH-000002", "VEH-000004"})
        self.assertTrue(actual["live_ids"] <= actual["active_ids"])
        self.assertFalse(actual["future_ids"] & actual["active_ids"])
        for row in actual["rows"]:
            self.assertEqual(c.sha(row["source"]), row["manifest"]["source_sha256"])
            self.assertFalse(c.GLB(row["source"]).doc.get("skins"))
            self.assertFalse(c.GLB(row["source"]).doc.get("animations"))

    def test_checked_receipt_pins_all_roles_and_future_artifacts(self):
        actual = c.read_contract(ROOT, MANIFEST)
        receipt = json.loads(RECEIPT.read_text())
        self.assertEqual(receipt["manifest_sha256"], actual["manifest_sha256"])
        # Keep the actual historical complete-file pins, and separately
        # authenticate the entire current three-pack vehicle scope. Do not
        # rewrite a receipt to claim later flora work had been generated here.
        for field, expected in c.HISTORICAL_RECEIPT_PINS.items():
            self.assertEqual(receipt[field], expected)
        self.assertEqual(actual["vehicle_cohort_scope_sha256"], c.VEHICLE_COHORT_SCOPE_SHA256)
        packs = {p["pack_rel_path"]: p for p in receipt["packs"]}
        self.assertEqual(set(packs), set(c.COHORT_PACKS))
        for row in actual["rows"]:
            p = packs[row["manifest"]["pack_rel_path"]]
            self.assertEqual((p["source_sha256"], p["source_bytes"]),
                             (row["overlay"]["source_sha256"], row["overlay"]["source_bytes"]))
            self.assertEqual((p["approved_v1_sha256"], p["approved_v1_bytes"]),
                             (row["overlay"]["derivative_sha256"], row["overlay"]["bytes"]))
            approved = {m["id"]: m["triangles"] for m in row["overlay"]["models"]}
            preserved = {m["id"]: m["r2_triangles"] for m in p["models"]
                         if m["disposition"] != "future_reference_derivative"}
            self.assertEqual(preserved, approved)
        self.assertEqual(receipt["approved_v1_roles_preserved"], 11)
        self.assertEqual(receipt["new_future_roles"], 19)
        self.assertEqual(receipt["exact_under_cap_copies"], 5)
        self.assertEqual(receipt["canonical_decimations"], 14)
        self.assertEqual(receipt["active_roster_or_runtime_changes"], 0)
        self.assertEqual(receipt["future_r2_triangle_total"], 3627)
        self.assertEqual(receipt["future_r2_triangle_max"], 199)
        models = [m for p in receipt["packs"] for m in p["models"]]
        self.assertEqual(len(models), 30)
        self.assertTrue(all(not m["runtime_promoted"] and m["static"] and m["r2_triangles"] <= 200 for m in models))
        self.assertEqual({m["id"] for m in models if m["disposition"] == "future_reference_derivative"}, actual["future_ids"])

    def test_scope_accepts_unrelated_flora_but_rejects_vehicle_drift(self):
        plan, overlay, core = (c.load(ROOT / p) for p in (c.PLAN, c.OVERLAY, c.CORE))
        expected = c.vehicle_cohort_scope_sha256(plan, overlay, core)
        self.assertEqual(expected, c.VEHICLE_COHORT_SCOPE_SHA256)
        # An independent flora row should not invalidate a vehicle receipt.
        plan_other = copy.deepcopy(plan)
        plan_other["lods"].append({"path": "assets/runtime/flora/Unrelated.glb"})
        overlay_other = copy.deepcopy(overlay)
        overlay_other["packs"].append({"repository_path": "assets/runtime/flora/Unrelated.glb"})
        core_other = copy.deepcopy(core)
        core_other["packs"].append({"repository_path": "assets/runtime/flora/Unrelated.glb"})
        self.assertEqual(c.vehicle_cohort_scope_sha256(plan_other, overlay_other, core_other), expected)
        # No meaningful vehicle field may drift even if the changed row still
        # has a valid-looking source hash, ID, budget and complete geometry.
        p = c.COHORT_PACKS[0]
        plan_changed = copy.deepcopy(plan)
        next(r for r in plan_changed["lods"] if r["path"] == p)["budget"] -= 1
        self.assertNotEqual(c.vehicle_cohort_scope_sha256(plan_changed, overlay, core), expected)
        overlay_changed = copy.deepcopy(overlay)
        next(r for r in overlay_changed["packs"] if r["repository_path"] == p)["models"][0]["triangles"] -= 1
        self.assertNotEqual(c.vehicle_cohort_scope_sha256(plan, overlay_changed, core), expected)
        core_changed = copy.deepcopy(core)
        next(r for r in core_changed["vehicles"] if r["repository_path"] == p)["name"] += " changed"
        self.assertNotEqual(c.vehicle_cohort_scope_sha256(plan, overlay, core_changed), expected)
        # Duplicate records must be rejected, not silently overwritten.
        plan_dup = copy.deepcopy(plan)
        plan_dup["lods"].append(copy.deepcopy(next(r for r in plan["lods"] if r["path"] == p)))
        with self.assertRaisesRegex(ValueError, "Missing/duplicate cohort"):
            c.vehicle_cohort_scope_sha256(plan_dup, overlay, core)

    def test_exact_under_cap_copy_preserves_all_original_bytes(self):
        before = c.GLB(self.source)
        glb, n2 = self.make_alias()
        out = self.tmp / "copy.glb"
        glb.save(out)
        final = c.GLB(out)
        proof = c.verify_prefix(before, final, {"VEH-000003"})
        self.assertEqual(proof["preserved_mesh_nodes"], 50)
        self.assertEqual(proof["preserved_condition_nodes"], 30)
        self.assertEqual(proof["appended_nodes"], 1)
        self.assertEqual(final.bin, before.bin)
        m = c.verify_role(final, "VEH-000003")
        self.assertEqual((m["r1_triangles"], m["r2_triangles"]), (168, 168))
        self.assertEqual(m["ground_contact_drift_m"], 0)
        self.assertEqual(final.mesh_primitives(final.mesh_node_id("VEH-000003_R1")), final.mesh_primitives(n2))

    def test_changed_original_condition_node_rejected(self):
        glb, _ = self.make_alias()
        condition = glb.mesh_node_id("VEH-000001_damaged")
        glb.doc["nodes"][condition]["translation"] = [1, 0, 0]
        with self.assertRaisesRegex(ValueError, "Original nodes records changed"):
            c.verify_prefix(c.GLB(self.source), glb, {"VEH-000003"})

    def test_changed_original_binary_or_material_rejected(self):
        glb, _ = self.make_alias()
        glb.bin[0] ^= 1
        with self.assertRaisesRegex(ValueError, "Original logical binary prefix changed"):
            c.verify_prefix(c.GLB(self.source), glb, {"VEH-000003"})
        glb, _ = self.make_alias()
        glb.doc["materials"][0]["name"] = "ChangedMaterial"
        with self.assertRaisesRegex(ValueError, "Original materials changed"):
            c.verify_prefix(c.GLB(self.source), glb, {"VEH-000003"})

    def test_unreachable_unexpected_node_or_scene_changes_rejected(self):
        glb, _ = self.make_alias()
        glb.doc["scenes"][0]["nodes"].pop()
        with self.assertRaisesRegex(ValueError, "Unreachable appended R2"):
            c.verify_prefix(c.GLB(self.source), glb, {"VEH-000003"})
        glb, _ = self.make_alias()
        with self.assertRaisesRegex(ValueError, "Unexpected appended vehicle nodes"):
            c.verify_prefix(c.GLB(self.source), glb, {"VEH-000007"})

    def test_invalid_far_pivot_uv_material_and_over_budget_rejected(self):
        glb, n2 = self.make_alias()
        glb.doc["nodes"][n2]["translation"] = [0, 1, 0]
        with self.assertRaisesRegex(ValueError, "pivot/transform"):
            c.verify_role(glb, "VEH-000003")
        glb, n2 = self.make_alias()
        del glb.mesh_primitives(n2)[0]["attributes"]["TEXCOORD_0"]
        with self.assertRaisesRegex(ValueError, "primary UV"):
            c.verify_role(glb, "VEH-000003")
        glb, n2 = self.make_alias()
        glb.mesh_primitives(n2)[0]["material"] = 99
        with self.assertRaisesRegex(ValueError, "material or UV"):
            c.verify_role(glb, "VEH-000003")
        glb, _ = self.make_alias("VEH-000001")
        with self.assertRaisesRegex(ValueError, "triangle/UV/skin"):
            c.verify_role(glb, "VEH-000001")

    def test_bad_manifest_pins_duplicate_or_nonmissing_target_rejected(self):
        original = json.loads(MANIFEST.read_text())
        for mutate in (
            lambda m: m["packs"][0].update(source_sha256="0"*64),
            lambda m: m["packs"][0]["targets"][0].update(action="decimate_r2"),
            lambda m: m["packs"][0]["targets"][0].update(id=m["packs"][0]["targets"][1]["id"]),
        ):
            raw = copy.deepcopy(original)
            mutate(raw)
            fake = self.tmp / "bad-manifest.json"
            fake.write_text(json.dumps(raw))
            with self.assertRaises(ValueError):
                c.read_contract(ROOT, fake)

    def test_missing_corrupt_approved_derivative_cannot_be_reused(self):
        contract = c.read_contract(ROOT, MANIFEST)
        row = contract["rows"][0]
        with self.assertRaisesRegex(ValueError, "hash/size mismatch"):
            c.approved_path(self.tmp, row)
        p = self.tmp / row["overlay"]["derivative_path"]
        p.parent.mkdir(parents=True)
        p.write_bytes(b"wrong")
        with self.assertRaisesRegex(ValueError, "hash/size mismatch"):
            c.approved_path(self.tmp, row)

    def test_path_escape_rejected(self):
        with self.assertRaises(ValueError):
            c.safe_path(ROOT, "assets/runtime/vehicles/../../outside.glb", ("assets", "runtime", "vehicles"))
        with self.assertRaises(ValueError):
            c.safe_path(ROOT, "/tmp/outside.glb", ("assets", "runtime", "vehicles"))


if __name__ == "__main__":
    unittest.main()
