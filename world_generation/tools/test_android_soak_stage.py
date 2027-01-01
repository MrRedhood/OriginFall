#!/usr/bin/env python3
"""Check separate QA stage safety without building or publishing any APK."""
from pathlib import Path
import tempfile
import unittest

import prepare_android_soak_stage as prepare


class StageSafety(unittest.TestCase):
    def fixture(self, root):
        source=root/"normal";source.mkdir()
        (source/"project.godot").write_text('[application]\nconfig/v1_content_tier="v1"\nrun/main_scene="res://game/ui/world_menu_controller.tscn"\n[originfall]\nvirtual_world/render_window_km=12\n')
        (source/"export_presets.cfg").write_text('name="OriginFall Preview x86_64"\n'+('package/unique_name="com.originfall.preview"\npackage/name="OriginFall Preview"\n'*3))
        (source/"actual.glb").write_bytes(b"sample unchanged bytes")
        repo=root/"repo"
        tools=repo/"world_generation/tools";tools.mkdir(parents=True)
        fixtures=repo/"world_generation/tests/fixtures";fixtures.mkdir(parents=True)
        (tools/"virtual_benchmark_soak_harness.gd").write_text('const Camp=preload("res://tests/fixtures/confirm_camp.gd")\n')
        (fixtures/"confirm_camp.gd").write_bytes(b"fixture")
        return source,repo

    def test_exact_isolated_stage_and_no_source_mutation(self):
        with tempfile.TemporaryDirectory() as folder:
            root=Path(folder);source,repo=self.fixture(root);out=root/"qa"
            before={p.name:p.read_bytes() for p in source.iterdir()}
            prepare.prepare(source,out,repo)
            self.assertEqual({p.name:p.read_bytes() for p in source.iterdir()},before)
            self.assertEqual((out/"actual.glb").read_bytes(),before["actual.glb"])
            self.assertIn('run/main_scene="res://qa_soak/runner.tscn"',(out/"project.godot").read_text())
            self.assertIn("qa/telemetry_soak=true",(out/"project.godot").read_text())
            self.assertEqual((out/"export_presets.cfg").read_text().count('package/unique_name="com.originfall.telemetryqa"'),3)
            self.assertIn('res://qa_soak/confirm_camp.gd',(out/"qa_soak/virtual_benchmark_soak_harness.gd").read_text())
            self.assertEqual((out/"qa_soak/confirm_camp.gd").read_bytes(),b"fixture")

    def test_actual_bootstrap_entry_replaced_only_in_qa_copy(self):
        with tempfile.TemporaryDirectory() as folder:
            root=Path(folder);source,repo=self.fixture(root);out=root/"qa"
            cfg=source/"project.godot"
            source_text=cfg.read_text().replace("world_menu_controller.tscn","startup_bootstrap.tscn")
            cfg.write_text(source_text)
            prepare.prepare(source,out,repo)
            self.assertEqual(cfg.read_text(),source_text)
            self.assertIn('run/main_scene="res://qa_soak/runner.tscn"',(out/"project.godot").read_text())
        with tempfile.TemporaryDirectory() as folder:
            root=Path(folder);source,repo=self.fixture(root);out=root/"qa"
            cfg=source/"project.godot"
            cfg.write_text(cfg.read_text()+'\nrun/main_scene="res://game/ui/startup_bootstrap.tscn"\n')
            with self.assertRaises(ValueError):prepare.prepare(source,out,repo)
            self.assertFalse(out.exists())

    def test_refuse_nested_existing_or_non_v1_stage(self):
        with tempfile.TemporaryDirectory() as folder:
            root=Path(folder);source,repo=self.fixture(root)
            for out in (source,source/"child",root):
                with self.assertRaises(ValueError):prepare.prepare(source,out,repo)
            (source/"project.godot").write_text('[application]\nconfig/v1_content_tier="legacy"\n')
            with self.assertRaises(ValueError):prepare.prepare(source,root/"qa",repo)
            self.assertFalse((root/"qa").exists())

    def test_refuse_fixture_already_in_normal_stage(self):
        with tempfile.TemporaryDirectory() as folder:
            root=Path(folder);source,repo=self.fixture(root)
            (source/"qa_soak").mkdir()
            with self.assertRaises(ValueError):prepare.prepare(source,root/"qa",repo)
            self.assertFalse((root/"qa").exists())


if __name__=="__main__":
    unittest.main()
