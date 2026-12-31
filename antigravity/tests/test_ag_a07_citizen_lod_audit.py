#!/usr/bin/env python3
"""Focused synthetic binary fixtures; real generation is verified separately."""
from __future__ import annotations

import contextlib
import hashlib
import io
import json
import struct
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import ag_a07_citizen_lod_audit as cla  # noqa: E402


def make_citizen_glb(
    *, include_degenerate=False, normalized_weights=False, bad_weights=False,
    missing_skin=False, rigid_only=False, repeated=False, rigid_accessory=False,
    repeated_node=False, missing_uv=False, invalid_index=False, triangles=1,
    tiny=False,
) -> bytes:
    """Valid embedded-buffer GLB nodes/skins, with deliberate one-axis changes."""
    scale = 0.0005 if tiny else 1.0  # cross²=6.25e-14: small but nondegenerate.
    positions = [(0.0, 0.0, 0.0), (scale, 0.0, 0.0), (0.0, scale, 0.0)]
    uvs = [(0.0, 0.0), (1.0, 0.0), (0.0, 1.0)]
    joints = [(0, 1, 0, 0)] * 3
    if normalized_weights:
        weights = [(128, 127 if not bad_weights else 16, 0, 0)] * 3
    else:
        weights = [(0.5, 0.5 if not bad_weights else 0.1, 0.0, 0.0)] * 3
    indices = [0, 1, 4 if invalid_index else 2] * triangles
    if include_degenerate:
        indices.extend([0, 0, 1])

    buf = bytearray()
    views, accessors = [], []

    def push(raw: bytes, component: int, kind: str, count: int, *, normalized=False):
        while len(buf) % 4:
            buf.append(0)
        offset = len(buf)
        buf.extend(raw)
        views.append({"buffer": 0, "byteOffset": offset, "byteLength": len(raw)})
        a = {"bufferView": len(views)-1, "componentType": component, "count": count, "type": kind}
        if normalized:
            a["normalized"] = True
        accessors.append(a)
        return len(accessors)-1

    pos = push(b"".join(struct.pack("<fff", *x) for x in positions), 5126, "VEC3", 3)
    uv = push(b"".join(struct.pack("<ff", *x) for x in uvs), 5126, "VEC2", 3)
    joint = push(b"".join(struct.pack("<BBBB", *x) for x in joints), 5121, "VEC4", 3)
    weight = push(
        b"".join(struct.pack("<BBBB" if normalized_weights else "<ffff", *x) for x in weights),
        5121 if normalized_weights else 5126, "VEC4", 3, normalized=normalized_weights,
    )
    index = push(b"".join(struct.pack("<H", x) for x in indices), 5123, "SCALAR", len(indices))
    while len(buf) % 4:
        buf.append(0)
    attrs = {"POSITION": pos}
    if not missing_uv:
        attrs["TEXCOORD_0"] = uv
    if not rigid_only:
        attrs["JOINTS_0"] = joint
        if not missing_skin:
            attrs["WEIGHTS_0"] = weight
    meshes = [{"name": "MeshBody", "primitives": [{"mode": 4, "attributes": attrs, "indices": index}]}]
    nodes = [{"name": "Actor", "children": [1, 3]}, {"name": "Joint0", "children": [2]}, {"name": "Joint1"},
             {"name": "Visible", "mesh": 0}]
    if not rigid_only:
        nodes[3]["skin"] = 0
    if repeated:
        nodes.append({"name": "Nested", "children": [5]})
        nodes.append({"name": "RepeatedMesh", "mesh": 0, "skin": 0})
        nodes[0]["children"].append(4)
    if rigid_accessory:
        meshes.append({"name": "RigidProp", "primitives": [{"mode": 4, "attributes": {"POSITION": pos, "TEXCOORD_0": uv}, "indices": index}]})
        nodes[0]["children"].append(len(nodes))
        nodes.append({"name": "RigidAccessory", "mesh": 1})
    if repeated_node:
        nodes[0]["children"].append(3)
    gltf = {
        "asset": {"version": "2.0"}, "buffers": [{"byteLength": len(buf)}],
        "bufferViews": views, "accessors": accessors, "meshes": meshes,
        "nodes": nodes, "scenes": [{"nodes": [0]}], "scene": 0,
    }
    if not rigid_only:
        gltf["skins"] = [{"joints": [1, 2]}]
    j_bytes = json.dumps(gltf).encode()
    j_bytes += b" " * ((4 - len(j_bytes) % 4) % 4)
    total = 12 + 8 + len(j_bytes) + 8 + len(buf)
    return (
        struct.pack("<III", cla.GLB_MAGIC, 2, total)
        + struct.pack("<II", len(j_bytes), cla.GLB_CHUNK_JSON) + j_bytes
        + struct.pack("<II", len(buf), cla.GLB_CHUNK_BIN) + bytes(buf)
    )


def put(root, relative, binary):
    path = root / relative
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(binary)
    return path


def write_json(root, relative, data):
    p = root / relative
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(json.dumps(data, sort_keys=True) + "\n")
    return p


def lod(path, data, triangles=1, *, root_role=False, sha=None):
    return {
        "repo_path": path, "triangles": triangles,
        "sha256": sha or hashlib.sha256(data).hexdigest(), "bytes": len(data),
        **({"node": "Actor"} if root_role else {"visible_mesh": "Visible"}),
    }


def actor(aid, roles):
    return {"id": aid, "stage": "adult", "sex": "female", "species_id": "SPC-1", "lods": roles}


def registry(rows):
    return {"schema": 1, "archetypes": rows}


class TestCitizenLodAudit(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name) / "repo"
        self.generated = Path(self.tmp.name) / "generated"
        self.root.mkdir()
        self.generated.mkdir()

    def source_report(self, rows):
        write_json(self.root, "reg.json", registry(rows))
        return cla.audit_registry(self.root, "reg.json", "Test")

    def active_fixture(self, data=None, triangles=1, *, write_glb=True, metadata_match=True):
        data = data or make_citizen_glb()
        active_path = "assets/runtime/citizens/v1/a.glb"
        source_path = "assets/runtime/citizens/s.glb"
        declared = actor("CIT-A", {tier: lod(active_path, data, triangles) for tier in cla.LOD_BUDGETS})
        expected = registry([declared])
        write_json(self.root, cla.V1_REGISTRY, expected)
        generated_meta = expected if metadata_match else registry([actor("CIT-A", {"R0": lod(active_path, data, triangles)})])
        write_json(self.generated, cla.V1_REGISTRY, generated_meta)
        write_json(self.root, cla.SOURCE_REGISTRY, registry([actor("CIT-A", {"R0": lod(source_path, data, triangles)})]))
        write_json(self.root, cla.CORE_MANIFEST, {"citizens": [{"id": "CIT-A"}]})
        if write_glb:
            put(self.generated, active_path, data)
        return active_path

    def test_measured_unverified_and_exact_degenerate(self):
        good = make_citizen_glb()
        bad = make_citizen_glb(include_degenerate=True)
        goodpath, badpath = "assets/runtime/citizens/good.glb", "assets/runtime/citizens/bad.glb"
        put(self.root, goodpath, good)
        put(self.root, badpath, bad)
        res = self.source_report([
            actor("CIT-OK", {"R0": lod(goodpath, good)}),
            actor("CIT-DEG", {"R0": lod(badpath, bad, 1, sha="0"*64)}),
        ])
        self.assertEqual(res["registered_tiers"], 2)
        self.assertEqual(res["measured_tiers"], 2)
        self.assertEqual(res["verified_tiers"], 1)
        self.assertEqual(res["unknown_budget_count"], 1)
        self.assertEqual(res["missing_r2_count"], 2)
        self.assertEqual(res["sha_mismatches_count"], 1)
        self.assertEqual(res["tri_mismatches_count"], 1)
        self.assertEqual(res["geometry_issues"]["degenerate_triangles"], 1)
        self.assertEqual(res["archetypes"][0]["lods"]["R0"]["status"], "measured_unverified")

    def test_nested_repeated_mesh_instances_and_rigid_accessory(self):
        data = make_citizen_glb(repeated=True, rigid_accessory=True)
        path = "assets/runtime/citizens/mixed.glb"
        put(self.root, path, data)
        res = self.source_report([actor("CIT-A", {"R0": lod(path, data, 3, root_role=True)})])
        a = res["archetypes"][0]["lods"]["R0"]
        self.assertEqual((a["triangles"], a["unique_mesh_triangles"]), (3, 2))
        self.assertEqual((a["mesh_node_instances"], a["unique_meshes"], a["repeated_mesh_instances"]), (3, 2, 1))
        self.assertEqual(res["repeated_mesh_references"], 1)
        self.assertEqual((a["skinned_primitives"], a["rigid_accessory_primitives"]), (2, 1))
        self.assertEqual(a["primitives_missing_skin"], 0)
        self.assertTrue(a["binary_verified"])

    def test_duplicate_quality_separates_render_and_unique_binding(self):
        data = make_citizen_glb(repeated=True, include_degenerate=True)
        path = "assets/runtime/citizens/repeated.glb"
        put(self.root, path, data)
        res = self.source_report([actor("CIT-A", {"R0": lod(path, data, 4, root_role=True)})])
        self.assertEqual(res["geometry_issues"]["degenerate_triangles"], 2)
        self.assertEqual(res["unique_geometry_issues"]["degenerate_triangles"], 1)
        self.assertEqual(res["unique_skin_bindings"], 1)
        self.assertEqual(res["unique_mesh_triangles"], 2)

    def test_static_rigid_role_is_not_missing_skin(self):
        data = make_citizen_glb(rigid_only=True)
        path = "assets/runtime/citizens/rigid.glb"
        put(self.root, path, data)
        res = self.source_report([actor("CIT-A", {"R1": lod(path, data)})])
        a = res["archetypes"][0]["lods"]["R1"]
        self.assertEqual(a["rigid_only_role_primitives"], 1)
        self.assertEqual(a["primitives_missing_skin"], 0)
        self.assertEqual(a["skinned_primitives"], 0)

    def test_normalized_integer_weights_and_actual_skin_defects(self):
        valid = make_citizen_glb(normalized_weights=True)
        bad = make_citizen_glb(normalized_weights=True, bad_weights=True)
        missing = make_citizen_glb(missing_skin=True, missing_uv=True)
        inputs = [valid, bad, missing]
        rows = []
        for i, data in enumerate(inputs):
            path = f"assets/runtime/citizens/skin{i}.glb"
            put(self.root, path, data)
            rows.append(actor(f"CIT-{i}", {"R0": lod(path, data)}))
        res = self.source_report(rows)
        self.assertEqual(res["geometry_issues"]["invalid_skin_weights"], 3)
        self.assertEqual(res["geometry_issues"]["primitives_missing_skin"], 1)
        self.assertEqual(res["geometry_issues"]["primitives_missing_uv"], 1)
        self.assertEqual(res["archetypes"][0]["lods"]["R0"]["invalid_skin_weights"], 0)

    def test_small_non_degenerate_triangle_distinguished(self):
        data = make_citizen_glb(tiny=True)
        path = "assets/runtime/citizens/tiny.glb"
        put(self.root, path, data)
        res = self.source_report([actor("CIT-A", {"R0": lod(path, data)})])
        self.assertEqual(res["geometry_issues"]["degenerate_triangles"], 0)
        self.assertEqual(res["small_area_triangle_instances"], 1)
        self.assertEqual(res["unique_small_area_triangles"], 1)

    def test_missing_derivatives_never_report_zero_budget_failures(self):
        self.active_fixture(write_glb=False)
        r = cla.build_report(self.root, self.generated)
        self.assertEqual(r["v1"]["status"], "incomplete")
        self.assertEqual(r["v1"]["registered_tiers"], 3)
        self.assertEqual(r["v1"]["measured_tiers"], 0)
        self.assertEqual(r["v1"]["verified_tiers"], 0)
        self.assertEqual(r["v1"]["unknown_budget_count"], 3)
        self.assertIsNone(r["v1"]["over_budget_count"])
        self.assertEqual(r["v1"]["missing_files_count"], 3)
        self.assertIn("unknown (none measured)", cla.render_markdown(r))
        self.assertEqual(self.strict(), 1)

    def strict(self, active_only=False):
        args = ["--repo-root", str(self.root), "--geometry-root", str(self.generated),
                "--out-dir", str(self.generated / "report"), "--strict-v1"]
        if active_only:
            args.append("--active-only")
        with contextlib.redirect_stdout(io.StringIO()):
            return cla.main(args)

    def test_exact_generated_registry_and_historical_warning(self):
        path = self.active_fixture()
        before = (self.generated / path).read_bytes()
        r = cla.build_report(self.root, self.generated)
        self.assertEqual(r["v1"]["status"], "pass")
        self.assertTrue(r["v1"]["generated_registry_matches_expected"])
        self.assertTrue(r["v1"]["approved_core_roster_matches"])
        self.assertEqual(r["v1"]["verified_tiers"], 3)
        self.assertEqual(r["v1"]["over_budget_count"], 0)
        self.assertEqual(r["v1"]["mesh_node_instances"], 3)
        self.assertEqual(r["v1"]["unique_meshes"], 1)
        self.assertEqual(r["v1"]["repeated_mesh_references"], 2)
        self.assertIsNone(r["full"]["over_budget_count"])
        self.assertEqual(self.strict(), 0)
        self.assertEqual(self.strict(active_only=True), 0)
        self.assertEqual((self.generated / path).read_bytes(), before)

    def test_partial_active_roster_reports_verified_and_unknown_separately(self):
        self.active_fixture()
        data = make_citizen_glb()
        roles = {
            tier: lod(f"assets/runtime/citizens/v1/{tier}.glb", data)
            for tier in cla.LOD_BUDGETS
        }
        expected = registry([actor("CIT-A", roles)])
        write_json(self.root, cla.V1_REGISTRY, expected)
        write_json(self.generated, cla.V1_REGISTRY, expected)
        for tier in ("R0", "R1"):
            put(self.generated, roles[tier]["repo_path"], data)
        r = cla.build_report(self.root, self.generated, active_only=True)
        self.assertEqual(r["v1"]["status"], "incomplete")
        self.assertEqual((r["v1"]["registered_tiers"], r["v1"]["verified_tiers"], r["v1"]["unknown_budget_count"]), (3, 2, 1))
        self.assertEqual(r["v1"]["verified_over_budget_count"], 0)
        self.assertEqual(self.strict(active_only=True), 1)

    def test_wrong_root_and_valid_but_mismatched_active_file_rejected(self):
        path = self.active_fixture()
        put(self.root, "assets/runtime/citizens/s.glb", make_citizen_glb())
        # An original source file is present, and the correct generated file
        # exists elsewhere. Selecting the wrong root cannot use either as evidence.
        wrong = cla.build_report(self.root, self.root, active_only=True)
        self.assertEqual(wrong["v1"]["status"], "incomplete")
        self.assertEqual(wrong["v1"]["measured_tiers"], 0)
        self.assertIsNone(wrong["v1"]["over_budget_count"])
        with contextlib.redirect_stdout(io.StringIO()):
            rc = cla.main(["--repo-root", str(self.root), "--geometry-root", str(self.root),
                           "--out-dir", str(self.root / "wrong-report"), "--strict-v1", "--active-only"])
        self.assertEqual(rc, 1)
        # Complete but changed GLB: measurable geometry is not proof of the
        # exact expected derivative when hash, byte count and triangle count drift.
        put(self.generated, path, make_citizen_glb(include_degenerate=True))
        changed = cla.build_report(self.root, self.generated, active_only=True)
        self.assertEqual(changed["v1"]["measured_tiers"], 3)
        self.assertEqual(changed["v1"]["verified_tiers"], 0)
        self.assertEqual(changed["v1"]["unknown_budget_count"], 3)
        self.assertEqual(changed["v1"]["sha_mismatches_count"], 3)
        self.assertEqual(changed["v1"]["tri_mismatches_count"], 3)
        self.assertEqual(self.strict(active_only=True), 1)

    def test_historical_verified_outlier_is_warning_not_active_failure(self):
        self.active_fixture()
        bad = make_citizen_glb(triangles=2201)
        source = "assets/runtime/citizens/s.glb"
        put(self.root, source, bad)
        write_json(self.root, cla.SOURCE_REGISTRY, registry([actor("CIT-A", {"R0": lod(source, bad, 2201)})]))
        r = cla.build_report(self.root, self.generated)
        self.assertEqual(r["full"]["verified_over_budget_count"], 1)
        self.assertEqual(r["v1"]["status"], "pass")
        self.assertEqual(self.strict(), 0)

    def test_verified_over_cap_and_bad_active_rig_reject_strict(self):
        self.active_fixture(make_citizen_glb(triangles=2201), triangles=2201)
        r = cla.build_report(self.root, self.generated, active_only=True)
        self.assertEqual(r["v1"]["status"], "fail")
        self.assertEqual(r["v1"]["verified_over_budget_count"], 3)
        self.assertEqual(self.strict(active_only=True), 1)
        self.active_fixture(make_citizen_glb(rigid_only=True))
        r = cla.build_report(self.root, self.generated, active_only=True)
        self.assertEqual(r["v1"]["status"], "fail")
        self.assertEqual(r["v1"]["geometry_issues"]["primitives_missing_skin"], 0)
        self.assertEqual(self.strict(active_only=True), 1)

    def test_registry_metadata_drift_and_bad_roster_reject_strict(self):
        self.active_fixture(metadata_match=False)
        self.assertEqual(self.strict(), 1)
        self.active_fixture()
        write_json(self.root, cla.CORE_MANIFEST, {"citizens": [{"id": "NOT-CIT-A"}]})
        self.assertEqual(self.strict(), 1)

    def test_path_mesh_and_index_failures_not_silently_measured(self):
        good = make_citizen_glb()
        badidx = make_citizen_glb(invalid_index=True)
        repeated = make_citizen_glb(repeated_node=True)
        path = "assets/runtime/citizens/good.glb"
        ipath = "assets/runtime/citizens/idx.glb"
        rpath = "assets/runtime/citizens/repeated.glb"
        put(self.root, path, good)
        put(self.root, ipath, badidx)
        put(self.root, rpath, repeated)
        absent = lod(path, good)
        absent["visible_mesh"] = "NoSuchRole"
        res = self.source_report([
            actor("CIT-P", {"R0": lod("../escape.glb", good)}),
            actor("CIT-I", {"R0": lod(ipath, badidx)}),
            actor("CIT-R", {"R0": lod(rpath, repeated, root_role=True)}),
            actor("CIT-M", {"R0": absent}),
        ])
        self.assertEqual(res["measured_tiers"], 0)
        self.assertEqual(res["status_counts"], {"invalid_path": 1, "unmeasurable_mesh": 3})
        self.assertIsNone(res["over_budget_count"])

    def test_archive_mirror_is_historical_only_and_invalid_glb_is_unknown(self):
        data = make_citizen_glb()
        path = "assets/runtime/citizens/archived.glb"
        put(self.root, "assets_archive/" + path, data)
        broken = "assets/runtime/citizens/truncated.glb"
        put(self.root, broken, b"glTF")
        res = self.source_report([
            actor("CIT-A", {"R0": lod(path, data)}),
            actor("CIT-B", {"R0": lod(broken, b"glTF")}),
        ])
        self.assertEqual(res["pack_locations"], {"archive_mirror": 1, "canonical": 1})
        self.assertEqual(res["status_counts"], {"invalid_glb": 1, "verified": 1})
        self.assertEqual(res["unknown_budget_count"], 1)


if __name__ == "__main__":
    unittest.main()
