#!/usr/bin/env python3
"""Test host-side install/stream acceptance only; this is not Android runtime evidence."""
import json
import os
import subprocess
import struct
import zlib
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import smoke_integrated_android as smoke
import smoke_android_preview as common
import smoke_native_generated_android as mapped

class MenuTests(unittest.TestCase):
    def test_generated_menu_scroll_rejects_stale_receipts_and_recovers_overshoot(self):
        def receipt(seq,y,visible=False):
            return {"sequence":seq,"seeded_button":[470,y],"seeded_in_scroll_view":visible,
                    "seeded_enabled":True,"swipe_start":[320,248],"swipe_end":[320,114]}
        first=receipt(2,389)
        overshot=receipt(3,70)
        current=receipt(4,188,True)
        def wait(_pid,_marker,_timeout,predicate):
            self.assertFalse(predicate(first))
            if len(shell.call_args_list)==1:
                self.assertTrue(predicate(overshot))
                return overshot
            self.assertFalse(predicate(overshot))
            self.assertTrue(predicate(current))
            return current
        with patch.object(smoke,"shell") as shell, patch.object(smoke,"wait",side_effect=wait):
            self.assertEqual(smoke.reach_native_menu_button("123",first,"seeded_button","seeded_in_scroll_view","seeded_enabled"),current)
            a,b=shell.call_args_list
            self.assertGreater(a.args[3],a.args[5])
            self.assertLess(b.args[3],b.args[5])
            self.assertEqual(len(shell.call_args_list),2)

    def test_generated_menu_scroll_has_bounded_failure(self):
        first={"sequence":2,"native_button":[470,389],"in_scroll_view":False,
               "enabled":True,"swipe_start":[320,248],"swipe_end":[320,114]}
        def wait(_pid,_marker,_timeout,predicate):
            result={**first,"sequence":3,"native_button":[470,280]}
            self.assertTrue(predicate(result))
            return result
        with patch.object(smoke,"shell") as shell, patch.object(smoke,"wait",side_effect=wait):
            with self.assertRaisesRegex(RuntimeError,"not reachable after 1 physical swipes"):
                smoke.reach_native_menu_button("123",first,"native_button","in_scroll_view","enabled",attempts=1)
            self.assertEqual(shell.call_count,1)

    def test_screenshot_retries_empty_capture_without_reusing_frame(self):
        with tempfile.TemporaryDirectory() as t:
            path=Path(t)/"capture.png"
            valid=b"\x89PNG\r\n\x1a\n"+b"\x00\x00\x00\x0dIHDR"+struct.pack(">II",640,320)+b"0"*1100+b"\x00\x00\x00\x00IEND"+b"\xaeB\x60\x82"
            calls=[]
            def capture(args,stdout,**kwargs):
                calls.append(args);stdout.write(b"" if len(calls)==1 else valid)
                return subprocess.CompletedProcess(args,0)
            with patch.object(common.subprocess,"run",side_effect=capture),patch.object(common.time,"sleep"):
                common.screenshot(path)
            self.assertEqual(len(calls),2)
            self.assertEqual(path.read_bytes(),valid)
            with patch.object(common.subprocess,"run",side_effect=lambda args,stdout,**kwargs:subprocess.CompletedProcess(args,1)),patch.object(common.time,"sleep"):
                with self.assertRaisesRegex(RuntimeError,"attempt 3"):common.screenshot(Path(t)/"bad.png")
            self.assertFalse((Path(t)/"bad.png").exists())

    def test_starter_roads_exact_eligible_ids(self):
        route={"v1":True,"road_art_available":True,"hidden_road":True,"road_research_locked":True,"footpath":True,"cards":2,"matched_ids":["BLD-920001","BLD-000751"],"forbidden_visible":0,"gallery_cards":0}
        self.assertTrue(common.valid_starter_roads(route))
        for bad in ({"cards":1},{"matched_ids":["BLD-920001","BLD-000038"]},{"matched_ids":["BLD-920001","BLD-920001"]},{"matched_ids":None},{"road_research_locked":False},{"forbidden_visible":1}):
            self.assertFalse(common.valid_starter_roads({**route,**bad}))

    def test_wait_for_rotation_before_tapping_play(self):
        portrait={"screen_geometry":{"window_px":[320,640]},"play":[238,70]}
        landscape={"screen_geometry":{"window_px":[640,320]},"play":[477,98]}
        self.assertFalse(common.landscape_home(portrait))
        self.assertTrue(common.landscape_home(landscape))
        self.assertFalse(common.landscape_home({**landscape,"play":[640,42]}))
        self.assertFalse(common.landscape_home({"play":[0,1]}))

class InstallTests(unittest.TestCase):
    def run_case(self, size, pm_output, push_failure=False):
        with tempfile.TemporaryDirectory() as temp:
            root=Path(temp);apk=root/"test.apk";apk.write_bytes(b"abc")
            outputs=[]
            def shell(*args,**kwargs):
                outputs.append(args)
                if args[:2]==('df','/data'):return 'test disk'
                if args[:2]==('wc','-c'):return str(size)+' /data/local/tmp/apk'
                if args[:2]==('pm','install'):return pm_output
                if args[:2]==('pm','path'):return 'package:/data/app/test.apk'
                if args[:2]==('rm','-f'):return ''
                raise AssertionError(args)
            with patch.object(common,'shell',side_effect=shell),patch.object(common,'adb') as adb:
                if push_failure:adb.side_effect=subprocess.TimeoutExpired('adb push',600)
                if size==3 and pm_output=='Success' and not push_failure:
                    smoke.install_checked_apk(apk,root)
                    self.assertTrue(json.loads((root/'install.json').read_text())['ok'])
                    self.assertEqual(adb.call_args.args[0],'push')
                else:
                    with self.assertRaises((RuntimeError,subprocess.TimeoutExpired)):
                        smoke.install_checked_apk(apk,root)
                    self.assertFalse(json.loads((root/'install.json').read_text())['ok'])
                self.assertEqual(outputs[-1][:2],('rm','-f'))
    def test_success(self):self.run_case(3,'Success')
    def test_wrong_transfer(self):self.run_case(2,'Success')
    def test_pm_failure(self):self.run_case(3,'Failure [INSTALL_FAILED_INVALID_APK]')
    def test_push_timeout(self):self.run_case(3,'Success',True)
    def test_stream_predicate(self):
        base={'scene':'native_canonical_preview','canonical_extension':True,'workforce_extension':True,'population':5,'day':1,'pending_days':0,'ids':['1','2','3','4','5'],'names':['Ananya','Ishita','Kavya','Mira','Om'],'terrain_chunks':1,'terrain_expected':1,'terrain_pending':0,'terrain_matches_plan':True,'visual_nodes':1,'renderer':'gl_compatibility','os':'Android','hash':'a'*64}
        self.assertTrue(smoke.valid_founders(base,1))
        for bad in [{'terrain_pending':1},{'terrain_expected':10,'terrain_chunks':10},{'terrain_chunks':0},{'terrain_matches_plan':False},{'visual_nodes':0}]:
            self.assertFalse(smoke.valid_founders({**base,**bad},1))

class RuntimeMatrixTests(unittest.TestCase):
    def test_actual_planet_map_navigation(self):
        good={"seed":"20261227","map_visible":True,"expanded":True,"hidden_3d":True,"texture":[1000,500],"center":[.5,.5],"camera":[.1465,.807],"accepted_points":0,"zoom":1.6,"chunks":25,"sequence":4}
        self.assertTrue(common.valid_map_state(good,True,True,3))
        for bad in ({"hidden_3d":False},{"texture":[999,500]},{"accepted_points":-1},{"center":[1.2,.5]},{"zoom":9},{"sequence":3},{"chunks":0}):
            self.assertFalse(common.valid_map_state({**good,**bad},True,True,3))
        self.assertTrue(common.same_map_view(good,{**good,"center":[.65,.5],"zoom":2.0}))
        self.assertFalse(common.same_map_view(good,{**good,"accepted_points":1}))
        self.assertFalse(common.same_map_view(good,{**good,"camera":[.2,.8]}))
        virtual={**good,"world_contract":"originfall.virtual_square.v2","world_size_km":[1500,1500],
                 "texture":[256,256],"render_window_km":12,"coarse_loaded":36,"coarse_requested":36,
                 "coarse_bounds_m":[494000,494000,506000,506000]}
        self.assertTrue(common.valid_map_state(virtual,True,True,3))
        for bad in ({"render_window_km":16},{"coarse_loaded":35},{"texture":[1000,500]},
                    {"coarse_bounds_m":[494000,494000,508000,506000]},
                    {"coarse_bounds_m":[-2000,0,10000,12000]}):
            self.assertFalse(common.valid_map_state({**virtual,**bad},True,True,3))
    def test_split_startup_receipt_is_exact_and_cannot_override_acceptance(self):
        primary={"schema":1,"ok":True,"actual_menu":True,"world_seed":"20261227","os":"Android","renderer":"gl_compatibility","world_contract":common.VIRTUAL_CONTRACT,"world_size_km":[1500,1500],"virtual_window":{"render_window_km":12,"coarse_loaded":36,"coarse_requested":36,"coarse_pending":0,"coarse_bounds_m":[494000,494000,506000,506000]}}
        diagnostic={"schema":1,"world_elapsed_ms":4000,"settled_ms":2000,"max_chunk_apply_ms":8,"max_decoration_apply_ms":4,"process_frame_samples":32,"p95_process_frame_ms":70.0,"static_memory_bytes":100000000,"static_memory_peak_bytes":150000000,"engine":"4.8-stable (official)","virtual_window_diagnostics":{"coarse_sector_m":2000,"coarse_triangles":18432,"coarse_max_upload_usec":4000,"coarse_publications":36,"coarse_evictions":0}}
        full=common.reconstruct_startup_report(primary,diagnostic)
        self.assertTrue(common.valid_virtual_window({**full,**full["virtual_window"]}))
        self.assertEqual(full["static_memory_peak_bytes"],150000000)
        self.assertEqual(full["virtual_window"]["coarse_triangles"],18432)
        for bad in [{**diagnostic,"ok":False},{**diagnostic,"virtual_window_diagnostics":{**diagnostic["virtual_window_diagnostics"],"coarse_loaded":0}},{k:v for k,v in diagnostic.items() if k!="engine"}]:
            with self.assertRaises(RuntimeError):common.reconstruct_startup_report(primary,bad)
        with self.assertRaises(RuntimeError):common.reconstruct_startup_report({**primary,"engine":"wrong"},diagnostic)
    def test_actual_weather_receipt(self):
        state={"day":1,"hash":"a"*64}
        good={"schema":1,"day":1,"hash":"a"*64,"source":"","x":0,"y":0,"temperature_deci_c":197,"rainfall_mm":10,"wind_kmh":15,"drought":False,"storm":False,"heat_exposure":0,"cold_exposure":0,"particles":160,"queries":2,"state_sequence":7}
        self.assertTrue(smoke.valid_weather(good,state,min_sequence=6))
        for bad in ({"rainfall_mm":-1},{"drought":True},{"rainfall_mm":0},{"wind_kmh":96},{"state_sequence":6},{"temperature_deci_c":True},{"hash":"b"*64},{"particles":421}):
            self.assertFalse(smoke.valid_weather({**good,**bad},state,min_sequence=6))
        self.assertTrue(smoke.valid_weather({**good,"rainfall_mm":0,"particles":0,"drought":True},state))
        self.assertFalse(smoke.valid_weather({**good,"rainfall_mm":0,"particles":0,"storm":True},state))
    def test_mapped_native_receipt(self):
        state={"scene":mapped.SCENE,"canonical_extension":True,"workforce_extension":True,"population":5,"day":1,"pending_days":0,"ids":["1","2","3","4","5"],"names":["Ananya","Ishita","Kavya","Mira","Om"],"terrain_expected":4,"terrain_pending":0,"terrain_matches_plan":True,"visual_nodes":1,"renderer":"gl_compatibility","os":"Android","hash":"a"*64,"geographic":{"bound":True,"validating":False,"source_digest":mapped.SOURCE,"planet_seed":mapped.SEED,"mapped_chunks":9}}
        self.assertTrue(mapped.valid_mapped(state,1))
        for bad in ({"mapped_chunks":8},{"planet_seed":"1"},{"source_digest":"b"*64},{"validating":True}):
            self.assertFalse(mapped.valid_mapped({**state,"geographic":{**state["geographic"],**bad}},1))
    def test_expanded_relief_receipt(self):
        source="b"*64
        state={"scene":mapped.SCENE,"canonical_extension":True,"workforce_extension":True,"population":5,"day":1,"pending_days":0,"ids":["1","2","3","4","5"],"names":["Ananya","Ishita","Kavya","Mira","Om"],"terrain_expected":4,"terrain_pending":0,"terrain_matches_plan":True,"visual_nodes":1,"renderer":"gl_compatibility","os":"Android","hash":"a"*64,"geographic":{"bound":True,"validating":False,"source_digest":source,"planet_seed":mapped.SEED,"mapped_chunks":25}}
        self.assertTrue(mapped.valid_mapped(state,1,source,25))
        self.assertFalse(mapped.valid_mapped(state,1))
        receipt={"day":1,"hash":"a"*64,"state_sequence":9,"source_digest":source,"sample_count":6561,"grid_sha256":"c"*64,"rendered_chunks":4,"triangles":2048,"min_m":-8.0,"max_m":50.0}
        self.assertTrue(mapped.valid_relief(receipt,state,8,source,6561))
        self.assertFalse(mapped.valid_relief(receipt,state,8,source,2401))
        self.assertFalse(mapped.valid_relief(receipt,state,9,source,6561))
        self.assertFalse(mapped.valid_relief({**receipt,"triangles":2560},state,8,source,6561))
    def test_actual_relief_receipt(self):
        state={"day":1,"hash":"a"*64,"terrain_expected":4}
        receipt={"day":1,"hash":"a"*64,"source_digest":mapped.SOURCE,"grid_sha256":"b"*64,"state_sequence":7,"sample_count":2401,"min_m":-10.0,"max_m":12.0,"rendered_chunks":4,"triangles":2048}
        self.assertTrue(mapped.valid_relief(receipt,state))
        self.assertFalse(mapped.valid_relief(receipt,state,7))
        for bad in ({"sample_count":2400},{"triangles":8},{"min_m":12.0},{"max_m":float("nan")},{"rendered_chunks":5},{"hash":"c"*64},{"grid_sha256":"invalid"}):
            self.assertFalse(mapped.valid_relief({**receipt,**bad},state))
    def test_exact_checkpoint_receipt(self):
        h="a"*64
        good={"day":1,"hash":h,"sequence":8,"checkpoint_receipt":{"generation":"2","day":1,"pending_days":0,"hash":h}}
        self.assertTrue(smoke.valid_checkpoint(good,1,h,7))
        for wrong in ({**good,"sequence":7},{**good,"checkpoint_receipt":{}},{**good,"checkpoint_receipt":{**good["checkpoint_receipt"],"hash":"b"*64}}):
            self.assertFalse(smoke.valid_checkpoint(wrong,1,h,7))
    def test_only_known_systemui_fullscreen_education(self):
        xml='<hierarchy><node package="com.android.systemui" text="Viewing full screen"/><node package="com.android.systemui" text="Got it" enabled="true" bounds="[475,166][546,214]"/></hierarchy>'
        self.assertEqual(common.immersive_education_button(xml),[510,190])
        self.assertEqual(common.immersive_education_button(xml.replace("Got it","GOT IT")),[510,190])
        self.assertIsNone(common.immersive_education_button(xml.replace("com.android.systemui","com.originfall.preview")))
        self.assertIsNone(common.immersive_education_button(xml.replace("Viewing full screen","Permission request")))
        self.assertIsNone(common.immersive_education_button(xml.replace("enabled=\"true\"","enabled=\"false\"")))
    def test_emulator_only_immersive_setup_and_restore(self):
        with patch.object(common,"getprop",return_value="0"),patch.object(common,"shell") as sh:
            with self.assertRaises(RuntimeError):common.prepare_ci_immersive_confirmation(35)
            sh.assert_not_called()
        with patch.object(common,"getprop",return_value="1"),patch.object(common,"shell",side_effect=["null","","confirmed",""]) as sh:
            receipt=common.prepare_ci_immersive_confirmation(35)
            self.assertEqual(receipt,{"previous":"null","verified":"confirmed"})
            common.restore_ci_immersive_confirmation(receipt)
            self.assertEqual(sh.call_args_list[-1].args,("settings","delete","secure","immersive_mode_confirmations"))
        with patch.object(common,"getprop",return_value="0"),patch.object(common,"shell") as sh:
            with self.assertRaises(RuntimeError):common.prepare_ci_immersive_confirmation(24)
            sh.assert_not_called()
        with patch.object(common,"getprop",return_value="1"),patch.object(common,"shell",side_effect=["null","","confirmed",""]) as sh:
            receipt=common.prepare_ci_immersive_confirmation(24)
            self.assertEqual(receipt,{"previous":"null","verified":"confirmed"})
            common.restore_ci_immersive_confirmation(receipt)
            self.assertEqual(sh.call_args_list[-1].args,("settings","delete","secure","immersive_mode_confirmations"))
        with patch.object(common,"shell") as sh:
            self.assertIsNone(common.prepare_ci_immersive_confirmation(23))
            sh.assert_not_called()
    def test_pid_logcat_recovers_transient_read_without_inventing_markers(self):
        ours='12-28 20:47:15.713  3314  3439 I godot : ORIGINFALL_NATIVE_STATE {"day":1}'
        other='12-28 20:47:15.721  1250  3993 W PlatformConfigurator : unrelated'
        with patch.object(common,"_pid_filter_supported",None),patch.object(common,"getprop",return_value="35"),patch.object(common,"adb",side_effect=[RuntimeError("adb logcat failed (255)"),ours+"\n"+other]) as adb_mock,patch.object(common.time,"sleep"):
            self.assertEqual(common.logs_for_pid("3314"),ours)
            self.assertIn("--pid=3314",adb_mock.call_args_list[0].args)
            self.assertEqual(common.markers(ours,"ORIGINFALL_NATIVE_STATE "),[{"day":1}])
        with patch.object(common,"_pid_filter_supported",None),patch.object(common,"getprop",return_value="24"),patch.object(common,"adb",side_effect=[RuntimeError("transient"),ours+"\n"+other]) as adb_mock,patch.object(common.time,"sleep"):
            self.assertEqual(common.logs_for_pid("3314"),ours)
            self.assertNotIn("--pid=3314",adb_mock.call_args_list[0].args)
        with patch.object(common,"_pid_filter_supported",True),patch.object(common,"adb",side_effect=RuntimeError("unavailable")) as adb_mock,patch.object(common.time,"sleep"):
            with self.assertRaises(RuntimeError):common.logs_for_pid("3314")
            self.assertEqual(adb_mock.call_count,3)
    def test_actual_png_world_band_parser(self):
        def chunk(tag,data):
            return struct.pack(">I",len(data))+tag+data+struct.pack(">I",zlib.crc32(tag+data)&0xffffffff)
        width=4;height=4
        rows=[b"\x00"+bytes([0,0,0,255, 0,0,0,255, 20,40,20,255, 20,40,20,255]) for _ in range(height)]
        png=b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",width,height,8,6,0,0,0))+chunk(b"IDAT",zlib.compress(b"".join(rows)))+chunk(b"IEND",b"")
        with tempfile.TemporaryDirectory() as tmp:
            path=Path(tmp)/"screen.png";path.write_bytes(png)
            m=common.screenshot_world_pixels(path)
            self.assertEqual(m["pixels"],8);self.assertEqual(m["exact_black_fraction"],.5)
            self.assertEqual(m["median_luma"],0)
            path.write_bytes(b"bad")
            with self.assertRaises(ValueError):common.screenshot_world_pixels(path)
    def test_launcher_receipts(self):
        self.assertFalse(common.launch_failed("Starting: Intent{...}\nStatus: ok\nActivity: ..."))
        self.assertTrue(common.launch_failed("Error type 3\nError: Activity class does not exist."))
        self.assertTrue(common.launch_failed("Status: timeout"))
    def test_all_advertised_attempts_and_nonzero_failure(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            fake=root/"python3"
            fake.write_text("#!/bin/sh\nprintf '%s\\n' \"$*\" >> \"$MATRIX_RECEIPT\"\ncase \"$*\" in *arm64-v8a*) exit 3;; esac\nexit 0\n")
            fake.chmod(0o755)
            env=dict(os.environ,PATH=str(root)+os.pathsep+os.environ["PATH"],MATRIX_RECEIPT=str(root/"calls"))
            script=Path(__file__).with_name("run_android_runtime_matrix.sh")
            result=subprocess.run(["bash",str(script),"30",str(root/"apk"),str(root/"out")],env=env,check=False)
            self.assertEqual(result.returncode,1)
            lines=(root/"calls").read_text().splitlines()
            self.assertEqual(len(lines),3)
            self.assertIn("x86_64",lines[0])
            self.assertIn("arm64-v8a",lines[1])
            self.assertIn("armeabi-v7a",lines[2])
            (root/"calls").unlink()
            result=subprocess.run(["bash",str(script),"24",str(root/"apk"),str(root/"out")],env=env,check=False)
            self.assertEqual(result.returncode,0)
            self.assertEqual(len((root/"calls").read_text().splitlines()),1)
            (root/"calls").unlink()
            result=subprocess.run(["bash",str(script),"35",str(root/"apk"),str(root/"out")],env=env,check=False)
            self.assertEqual(result.returncode,1)
            self.assertEqual(len((root/"calls").read_text().splitlines()),1)
            self.assertIn("arm64-v8a",(root/"calls").read_text())
            self.assertNotIn("allow-unsupported-translated",(root/"calls").read_text())

if __name__=='__main__':unittest.main()
