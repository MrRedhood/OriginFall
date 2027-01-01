#!/usr/bin/env python3
"""QAs must stage scene dependencies as well as directly preloaded scripts."""
import pathlib
import tempfile
import unittest
from unittest.mock import patch
from verify_v1_qa_dependencies import verify


class V1QAAssetClosure(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.stage = pathlib.Path(self.temp.name)
        self.addCleanup(self.temp.cleanup)
        for directory in ("game/tests", "tests"):
            (self.stage / directory).mkdir(parents=True)
        self.tracked = [
            "world_generation/game/tests/verify_real.gd",
            "world_generation/tests/stub_world.tscn",
            "world_generation/tests/stub_world.gd",
            "world_generation/tests/fixtures/pinned.json",
        ]
        (self.stage / "game/tests/verify_real.gd").write_text(
            'const Stub = preload("res://tests/stub_world.tscn")\n'
            'const Pinned = "res://tests/fixtures/pinned.json"\n'
            'const DeliberateMissing = "res://tests/fixtures/deliberate_missing.json"\n')
        (self.stage / "tests/stub_world.tscn").write_text(
            '[gd_scene load_steps=2 format=3]\n'
            '[ext_resource type="Script" path="res://tests/stub_world.gd" id="1"]\n'
            '[node name="Stub" type="Node"]\nscript = ExtResource("1")\n')
        (self.stage / "tests/fixtures").mkdir()
        (self.stage / "tests/fixtures/pinned.json").write_text("{}\n")

    def verify(self):
        with patch("verify_v1_qa_dependencies.subprocess.check_output",
                   return_value="\n".join(self.tracked) + "\n"):
            verify(self.stage, self.stage)

    def test_scene_script_missing_fails(self):
        with self.assertRaisesRegex(RuntimeError, "1 tracked QA dependencies not staged"):
            self.verify()

    def test_complete_nested_scene_closure_passes(self):
        (self.stage / "tests/stub_world.gd").write_text("extends Node\n")
        self.verify()

    def test_missing_direct_scene_is_not_ignored(self):
        (self.stage / "tests/stub_world.tscn").unlink()
        with self.assertRaisesRegex(RuntimeError, "1 tracked QA dependencies not staged"):
            self.verify()

    def test_unsafe_qa_reference_fails(self):
        with (self.stage / "game/tests/verify_real.gd").open("a") as f:
            f.write('const Unsafe = "res://tests/../secret.gd"\n')
        with self.assertRaisesRegex(RuntimeError, "Unsafe QA reference"):
            self.verify()


if __name__ == "__main__":
    unittest.main()
