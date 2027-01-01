#!/usr/bin/env python3
"""Host runner classification/timeout tests; no Godot or production assets."""
import os
import sys
import tempfile
import unittest
import threading
import time
from unittest.mock import patch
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

    def test_exact_worker_copy_and_external_evidence(self):
        out=self.dir/"out";snapshot=out/"project"
        (snapshot/".godot/imported").mkdir(parents=True)
        (snapshot/"project.godot").write_text("project")
        (snapshot/".godot/imported/a.ctex").write_bytes(b"art")
        evidence=out/"assets/qa/source.json";evidence.parent.mkdir(parents=True);evidence.write_text("proof")
        rows=[{"path":"assets/qa/source.json","sha256":runner.sha256(evidence)}]
        copy,receipt=runner.prepare_worker(snapshot,out,rows)
        self.assertEqual(receipt,runner.imported_tree_identity(copy))
        self.assertEqual(receipt["files"],2)
        self.assertEqual((copy.parent/rows[0]["path"]).read_bytes(),evidence.read_bytes())
        (copy/".godot/imported/a.ctex").write_bytes(b"changed")
        self.assertEqual((snapshot/".godot/imported/a.ctex").read_bytes(),b"art")
        (copy.parent/rows[0]["path"]).write_text("changed")
        self.assertEqual(evidence.read_text(),"proof")

    def test_parallel_order_and_exclusive_stages_and_mobile(self):
        stages=[self.dir/"worker1",self.dir/"worker2"];mobile=self.dir/"mobile"
        selected=["a.gd","b.gd","mobile.gd","c.gd","d.gd"]
        for stage in stages+[mobile]:
            stage.mkdir()
            for script in selected:(stage/script).write_text("fixture")
        state={"active":set(),"peak":0,"mobile_active":False};lock=threading.Lock();seen=[];reports=[]
        def fake_run(cmd,cwd,env,log,timeout,supervisor):
            script=cmd[-1]
            with lock:
                self.assertNotIn(cwd,state["active"]);self.assertFalse(state["mobile_active"])
                if script=="mobile.gd":
                    self.assertEqual(cwd,mobile);self.assertFalse(state["active"]);state["mobile_active"]=True
                state["active"].add(cwd);state["peak"]=max(state["peak"],len(state["active"]))
                seen.append((script,cwd,env["XDG_DATA_HOME"]))
            time.sleep(.05 if script in ("a.gd","c.gd") else .01)
            log.write_text("DONE failures=0\n")
            with lock:
                state["active"].remove(cwd)
                if script=="mobile.gd":state["mobile_active"]=False
            return 0,False,.05
        suites={s:("DONE",1) for s in selected}
        with patch.object(runner,"ALL",suites),patch.object(runner,"run_command",fake_run):
            runner.execute_tests(selected,stages,mobile,"mobile.gd",self.dir,Path("/bin/true"),1,runner.ProcessSupervisor(),lambda i,r:reports.append((i,r["script"],r["status"])))
        self.assertEqual(reports,list(zip(range(1,6),selected,["pass"]*5)))
        self.assertEqual(state["peak"],2)
        self.assertEqual(len({home for _,_,home in seen}),5)

    def test_supervisor_cancels_running_group_and_refuses_new_work(self):
        supervisor=runner.ProcessSupervisor();errors=[]
        def work():
            try:runner.run_command([sys.executable,"-c","import time;time.sleep(30)"],self.dir,runner.isolated_env(self.dir/"cancel"),self.log,60,supervisor)
            except BaseException as exc:errors.append(exc)
        t=threading.Thread(target=work);t.start()
        end=time.monotonic()+2
        while time.monotonic()<end:
            with supervisor.lock:
                if supervisor.active:break
            time.sleep(.01)
        supervisor.cancel();t.join(5)
        self.assertFalse(t.is_alive());self.assertFalse(supervisor.active);self.assertFalse(errors)
        with self.assertRaises(InterruptedError):
            runner.run_command([sys.executable,"-c","pass"],self.dir,runner.isolated_env(self.dir/"cancel2"),self.dir/"another.log",5,supervisor)

    @unittest.skipUnless(sys.platform.startswith("linux"),"requires Linux process groups")
    def test_timeout_reaps_helper_that_ignores_term(self):
        child="import signal,time;signal.signal(signal.SIGTERM,signal.SIG_IGN);time.sleep(30)"
        parent="import subprocess,sys,time;p=subprocess.Popen([sys.executable,'-c',"+repr(child)+"]);print(p.pid,flush=True);time.sleep(30)"
        _,timed,_=runner.run_command([sys.executable,"-c",parent],self.dir,
                                   runner.isolated_env(self.dir/"helper"),self.log,.3)
        self.assertTrue(timed)
        pid=int(self.log.read_text().strip().splitlines()[0])
        # The OS can transiently retain an orphan as zombie. It may not
        # remain runnable after the leader exited on SIGTERM.
        proc=Path(f"/proc/{pid}/stat")
        end=time.monotonic()+2
        while proc.exists() and time.monotonic()<end:
            try:
                if proc.read_text().split(") ",1)[1][0]=="Z":break
            except (FileNotFoundError,ProcessLookupError):break
            time.sleep(.02)
        if proc.exists():
            try:self.assertEqual(proc.read_text().split(") ",1)[1][0],"Z")
            except (FileNotFoundError,ProcessLookupError):pass

    def test_mobile_project_import_and_test_never_write_input(self):
        project=self.dir/"source";mobile=self.dir/"mobile-source";out=self.dir/"out"
        script="game/tests/verify_v2_mobile_lod.gd"
        for stage in (project,mobile):
            (stage/script).parent.mkdir(parents=True)
            (stage/script).write_text("same source")
            (stage/"project.godot").write_text("stage")
        fake=self.dir/"fake-godot"
        fake.write_text("#!/usr/bin/env python3\nfrom pathlib import Path\nimport sys\na=sys.argv; p=Path(a[a.index('--path')+1]); (p/'ran-in-isolation').write_text('proof')\nif '--script' in a: print('V2_MOBILE_LOD_QA checks=1 failures=0')\n")
        fake.chmod(0o755)
        argv=["runner","--project",str(project),"--mobile-project",str(mobile),"--godot",str(fake),"--output",str(out),"--only",script,"--workers","2"]
        with patch.object(sys,"argv",argv):
            self.assertEqual(runner.main(),0)
        self.assertFalse((project/"ran-in-isolation").exists())
        self.assertFalse((mobile/"ran-in-isolation").exists())
        self.assertTrue((out/"mobile-project/ran-in-isolation").exists())
        import json
        result=json.loads((out/"summary.json").read_text())
        self.assertEqual(result["status"],"selected_pass")
        self.assertEqual(result["counts"],{"pass":1})
        self.assertEqual(len(result["worker_project_paths"]),1)
        self.assertEqual(result["results"][0]["script"],script)

    def test_two_worker_full_gate_fails_missing_and_unclassified(self):
        project=self.dir/"gate-source";out=self.dir/"gate-out"
        script="game/tests/a.gd";missing="game/tests/b.gd"
        (project/script).parent.mkdir(parents=True)
        (project/script).write_text("known source")
        (project/"game/tests/unknown.gd").write_text("unclassified source")
        (project/"project.godot").write_text("project")
        fake=self.dir/"fake-engine";fake.write_text("#!/usr/bin/env python3\nimport sys\nif '--script' in sys.argv: print('DONE failures=0')\n");fake.chmod(0o755)
        suites={script:("DONE",5),missing:("DONE",5)}
        argv=["runner","--project",str(project),"--godot",str(fake),"--output",str(out),"--workers","2"]
        with patch.object(runner,"ALL",suites),patch.object(runner,"INDEPENDENT",suites),patch.object(runner,"SUITES",{"all":suites}),patch.object(sys,"argv",argv):
            self.assertEqual(runner.main(),1)
        import json
        result=json.loads((out/"summary.json").read_text())
        self.assertEqual(result["status"],"fail")
        self.assertEqual(result["counts"],{"pass":1,"missing":1})
        self.assertEqual(result["unclassified_scripts"],["game/tests/unknown.gd"])
        self.assertEqual(result["missing_scripts"],[missing])
        self.assertEqual([r["script"] for r in result["results"]],[script,missing])


    def test_worker_capacity_bounded_and_unknown_memory_serial(self):
        gib=1024**3
        capacity={"cpu_count":32,"available_ram_bytes":64*gib,"free_disk_bytes":64*gib}
        self.assertEqual(runner.worker_plan(20,38,2*gib,capacity)["effective"],20)
        self.assertEqual(runner.worker_plan(20,38,2*gib,{**capacity,"cpu_count":8})["effective"],8)
        self.assertEqual(runner.worker_plan(20,38,2*gib,{**capacity,"available_ram_bytes":9*gib})["effective"],4)
        self.assertEqual(runner.worker_plan(20,38,2*gib,{**capacity,"free_disk_bytes":5*gib})["effective"],3)
        self.assertEqual(runner.worker_plan(20,38,2*gib,{**capacity,"available_ram_bytes":None})["effective"],1)
        self.assertEqual(runner.worker_plan(20,2,2*gib,capacity)["effective"],2)
        self.assertEqual(runner.worker_plan(20,0,2*gib,capacity)["effective"],1)
        self.assertEqual(runner.worker_plan(1,38,2*gib,capacity)["effective"],1)
        self.assertEqual(runner.largest_parallel_wave(["a","b","m","c","d","e","m"],"m"),3)

    def test_twenty_worker_scheduler_preserves_unique_stage_and_order(self):
        stages=[self.dir/f"stage-{i}" for i in range(20)]
        selected=[f"test-{i}.gd" for i in range(40)]
        for stage in stages:
            stage.mkdir()
            for script in selected:(stage/script).write_text("fixture")
        lock=threading.Lock();barrier=threading.Barrier(20);active=set();seen=set();reports=[];peak=0
        def fake(cmd,cwd,env,log,timeout,supervisor):
            nonlocal peak
            with lock:
                self.assertNotIn(cwd,active);active.add(cwd);peak=max(peak,len(active))
                self.assertNotIn(env["XDG_DATA_HOME"],seen);seen.add(env["XDG_DATA_HOME"])
            if int(cmd[-1].split("-")[1].split(".")[0])<20:barrier.wait(timeout=10)
            log.write_text("DONE failures=0\n")
            with lock:active.remove(cwd)
            return 0,False,.01
        with patch.object(runner,"ALL",{s:("DONE",5) for s in selected}),patch.object(runner,"run_command",fake):
            runner.execute_tests(selected,stages,stages[0],"mobile.gd",self.dir,Path("/bin/true"),1,
                runner.ProcessSupervisor(),lambda i,r:reports.append((i,r["script"],r["status"])))
        self.assertEqual(peak,20)
        self.assertEqual(len(seen),40)
        self.assertEqual(reports,list(zip(range(1,41),selected,["pass"]*40)))

    def test_multiple_worker_copies_independent(self):
        out=self.dir/"out";snapshot=out/"project";snapshot.mkdir(parents=True)
        (snapshot/"project.godot").write_text("project")
        identity=runner.imported_tree_identity(snapshot)
        copies=[runner.prepare_worker(snapshot,out,[],n,identity)[0] for n in (2,3,4)]
        self.assertEqual(len(set(copies)),3)
        for n,copy in enumerate(copies):
            self.assertEqual(runner.imported_tree_identity(copy),identity)
            (copy/"project.godot").write_text(str(n))
        self.assertEqual((snapshot/"project.godot").read_text(),"project")
        self.assertEqual([(copy/"project.godot").read_text() for copy in copies],["0","1","2"])
        with self.assertRaises(ValueError):runner.prepare_worker(snapshot,out,[],21,identity)

    def test_parallel_abort_cancels_active_work(self):
        stages=[self.dir/"worker1",self.dir/"worker2"];selected=["a.gd","b.gd"]
        for stage in stages:
            stage.mkdir()
            for s in selected:(stage/s).write_text("fixture")
        supervisor=runner.ProcessSupervisor()
        def fake(cmd,cwd,env,log,timeout,sup):
            if cmd[-1]=="a.gd":raise RuntimeError("simulated worker failure")
            while not sup.cancelled:time.sleep(.01)
            log.write_text("DONE\n");return 0,False,.1
        with patch.object(runner,"ALL",{s:("DONE",1) for s in selected}),patch.object(runner,"run_command",fake):
            with self.assertRaisesRegex(RuntimeError,"simulated worker failure"):
                runner.execute_tests(selected,stages,stages[0],"mobile.gd",self.dir,Path("/bin/true"),1,supervisor,lambda i,r:None)
        self.assertTrue(supervisor.cancelled)

if __name__=="__main__":
    unittest.main(verbosity=2)
