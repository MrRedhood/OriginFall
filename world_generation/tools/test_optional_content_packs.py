#!/usr/bin/env python3
"""Offline optional content compiler admission and rejection tests."""
import hashlib
import json
import os
from pathlib import Path
import tempfile
import unittest

from optional_content_packs import (PackError, compile_packs, encode, DISABLED,
                                    SOURCE_INDEX, MAX_MANIFEST_BYTES, MAX_PACK_MEMBERS,
                                    MAX_MEMBERS, MAX_PACKS)


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


class Packs(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.project = self.root/"project"
        self.project.joinpath(SOURCE_INDEX.parent).mkdir(parents=True)
        self.catalog = self.project/SOURCE_INDEX
        self.ids = [f"BLD-{i:06d}" for i in range(1, 1200)]
        self.catalog.write_bytes(encode({"schema":1,"rows":[[i,"Existing art","Building","Stone Age"] for i in self.ids]}))
        abi = self.project/"game/scripts/originai_resource_view.gd"
        abi.parent.mkdir(parents=True)
        abi.write_text("extends RefCounted\nconst ABI_VERSION := 20\n")
        self.packs = self.root/"packs"; self.packs.mkdir()
        self.lock = self.root/"lock.json"
        self.commit = "a"*40

    def manifest(self, pid="local.woodland", **kw):
        row = {"schema":1,"id":pid,"version":"1.0.0","kind":"biome","scope":"reference_only",
               "title":"Woodland reference", "description":"Existing checked asset profiles.",
               "dependencies":[], "asset_ids":self.ids[:2]}
        row.update(kw)
        path = self.packs/(pid+".json")
        path.write_bytes(encode(row))
        return path

    def pin(self, *paths, **kw):
        rows=[]
        for path in paths:
            doc=json.loads(path.read_text())
            rows.append({"id":doc["id"],"version":doc["version"],"manifest_sha256":digest(path)})
        lock={"schema":1,"source_commit":self.commit,"content_tier":"legacy",
              "catalog_sha256":digest(self.catalog),"enabled":rows}
        lock.update(kw); self.lock.write_bytes(encode(lock))
        return lock

    def compile(self):
        return compile_packs(self.project,self.packs,self.lock,self.commit,"legacy")

    def rejects(self, reason):
        with self.assertRaisesRegex(PackError, reason):
            self.compile()

    def test_exact_order_determinism_and_dependency(self):
        base=self.manifest()
        child=self.manifest("local.era",kind="era",title="Early era",dependencies=[{"id":"local.woodland","version":"1.0.0"}],asset_ids=self.ids[2:4])
        ai=self.manifest("local.native_ref",kind="originai",originai_abi=20,title="ABI 20 reference")
        self.pin(child,base,ai)
        raw, r=self.compile()
        d=json.loads(raw); self.assertEqual(["local.native_ref","local.woodland","local.era"],[x["id"] for x in d["groups"]])
        self.assertEqual(3,r["enabled_count"]); self.assertEqual(6,r["member_count"])
        self.assertFalse(r["native_module_loaded"]); self.assertFalse(r["simulation_authority_changed"])
        self.pin(base,ai,child)
        raw2,r2=self.compile(); self.assertEqual(raw,raw2); self.assertNotEqual(r["lock_sha256"],r2["lock_sha256"])
        self.assertEqual(r["index_sha256"],hashlib.sha256(raw).hexdigest())

    def test_disable_and_unselected_manifest_ignored(self):
        self.manifest()
        (self.packs/"unknown.py").write_text("raise RuntimeError('never execute')")
        (self.packs/"unselected.invalid.json").write_text("INVALID")
        self.pin()
        raw,r=self.compile(); self.assertEqual(DISABLED,json.loads(raw)); self.assertEqual(0,r["enabled_count"])

    def test_wrong_source_commit_tier_catalog(self):
        p=self.manifest()
        for key, value in (("source_commit","b"*40),("content_tier","v1"),("catalog_sha256","c"*64)):
            with self.subTest(key=key):
                self.pin(p,**{key:value}); self.rejects("does not match exact source")

    def test_manifest_tamper(self):
        p=self.manifest(); self.pin(p); p.write_text(p.read_text()+" ")
        self.rejects("SHA mismatch")

    def test_unknown_asset_duplicate_asset_and_no_members(self):
        for assets, err in ((["BLD-999999"],"Unknown/duplicate"),([self.ids[0]]*2,"Unknown/duplicate"),([],"membership count")):
            with self.subTest(assets=assets):
                p=self.manifest(asset_ids=assets); self.pin(p); self.rejects(err)

    def test_scope_and_executable_or_unknown_fields(self):
        for kw in ({"scope":"gameplay"},{"script":"res://evil.gd"},{"glb":"../file.glb"},{"native_library":"libevil.so"},
                   {"asset_ids":[self.ids[0]],"originai_abi":20},{"schema":True},{"kind":"script"}):
            with self.subTest(kw=kw):
                p=self.manifest(**kw); self.pin(p); self.rejects("scope mismatch|unknown fields|Unsupported pack kind")

    def test_dependency_missing_conflicting_and_cycle(self):
        dep=self.manifest("local.dep",version="2.0.0")
        p=self.manifest(dependencies=[{"id":"local.dep","version":"1.0.0"}])
        self.pin(p); self.rejects("incompatible dependency")
        self.pin(dep,p); self.rejects("incompatible dependency")
        dep=self.manifest("local.dep",dependencies=[{"id":"local.woodland","version":"1.0.0"}])
        self.pin(p,dep); self.rejects("cycle")
        p=self.manifest(dependencies=[{"id":"local.woodland","version":"1.0.0"}])
        self.pin(p); self.rejects("self")

    def test_duplicate_lock_wrong_version_and_path_traversal(self):
        p=self.manifest()
        self.pin(p,p); self.rejects("Duplicate enabled")
        lock=self.pin(p); lock["enabled"][0]["version"]="1.0.1"; self.lock.write_bytes(encode(lock)); self.rejects("version or scope mismatch")
        lock=self.pin(p); lock["enabled"][0]["id"]="../outside"; self.lock.write_bytes(encode(lock)); self.rejects("malformed value")

    def test_duplicate_json_nonfinite_and_text_controls(self):
        p=self.manifest()
        self.pin(p)
        self.lock.write_text(self.lock.read_text().replace('"schema":1','"schema":1,"schema":1'))
        self.rejects("Duplicate JSON")
        self.pin(p); self.lock.write_text(self.lock.read_text().replace('"schema":1','"schema":NaN')); self.rejects("Invalid JSON constant")
        p=self.manifest(title="Bad\u202e title"); self.pin(p); self.rejects("invalid display text")

    def test_symlink_unregular_and_bounded_read(self):
        p=self.manifest(); self.pin(p)
        path=self.root/"target.json"; p.rename(path); p.symlink_to(path); self.rejects("Symlink")
        p.unlink(); os.mkfifo(p); self.rejects("Non-regular")
        p.unlink(); p.write_bytes(b" "* (MAX_MANIFEST_BYTES+1)); self.rejects("oversized")

    def test_budgets(self):
        p=self.manifest(asset_ids=self.ids[:MAX_PACK_MEMBERS+1]); self.pin(p); self.rejects("membership count")
        paths=[self.manifest(f"local.member{i}",asset_ids=self.ids[:MAX_PACK_MEMBERS]) for i in range(MAX_MEMBERS//MAX_PACK_MEMBERS+1)]
        self.pin(*paths); self.rejects("Total pack membership")
        paths=[self.manifest(f"local.pack{i}") for i in range(MAX_PACKS+1)]
        self.pin(*paths); self.rejects("Enabled pack count")

    def test_originai_abi_and_no_runtime_authority(self):
        p=self.manifest(kind="originai",originai_abi=19); self.pin(p); self.rejects("Unsupported OriginAI ABI")
        p=self.manifest(kind="originai",originai_abi=True); self.pin(p); self.rejects("Unsupported OriginAI ABI")
        p=self.manifest(kind="originai",originai_abi=20); self.pin(p)
        raw,r=self.compile(); self.assertEqual(20,json.loads(raw)["groups"][0]["originai_abi"]); self.assertFalse(r["simulation_authority_changed"])

    def test_wrong_pack_version_and_ids(self):
        for value in ("1.0","01.0.0","1.0.0-rc1"):
            p=self.manifest(version=value); self.pin(p); self.rejects("malformed value")
        p=self.manifest(); lock=self.pin(p); lock["enabled"][0]["manifest_sha256"]="z"*64
        self.lock.write_bytes(encode(lock)); self.rejects("malformed value")

    def test_base_catalog_corruption(self):
        p=self.manifest()
        self.catalog.write_bytes(encode({"schema":1,"rows":[["BLD-000001","X","Y","Z"]]*2}))
        self.pin(p);self.rejects("duplicate base asset")


if __name__=="__main__":
    unittest.main()
