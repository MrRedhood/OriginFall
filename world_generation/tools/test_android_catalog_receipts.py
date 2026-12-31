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
    if len(sys.argv)==3 and sys.argv[1]=="--godot-log":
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
