#!/usr/bin/env python3
from __future__ import annotations
import json
import sys
import tempfile
import unittest
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
from ag_runtime_evidence import EvidenceError, RuntimeEvidence
from runtime_evidence_fixture import make_runtime, write_json, digest, encode


class RuntimeEvidenceTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        self.ledger, self.report = make_runtime(self.root)

    def tearDown(self):
        self.tmp.cleanup()

    def test_exact_runtime_artifact_and_distinct_import_lanes(self):
        ev = RuntimeEvidence(self.root, self.report, require_full=True)
        self.assertTrue(ev.metadata["full_report_verified"])
        self.assertFalse(ev.metadata["fresh_runtime_execution_proven_by_audit"])
        self.assertEqual(ev.gameplay_only_building_ids, ["BLD-930001"])
        self.assertEqual(ev.resource_provenance("cast_bronze"), "finite_import_only_no_domestic_producer")
        self.assertEqual(ev.resource_provenance("wheat_flour"), "finite_opening_stock_only")
        summary = ev.material_summary()
        self.assertEqual(summary["construction_stage_missing_plan_counts"], {"playable": 0, "reference_only": 1})
        self.assertEqual(summary["finite_external_requirements"]["cast_bronze"]["stage_total_one_each"], 5)
        self.assertEqual(summary["finite_external_requirements"]["cast_bronze"]["single_offer_remaining_after_one_each"], 7)
        self.assertEqual(summary["finite_external_requirements"]["electric_motor"]["stage_total_one_each"], 0)
        self.assertEqual(summary["finite_external_requirements"]["electric_motor"]["commissioning_total_one_each"], 1)

    def test_manifest_only_does_not_claim_material_sources(self):
        ev = RuntimeEvidence(self.root)
        self.assertEqual(ev.status("buildings", "BLD-000928"), "playable")
        self.assertIsNone(ev.material_summary())
        self.assertEqual(ev.resource_provenance("cast_bronze"), "unverified_without_matching_full_report")
        self.assertFalse(ev.metadata["full_report_verified"])
        with self.assertRaisesRegex(EvidenceError, "full runtime report is required"):
            RuntimeEvidence(self.root, require_full=True)

    def test_raw_full_report_digest_mismatch(self):
        self.report.write_bytes(self.report.read_bytes() + b" ")
        with self.assertRaisesRegex(EvidenceError, "Full runtime report digest mismatch"):
            RuntimeEvidence(self.root, self.report)

    def test_domain_digest_mismatch_even_if_full_sha_is_updated(self):
        full = json.loads(self.report.read_bytes())
        full["resources"]["cast_bronze"]["finite_external_trade"][0]["finite_initial_units"] = 999
        self.report.write_bytes(encode(full) + b"\n")
        manifest = json.loads(self.ledger.read_bytes())
        manifest["full_report_sha256"] = digest(self.report.read_bytes())
        write_json(self.ledger, manifest)
        with self.assertRaisesRegex(EvidenceError, "per-domain digest mismatch"):
            RuntimeEvidence(self.root, self.report)

    def test_contradictory_full_status_rejected_even_if_both_digests_rewritten(self):
        full = json.loads(self.report.read_bytes())
        full["buildings"]["BLD-000928"]["effects"] = []
        self.report.write_bytes(encode(full) + b"\n")
        manifest = json.loads(self.ledger.read_bytes())
        manifest["full_report_sha256"] = digest(self.report.read_bytes())
        manifest["domains"]["buildings"]["evidence_sha256"] = digest(encode(full["buildings"]))
        write_json(self.ledger, manifest)
        with self.assertRaisesRegex(EvidenceError, "Missing or invented building effect"):
            RuntimeEvidence(self.root, self.report)

    def test_stale_catalog_id_detected(self):
        path = self.root / "world_generation/data/production_catalog.json"
        data = json.loads(path.read_bytes())
        data["resources"]["new_stock"] = {}
        write_json(path, data)
        with self.assertRaisesRegex(EvidenceError, "Stale runtime resources IDs"):
            RuntimeEvidence(self.root)

    def test_overlapping_ledger_ids_detected(self):
        manifest = json.loads(self.ledger.read_bytes())
        manifest["domains"]["buildings"]["reference_only_ids"].append("BLD-000928")
        manifest["domains"]["buildings"]["reference_only_ids"].sort()
        manifest["counts"]["buildings"]["reference_only"] += 1
        write_json(self.ledger, manifest)
        with self.assertRaisesRegex(EvidenceError, "Overlapping buildings classifications"):
            RuntimeEvidence(self.root)

    def test_source_fingerprint_detects_same_id_semantic_drift(self):
        a = RuntimeEvidence(self.root, self.report)
        path = self.root / "world_generation/game/scripts/city_playability.gd"
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text("# changed semantics, same ID set\n", encoding="utf-8")
        b = RuntimeEvidence(self.root, self.report)
        self.assertNotEqual(a.metadata["runtime_source_fingerprint"], b.metadata["runtime_source_fingerprint"])
        self.assertFalse(b.metadata["fresh_runtime_execution_proven_by_audit"])

    def test_duplicate_manifest_json_key_rejected(self):
        self.ledger.write_text('{"schema":1,"schema":1}', encoding="utf-8")
        with self.assertRaisesRegex(EvidenceError, "Duplicate JSON key"):
            RuntimeEvidence(self.root)

    def test_missing_ledger_is_explicit_error(self):
        self.ledger.unlink()
        with self.assertRaisesRegex(EvidenceError, "Cannot verify city_playability_manifest.json"):
            RuntimeEvidence(self.root)


if __name__ == "__main__":
    unittest.main()
