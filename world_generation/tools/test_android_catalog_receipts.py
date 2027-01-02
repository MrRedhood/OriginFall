#!/usr/bin/env python3
"""Host-only framing/transport regressions; not emulator performance evidence."""
import hashlib
import json
import unittest
from unittest.mock import patch
import time
import sys
import re
from pathlib import Path

import smoke_android_preview as smoke


def line(marker, data):
    return "12-30 17:30:53.118 2746 2764 I godot : " + marker + json.dumps(data,separators=(",",":"),ensure_ascii=False)


def receipt(sequence, ids, state="All"):
    # Mirrors the transport format, not the catalog eligibility implementation.
    parts = [ids[i:i+smoke.CATALOG_IDS_PER_PART] for i in range(0,len(ids),smoke.CATALOG_IDS_PER_PART)]
    rows = [line(smoke.CATALOG_IDS_MARKER,{"schema":1,"sequence":sequence,"index":i,"parts":len(parts),"ids":part})
            for i,part in enumerate(parts)]
    header = {"schema":1,"sequence":sequence,"state":state,"ids_count":len(ids),"ids_parts":len(parts),
              "ids_sha256":hashlib.sha256(json.dumps(ids,separators=(",",":"),ensure_ascii=False).encode()).hexdigest()}
    if state!="closed":
        header["cards"]=len(ids)
    rows.append(line(smoke.CATALOG_MARKER,header))
    return rows


class CatalogReceipts(unittest.TestCase):
    def test_full_catalog_order_and_exact_starter_roads(self):
        ids = [f"BLD-{i:06d}" for i in range(2360)]
        rows = receipt(1,ids) + receipt(2,["BLD-000751","BLD-920001"],"Roads") + receipt(3,[],"closed")
        actual = smoke.catalog_markers("\n".join(rows))
        self.assertEqual([r["matched_ids"] for r in actual],[ids,["BLD-000751","BLD-920001"],[]])
        self.assertTrue(all(len(x.split(" : ",1)[1].encode())<=950 for x in rows))

    def test_uncommitted_parts_are_not_complete(self):
        rows = receipt(1,[f"BLD-{i:06d}" for i in range(77)])
        self.assertEqual(smoke.catalog_markers("\n".join(rows[:-1])),[])
        self.assertEqual(len(smoke.catalog_markers("\n".join(rows))),1)

    def test_truncated_legacy_packet_and_malformed_json_are_errors(self):
        # The archived API24 receipt had exactly this format: 77 IDs in one
        # unframed ORIGINFALL_CATALOG line, truncated in the middle of an ID.
        old = line(smoke.CATALOG_MARKER,{"cards":77,"matched_ids":[f"BLD-{i:06d}" for i in range(77)]})
        truncated = old[:old.index(smoke.CATALOG_MARKER)+1023]
        with self.assertRaises(RuntimeError):smoke.catalog_markers(truncated)
        for marker in (smoke.CATALOG_MARKER,smoke.CATALOG_IDS_MARKER):
            with self.assertRaises(RuntimeError):smoke.catalog_markers(marker+'{"schema":1')

    def test_missing_duplicate_foreign_and_post_commit_parts_are_errors(self):
        rows = receipt(1,[f"BLD-{i:06d}" for i in range(77)])
        invalid = [rows[1:], [rows[0]]+rows, rows[:-2]+[rows[-1]], rows[:-2]+[rows[-2].replace('"sequence":1','"sequence":2'),rows[-1]],rows+rows[:1],rows+rows[-1:], receipt(2,["ID"])+rows, receipt(2,["ID"])[:1]+rows]
        for bad in invalid:
            with self.subTest(bad=bad):
                with self.assertRaises(RuntimeError):smoke.catalog_markers("\n".join(bad))

    def test_valid_json_corruption_is_rejected(self):
        rows = receipt(1,[f"BLD-{i:06d}" for i in range(77)])
        # Replace a valid ID (same size), alter count, introduce duplicate
        # ID, or try to override the reconstructed field. No accepted receipt.
        invalid = [
            [rows[0].replace("BLD-000000","BLD-999999")]+rows[1:],
            rows[:-1]+[rows[-1].replace('"ids_count":77','"ids_count":76')],
            [rows[0].replace("BLD-000001","BLD-000000")]+rows[1:],
            rows[:-1]+[rows[-1][:-1]+',"matched_ids":[]}'],
            [rows[0].replace('"parts":3','"parts":4')]+rows[1:],
            [rows[0].replace('"index":0','"index":-1')]+rows[1:],
            [rows[0][:-1]+',"index":1}']+rows[1:],
        ]
        for bad in invalid:
            with self.subTest(bad=bad):
                with self.assertRaises(RuntimeError):smoke.catalog_markers("\n".join(bad))

    def test_shared_find_marker_returns_only_complete_selected_state(self):
        rows = receipt(1,[f"BLD-{i:06d}" for i in range(77)]) + receipt(2,["BLD-000751","BLD-920001"],"Roads")
        with patch.object(smoke,"pid",return_value="2746"), patch.object(smoke,"logs_for_pid",return_value="\n".join(rows)):
            actual = smoke.find_marker("2746",smoke.CATALOG_MARKER,time.monotonic()+1,lambda row:row["state"]=="Roads")
        self.assertEqual(actual["matched_ids"],["BLD-000751","BLD-920001"])

    def test_explicit_producer_failure_not_ignored(self):
        with self.assertRaises(RuntimeError):smoke.catalog_markers(smoke.CATALOG_ERROR_MARKER+'{"sequence":1}')


class CatalogPhysicalNavigation(unittest.TestCase):
    @staticmethod
    def nav(action,scroll,point,mode="dock"):
        return {"mode":mode,"action":action,"point":point,"scroll":scroll,"window":[640,320],"origin":[0,0]}

    def test_only_observed_physical_dock_tickets(self):
        valid=self.nav("next",0,[612,286])
        self.assertTrue(smoke.valid_catalog_navigation(valid))
        for broken in ({"roads":[612,286]}, {**valid,"point":[641,286]},
                       {**valid,"point":[True,286]}, {**valid,"mode":"tabs"},
                       {**valid,"scroll":-1}, {**valid,"action":"teleport"},
                       {**valid,"origin":[613,0]}, {**valid,"window":[320,640]}):
            with self.subTest(broken=broken):
                self.assertFalse(smoke.valid_catalog_navigation(broken))

    def test_actual_road_flow_pages_dock_and_rejects_stale_receipts(self):
        from tempfile import TemporaryDirectory
        ids=["BLD-000001","BLD-000751","BLD-920001"]
        common={"v1":True,"cards":3,"live":3,"expected_unlocked":3,"houses":1,
                "expected_houses":1,"gallery_cards":0,"forbidden_visible":0,
                "catalog_total":153,"tiles":3,"matched_ids":ids,"swipe":[460,200,210,200]}
        opened={**common,"state":"All","sequence":1}
        moved={**common,"state":"scrolled","sequence":2,"navigation":self.nav("next",0,[612,286])}
        page={**common,"state":"scrolled","sequence":3,"navigation":self.nav("roads",360,[534,286])}
        roads={"state":"Roads","sequence":4,"v1":True,"road_art_available":True,
               "hidden_road":True,"road_research_locked":True,"footpath":True,"cards":2,
               "matched_ids":["BLD-000751","BLD-920001"],"forbidden_visible":0,
               "gallery_cards":0,"close":[480,126]}
        closed={"state":"closed","sequence":5}
        def run(events):
            receipts=iter(events)
            def next_marker(_process,marker,_deadline,condition):
                self.assertEqual(marker,smoke.CATALOG_MARKER)
                row=next(receipts)
                if row["sequence"]>1:
                    self.assertFalse(condition({**row,"sequence":row["sequence"]-1}),
                                     "Previous same-state sequence must not satisfy physical action")
                self.assertTrue(condition(row))
                return row
            with TemporaryDirectory() as d, patch.object(smoke,"find_marker",side_effect=next_marker), patch.object(smoke,"tap") as tapped, patch.object(smoke,"shell") as shell, patch.object(smoke,"screenshot"):
                result=smoke.verify_build_catalog("2746",Path(d),{"build_button":[80,286]})
                self.assertEqual([c.args[0] for c in tapped.call_args_list],[[80,286],[612,286],[534,286],[480,126]])
                shell.assert_called_once_with("input","swipe",460,200,210,200,550)
                self.assertEqual(result["roads"]["matched_ids"],["BLD-000751","BLD-920001"])
        run([opened,moved,page,roads,closed])
        # A newly published but unmoved dock is not evidence of paging.
        with TemporaryDirectory() as d, patch.object(smoke,"find_marker",side_effect=[opened,moved,{**page,"navigation":self.nav("roads",0,[534,286])}]), patch.object(smoke,"tap"), patch.object(smoke,"shell"), patch.object(smoke,"screenshot"):
            with self.assertRaisesRegex(RuntimeError,"did not page"):
                smoke.verify_build_catalog("2746",Path(d),{"build_button":[80,286]})
        # Even a real Roads action cannot bless a stale filtered/forged
        # unlocked ID set when paging should preserve the All strip.
        with TemporaryDirectory() as d, patch.object(smoke,"find_marker",side_effect=[opened,moved,{**page,"matched_ids":["BLD-000038"]}]), patch.object(smoke,"tap"), patch.object(smoke,"shell"), patch.object(smoke,"screenshot"):
            with self.assertRaisesRegex(RuntimeError,"did not page"):
                smoke.verify_build_catalog("2746",Path(d),{"build_button":[80,286]})


    def test_direct_build_reveals_real_build_control_after_roads(self):
        from tempfile import TemporaryDirectory
        authority={"site_count":0,"stock_sha256":"0"*64}
        ready={**authority,"state":"ready","sequence":1,"catalog_closed":True,
               "planning_removed":True,"paused":True,"settled":True,
               "build_navigation":self.nav("previous",804,[28,286])}
        returned={**ready,"sequence":2,"button":[78,286],"build_navigation":self.nav("build",0,[78,286])}
        browsing={**authority,"state":"browsing","sequence":3,"card":[220,220],"definition":"BLD-000001"}
        opened={**authority,"state":"opened","sequence":4,"definition":"BLD-000001",
                "bounds":[100,20,630,300],"window":[640,320],"window_origin":[0,0],
                "close_px_height":48,"rotate_px_height":48,"build_label":"Build","preview_visible":True,
                "orientation":0,"rotate":[310,220]}
        rotated={**authority,"state":"rotated","sequence":5,"definition":"BLD-000001","orientation":90,
                 "site":[0,0],"move":[220,120]}
        moved={**authority,"state":"moved","sequence":6,"definition":"BLD-000001","orientation":90,
               "site":[1,1],"close":[480,126]}
        closed={**authority,"state":"closed","sequence":7,"preview_hidden":True}
        receipts=iter([ready,returned,browsing,opened,rotated,moved,closed])
        def next_marker(_process,marker,_deadline,condition):
            self.assertEqual(marker,"ORIGINFALL_PLANNING_STATE ")
            row=next(receipts)
            self.assertTrue(condition(row))
            return row
        with TemporaryDirectory() as d, patch.object(smoke,"find_marker",side_effect=next_marker), patch.object(smoke,"tap") as tapped, patch.object(smoke,"screenshot"):
            smoke.verify_city_planning("2746",Path(d))
            self.assertEqual([c.args[0] for c in tapped.call_args_list],[[28,286],[78,286],[220,220],[310,220],[220,120],[480,126]])
        with TemporaryDirectory() as d, patch.object(smoke,"find_marker",side_effect=[ready,{**returned,"stock_sha256":"1"*64}]), patch.object(smoke,"tap"), patch.object(smoke,"screenshot"):
            with self.assertRaisesRegex(RuntimeError,"did not page toward Build without mutation"):
                smoke.verify_city_planning("2746",Path(d))


class LauncherFocusRecovery(unittest.TestCase):
    ANR = ("    mCurrentFocus=Window{2e83126 u0 Application Not Responding: com.google.android.apps.nexuslauncher}\n"
           "    mFocusedApp=ActivityRecord{56bb0ec u0 com.originfall.preview/com.godot.game.GodotAppLauncher t8}\n")
    APP_FOCUS = ("    mCurrentFocus=Window{abcd u0 com.originfall.preview/com.godot.game.GodotApp}\n"
                 "    mFocusedApp=ActivityRecord{56bb0ec u0 com.originfall.preview/com.godot.game.GodotAppLauncher t8}\n")

    def test_exact_observed_launcher_anr_only(self):
        self.assertTrue(smoke.focused_ci_launcher_anr(self.ANR))
        self.assertTrue(smoke.focused_originfall(self.APP_FOCUS))
        for wrong in (self.APP_FOCUS, self.ANR.replace("com.google.android.apps.nexuslauncher","com.originfall.preview"),
                      self.ANR.replace("com.originfall.preview","com.other.app"), self.ANR+self.ANR,
                      self.ANR.replace("Application Not Responding:", "Permission Request:"), ""):
            self.assertFalse(smoke.focused_ci_launcher_anr(wrong))

    def test_bounded_real_recovery_verifies_same_process_and_app_focus(self):
        import tempfile
        with tempfile.TemporaryDirectory() as d, patch.object(smoke,"shell",side_effect=[self.ANR,self.ANR,"",self.APP_FOCUS]) as sh, patch.object(smoke,"pid",return_value="3318"), patch.object(smoke,"getprop",return_value="1"), patch.object(smoke,"screenshot") as shots:
            self.assertTrue(smoke.recover_ci_launcher_anr("3318",Path(d)))
            self.assertTrue((Path(d)/"ci-launcher-anr-before.txt").is_file())
            self.assertTrue((Path(d)/"ci-launcher-anr-after.txt").is_file())
            self.assertEqual(shots.call_count,2)
            sh.assert_any_call("am","force-stop","com.google.android.apps.nexuslauncher",timeout=15)

    def test_never_force_stop_physical_app_anr_or_changed_pid(self):
        import tempfile
        with tempfile.TemporaryDirectory() as d:
            for focus, prop, process in [(self.ANR,"0","3318"),(self.ANR,"1","9999"),(self.ANR.replace("com.google.android.apps.nexuslauncher","com.originfall.preview"),"1","3318")]:
                with patch.object(smoke,"shell",return_value=focus) as sh, patch.object(smoke,"getprop",return_value=prop), patch.object(smoke,"pid",return_value=process):
                    if "nexuslauncher" in focus:
                        with self.assertRaises(RuntimeError):smoke.recover_ci_launcher_anr("3318",Path(d))
                    else:
                        self.assertFalse(smoke.recover_ci_launcher_anr("3318",Path(d)))
                    self.assertEqual(sh.call_count,1)


if __name__=="__main__":
    if len(sys.argv)==3 and sys.argv[1]=="--godot-nav-log":
        log=Path(sys.argv[2]).read_text()
        events=smoke.catalog_markers(log)
        if len(events)<5 or [x["state"] for x in events]!=["All"]+["scrolled"]*(len(events)-3)+["Roads","closed"] or not smoke.valid_starter_roads(events[-2]):
            raise RuntimeError("Missing actual complete compact catalog navigation/roads/close receipts")
        scrolled=events[1:-2]
        for i,e in enumerate(scrolled):
            nav=e.get("navigation")
            if not smoke.valid_catalog_navigation(nav) or nav["mode"]!="dock" or e["matched_ids"]!=events[0]["matched_ids"]:
                raise RuntimeError("Actual physical dock ticket/unchanged build-card identities invalid")
            if i+1<len(scrolled):
                next_nav=scrolled[i+1]["navigation"]
                if not ((nav["action"]=="next" and next_nav["scroll"]>nav["scroll"]) or (nav["action"]=="previous" and next_nav["scroll"]<nav["scroll"])):
                    raise RuntimeError("Actual category dock did not page in observed direction")
        if scrolled[-1]["navigation"]["action"]!="roads":
            raise RuntimeError("Final observed category target is not the physical Roads button")
        print(f"ANDROID_CATALOG_NAV_WIRE_QA events={len(events)} pages={len(scrolled)-1} ids={len(events[0]['matched_ids'])} failures=0")
    elif len(sys.argv)==3 and sys.argv[1]=="--godot-log":
        log=Path(sys.argv[2]).read_text()
        events=smoke.catalog_markers(log)
        expected=re.findall(r"^PREVIEW_CATALOG_LOG_BYTES parts=(\d+) ids=(\d+)$",log,re.M)
        if len(events)!=1 or len(expected)!=1:
            raise RuntimeError("Missing exact host producer observation")
        parts,count=map(int,expected[0])
        event=events[0]
        if event["state"]!="All" or event["ids_parts"]+1!=parts or len(event["matched_ids"])!=count or count<153:
            raise RuntimeError("Actual Godot producer differs from Python consumer")
        print(f"ANDROID_CATALOG_WIRE_QA ids={count} records={parts} failures=0")
    else:
        unittest.main()
