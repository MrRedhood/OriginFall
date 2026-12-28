#!/usr/bin/env python3
"""Host runner classification/timeout tests; no Godot or production assets."""
import os
import sys
import tempfile
import unittest
from pathlib import Path

import run_independent_regression as runner

class RunnerTest(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory()
        self.dir=Path(self.tmp.name)
        self.log=self.dir/"fixture.log"
    def tearDown(self):
        self.tmp.cleanup()
    def result(self,lines,code=0,timed=False,script="test",marker="DONE"):
        self.log.write_text("\n".join(lines)+"\n")
        return runner.classify(self.log,script,marker,code,timed)
    def test_clean_pass_requires_marker_and_exit(self):
        self.assertEqual(self.result(["DONE failures=0"])["status"],"pass")
        self.assertEqual(self.result(["DONE failures=0"],1)["status"],"fail")
        self.assertEqual(self.result(["no completion"])["status"],"fail")
        self.assertEqual(self.result(["DONE"],0,True)["status"],"timeout")
    def test_unexpected_diagnostics_fail_even_exit_zero(self):
        for diagnostic in ["ERROR: Unexpected resource", "SCRIPT ERROR: Divide by zero",
                           "WARNING: ObjectDB instances leaked at exit", "FAIL something",
                           "\x1b[31mERROR: ANSI-wrapped\x1b[0m"]:
            with self.subTest(diagnostic=diagnostic):
                self.assertEqual(self.result([diagnostic,"DONE"])["status"],"fail")
    def test_nonzero_failure_counters_fail(self):
        for counter in ["failures=2","FAILURES 3","errors=1",'"failures":4','failed: 2']:
            self.assertEqual(self.result(["DONE "+counter])["status"],"fail")
    def test_expected_fixture_requires_exact_counts(self):
        script="game/tests/verify_failed_presenter_tickets.gd"
        expected=runner.EXPECTED[script]
        lines=[line for line,count in expected.items() for _ in range(count)]
        self.assertEqual(self.result(lines+["DONE"],script=script)["status"],"pass")
        self.assertEqual(self.result(lines[:-1]+["DONE"],script=script)["status"],"fail")
        self.assertEqual(self.result(lines+[lines[0],"DONE"],script=script)["status"],"fail")
        self.assertEqual(self.result(lines+["ERROR: malicious different fixture","DONE"],script=script)["status"],"fail")
        self.assertEqual(self.result(lines+["DONE"],script="another_test")["status"],"fail")
    def test_xdg_isolated_and_deadline_real(self):
        a=runner.isolated_env(self.dir/"a")
        b=runner.isolated_env(self.dir/"b")
        for key in ["XDG_DATA_HOME","XDG_CONFIG_HOME","XDG_CACHE_HOME"]:
            self.assertNotEqual(a[key],b[key])
            self.assertTrue(Path(a[key]).is_dir())
        code,timed,elapsed=runner.run_command(
            [sys.executable,"-c","import time; time.sleep(30)"],self.dir,a,self.log,.05)
        self.assertTrue(timed)
        self.assertLess(elapsed,7)
        self.assertNotEqual(code,0)
    def test_explicit_external_evidence_isolated_and_hashed(self):
        project=self.dir/"repo/world_generation"
        project.mkdir(parents=True)
        output=self.dir/"out";output.mkdir()
        script="game/tests/verify_active_construction_icons.gd"
        exact=project.parent/runner.EXTERNAL_EVIDENCE[script][0]
        self.assertEqual(runner.copy_external_evidence(project,output,["other"]),[])
        with self.assertRaises(ValueError):
            runner.copy_external_evidence(project,output,[script])
        exact.parent.mkdir(parents=True)
        exact.write_text('{"manifest":true}')
        rows=runner.copy_external_evidence(project,output,[script])
        staged=output/runner.EXTERNAL_EVIDENCE[script][0]
        self.assertEqual(rows,[{"path":runner.EXTERNAL_EVIDENCE[script][0],"bytes":exact.stat().st_size,"sha256":runner.sha256(exact)}])
        self.assertEqual(staged.read_bytes(),exact.read_bytes())
        exact.unlink();exact.symlink_to(staged)
        with self.assertRaises(ValueError):
            runner.copy_external_evidence(project,self.dir/"out2",[script])
    def test_optional_native_suite_is_explicit_and_requires_artifacts(self):
        self.assertEqual(set(runner.SUITES["all"]),set(runner.INDEPENDENT))
        self.assertEqual(set(runner.SUITES["complete"]),set(runner.ALL))
        self.assertEqual(set(runner.SUITES["native"]),set(runner.NATIVE))
        self.assertFalse(set(runner.NATIVE)&set(runner.INDEPENDENT))
        self.assertIn("game/tests/verify_originai_calendar_chronology.gd",runner.CORE)
        self.assertEqual(runner.missing_native_files(self.dir,list(runner.CORE)),[])
        self.assertEqual(runner.missing_native_files(self.dir,list(runner.NATIVE)),list(runner.NATIVE_FILES))
        for rel in runner.NATIVE_FILES:
            f=self.dir/rel;f.parent.mkdir(parents=True,exist_ok=True);f.write_text("fixture")
        self.assertEqual(runner.missing_native_files(self.dir,list(runner.NATIVE)),[])
    def test_raw_log_hash_and_diagnostics(self):
        r=self.result(["DONE","ERROR: unexpected","ERROR: unexpected"])
        self.assertEqual(r["unexpected_diagnostics"],{"ERROR: unexpected":2})
        self.assertEqual(r["log_sha256"],runner.sha256(self.log))

if __name__=="__main__":
    unittest.main(verbosity=2)
