#!/usr/bin/env python3
"""Strict citizen-follow wire protocol and real tap ordering regression."""
import copy
import json
from pathlib import Path
import sys
import unittest
from unittest.mock import patch

import smoke_android_preview as smoke

ID = "camp-07"
WINDOW = {"window":[640,320],"window_origin":[0,0]}

def records():
    return [
        {"schema":1,"sequence":1,"state":"ready","id":ID,"point":[320,180],"resident_count":30,
         "candidate_count":2100,"tested_points":2,"margin_px":1,"paused":True,"settled":True,
         "planning_closed":True,"catalog_closed":True,"zoom_before":38.0,**WINDOW},
        {"schema":1,"sequence":2,"state":"following","id":ID,"profile_id":ID,"zoom":12.0,
         "target_error_m":0.0,"camera_offset_error_m":0.0,"camera_alignment":1.0,"paused":True,
         "button_visible":True,"resident_label_visible":True,"stop":[315,104],"stop_bounds":[225,80,405,128],
         "stop_px_height":48,"stop_px_width":180,**WINDOW},
        {"schema":1,"sequence":3,"state":"stopped","id":ID,"follow_id":"","button_hidden":True,
         "profile_visible":True,"profile_close":[608,84],"paused":True,**WINDOW},
        {"schema":1,"sequence":4,"state":"closed","id":ID,"follow_id":"","button_hidden":True,
         "profile_hidden":True,"paused":True,"map_sequence_floor":7},
    ]

def wire(rows):
    return "\n".join("12-30 00:00:00.000  123  456 I godot : "+smoke.FOLLOW_MARKER+json.dumps(r,separators=(",",":")) for r in rows)

class CampPresenceReceipts(unittest.TestCase):
    def receipt(self, individuals):
        import hashlib
        ids=[f"camp-{n:02d}" for n in range(1,31)]
        return {"men":10,"women":20,"actors":individuals,"visible_residents":30,"branches":54,
                "resident_ids_sha256":hashlib.sha256(json.dumps(ids,separators=(",",":")).encode()).hexdigest(),
                "fire":True,"firelight":False,"flag_meshes":1,"flag_triangles":36,"build":True,
                "citizen_lod":{"individual_actors":individuals,"crowd_instances":30-individuals,"visible_total":30,
                               "fallback_instances":0,"desired_individuals":individuals,"desired_crowd":30-individuals,"individual_close":4}}

    def test_exact_animated_and_batched_residents(self):
        self.assertTrue(smoke.valid_camp_presence(self.receipt(12)))
        self.assertTrue(smoke.valid_camp_presence(self.receipt(30)))
        self.assertFalse(smoke.valid_camp_presence(self.receipt(20)))

    def test_reject_missing_residents_placeholders_and_wrong_ids(self):
        for key,value in [("visible_residents",29),("actors",30),("resident_ids_sha256","0"*64),("build",False),("firelight",True),("flag_meshes",2),("flag_triangles",65),("flag_triangles",True)]:
            row=self.receipt(12);row[key]=value
            self.assertFalse(smoke.valid_camp_presence(row),key)
        for key,value in [("crowd_instances",17),("visible_total",29),("fallback_instances",1),("desired_crowd",17),("individual_actors",True),("individual_close",5)]:
            row=self.receipt(12);row["citizen_lod"][key]=value
            self.assertFalse(smoke.valid_camp_presence(row),key)

class FollowReceipts(unittest.TestCase):
    def rejected(self, rows, match=""):
        with self.assertRaisesRegex(RuntimeError,match):smoke.follow_markers(wire(rows))

    def test_exact_sequence(self):
        rows=records()
        self.assertEqual(smoke.follow_markers(wire(rows)),rows)
        self.assertEqual(smoke.follow_markers(wire(rows[:2])),rows[:2])

    def test_missing_duplicate_reordered(self):
        rows=records()
        for broken in ([rows[1]], rows[:1]+rows[2:], rows[:2]+[rows[1]]+rows[2:], [rows[0],rows[2],rows[1],rows[3]]):
            with self.subTest(broken=broken):self.rejected(broken,"receipt")

    def test_wrong_citizen_profile_and_scope(self):
        for i,key,val in ((1,"id","camp-08"),(1,"profile_id","camp-08"),(0,"paused",False),
                          (2,"id","camp-08"),(0,"id","../x"),(0,"id",None)):
            rows=records();rows[i][key]=val
            with self.subTest(i=i,key=key):self.rejected(rows)

    def test_real_pick_and_bounds(self):
        for key,val in (("point",[640,180]),("point",[True,180]),("candidate_count",12001),
                        ("resident_count",29),("tested_points",31),("margin_px",0),("settled",False),
                        ("window",[320,640]),("planning_closed",False),("zoom_before",12)):
            rows=records();rows[0][key]=val
            with self.subTest(key=key):self.rejected(rows,"world-pick")

    def test_close_camera_and_stop_accessible(self):
        for key,val in (("zoom",13),("zoom",4.9),("target_error_m",.15),("camera_offset_error_m",.11),
                        ("camera_alignment",.98),("stop_px_height",46),("stop_px_width",159),("resident_label_visible",False),
                        ("stop_bounds",[50,60,90,108]),("stop",[20,20]),("button_visible",False),
                        ("window",[960,600]),("window_origin",[100,0])):
            rows=records();rows[1][key]=val
            with self.subTest(key=key):self.rejected(rows,"track")

    def test_manual_stop_and_close_strict(self):
        for i,key,val in ((2,"follow_id",ID),(2,"button_hidden",False),(2,"profile_visible",False),
                          (2,"profile_close",[700,200]),(3,"profile_hidden",False),(3,"follow_id",ID),(3,"map_sequence_floor",0)):
            rows=records();rows[i][key]=val
            with self.subTest(i=i,key=key):self.rejected(rows)

    def test_fail_closed_error_oversize_and_invalid_json(self):
        self.rejected([{"schema":1,"sequence":1,"state":"error","reason":"no_unobstructed_rendered_citizen"}],"world pick failed")
        rows=records();rows[0]["junk"]="x"*1000
        self.rejected(rows,"Overlong")
        rows=records();rows[0]["junk"]="unexpected"
        self.rejected(rows,"receipt fields")
        for raw in ('{"schema":1,"schema":1}', '{"state":', '{"x":NaN}'):
            with self.subTest(raw=raw):
                with self.assertRaises(RuntimeError):smoke.follow_markers(smoke.FOLLOW_MARKER+raw)

    def test_actual_smoke_contacts_exact_receipts(self):
        rows=records()
        def observe(pid,marker,deadline,predicate):
            self.assertEqual(pid,"123")
            self.assertEqual(marker,smoke.FOLLOW_MARKER)
            row=next(x for x in rows if predicate(x))
            return row
        with patch.object(smoke,"find_marker",side_effect=observe),patch.object(smoke,"tap") as tap,patch.object(smoke,"screenshot") as shot:
            result=smoke.verify_citizen_follow("123",Path("/tmp/qa"))
            self.assertEqual([arg.args[0] for arg in tap.call_args_list],[rows[0]["point"],rows[1]["stop"],rows[2]["profile_close"]])
            self.assertEqual(result["closed"],rows[3])
            shot.assert_called_once_with(Path("/tmp/qa/citizen_follow_close.png"))

    def test_post_follow_map_requires_fresh_sequence(self):
        core={"seed":"20261227","map_visible":False,"expanded":False,"hidden_3d":False,"texture":[256,256],
              "world_contract":smoke.VIRTUAL_CONTRACT,"world_size_km":[500,500],"render_window_km":12,
              "coarse_loaded":36,"coarse_requested":36,"coarse_bounds_m":[244000,244000,256000,256000],
              "chunks":25,"center":[.5,.5],"camera":[.5,.5],"zoom":1.0,"accepted_points":0,
              "buttons":{"World map":[457,27]},"sequence":7}
        fresh=dict(core,sequence=8)
        with patch.object(smoke,"find_marker") as marker,patch.object(smoke,"tap") as tap:
            def observe(pid,tag,deadline,predicate):
                self.assertFalse(predicate(core))
                self.assertTrue(predicate(fresh))
                return fresh
            marker.side_effect=observe
            tap.side_effect=RuntimeError("stop after initial selector")
            with self.assertRaisesRegex(RuntimeError,"initial selector"):
                smoke.verify_actual_planet_map("123",Path("/tmp"),7)
            tap.assert_called_once_with(fresh["buttons"]["World map"])

    def test_catalog_close_required_for_android(self):
        rows=records();rows[0]["catalog_closed"]=False
        with patch.object(smoke,"find_marker",return_value=rows[0]),patch.object(smoke,"tap") as tap:
            with self.assertRaisesRegex(RuntimeError,"catalog-close"):smoke.verify_citizen_follow("123",Path("/tmp"))
            tap.assert_not_called()


if __name__=="__main__":
    if len(sys.argv)==3 and sys.argv[1]=="--godot-log":
        rows=smoke.follow_markers(Path(sys.argv[2]).read_text(encoding="utf-8"))
        if [r["state"] for r in rows]!=list(smoke.FOLLOW_STATES):raise SystemExit("Incomplete actual Godot citizen-follow receipt")
        print("ANDROID_FOLLOW_HOST_WIRE_QA",json.dumps({"records":len(rows),"failures":0,"id":rows[0]["id"],
            "close_zoom":rows[1]["zoom"],"stop_px_height":rows[1]["stop_px_height"],"window":rows[0]["window"]}))
    else:
        unittest.main()
