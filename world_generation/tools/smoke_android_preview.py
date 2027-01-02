#!/usr/bin/env python3
"""Actual emulator execution of the exported menu→reference world, no physical-phone claims.

Fresh private CI emulator only; normal Android APK remains interactive. Input reaches the
real buttons via adb, using screen centers observed from the developer preview probe.
"""
import argparse
import json
import math
import hashlib
from pathlib import Path
import re
import struct
import zlib
import xml.etree.ElementTree as ET
import subprocess
import time

APP = "com.originfall.preview"

def adb(*args, timeout=30, check=True):
    p=subprocess.run(["adb",*map(str,args)],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=timeout,check=False)
    text=p.stdout.decode("utf-8",errors="replace").strip()
    if check and p.returncode:raise RuntimeError(f"adb {args[0]} failed ({p.returncode}): {text[-800:]}")
    return text

def shell(*args,timeout=30,check=True):
    return adb("shell",*args,timeout=timeout,check=check)

def getprop(prop):
    return shell("getprop",prop)

def pid():
    x=shell("pidof",APP,check=False)
    tokens=x.split()
    return tokens[0] if len(tokens)==1 and tokens[0].isdigit() else ""

_pid_filter_supported=None
def logs_for_pid(pid_value):
    # API28+ logcat supports a process filter; use it to avoid unrelated
    # Play-service log storms in newer CI guests. Retain the API24 exact
    # threadtime-PID fallback. Only a successful actual read supplies data.
    # https://android.googlesource.com/platform/system/core/+/refs/heads/pie-gsi/logcat/logcat.cpp
    global _pid_filter_supported
    if not isinstance(pid_value,str) or not pid_value.isdigit():raise ValueError("Invalid observed application PID")
    if _pid_filter_supported is None:
        try:_pid_filter_supported=int(getprop("ro.build.version.sdk"))>=28
        except (ValueError,RuntimeError,subprocess.TimeoutExpired):_pid_filter_supported=False
    broad=("logcat","-d","-v","threadtime","-t","4000")
    filtered=("logcat","-b","main","-b","crash","-d","-v","threadtime",f"--pid={pid_value}")
    attempts=(filtered,filtered,broad) if _pid_filter_supported else (broad,broad,("logcat","-d","-v","threadtime","-t","2000"))
    last_error=None
    for command in attempts:
        try:
            text=adb(*command,timeout=30)
            selected=[]
            for line in text.splitlines():
                parts=line.split()
                if len(parts)>=5 and parts[2]==pid_value:selected.append(line)
            return "\n".join(selected)
        except (RuntimeError,subprocess.TimeoutExpired) as exc:
            last_error=exc
            time.sleep(.2)
    raise RuntimeError(f"ADB logcat observation failed after {len(attempts)} bounded attempts: {last_error}")

def markers(lines, marker):
    found=[]
    for line in lines.splitlines():
        if marker not in line:continue
        try: found.append(json.loads(line.split(marker,1)[1].strip()))
        except json.JSONDecodeError as exc: raise RuntimeError(f"Incomplete {marker} log JSON: {line[-220:]}") from exc
    return found

CATALOG_MARKER = "ORIGINFALL_CATALOG "
CATALOG_IDS_MARKER = "ORIGINFALL_CATALOG_IDS "
CATALOG_ERROR_MARKER = "ORIGINFALL_CATALOG_ERROR "
CATALOG_IDS_PER_PART = 32
CATALOG_MAX_IDS = 100000
CATALOG_LOG_MAX_BYTES = 950

def catalog_markers(lines):
    """Reassemble exact ordered catalog IDs only after their final summary.

    A malformed/truncated JSON record, missing/duplicate/foreign part or
    content-digest mismatch remains a hard smoke failure. An in-flight part
    with no summary yet is not a completed observation.
    """
    pending = {}
    completed = set()
    results = []
    last_sequence = 0
    def checked_object(pairs):
        result = {}
        for key,value in pairs:
            if key in result:
                raise RuntimeError("Duplicate catalog JSON field")
            result[key] = value
        return result
    for line in lines.splitlines():
        if CATALOG_ERROR_MARKER in line:
            raise RuntimeError("Game rejected a catalog receipt")
        marker = CATALOG_IDS_MARKER if CATALOG_IDS_MARKER in line else CATALOG_MARKER if CATALOG_MARKER in line else None
        if marker is None:
            continue
        payload = line.split(marker,1)[1].strip()
        if len((marker+payload).encode("utf-8")) > CATALOG_LOG_MAX_BYTES:
            raise RuntimeError("Overlong catalog receipt")
        try:
            data = json.loads(payload,object_pairs_hook=checked_object)
        except json.JSONDecodeError as exc:
            raise RuntimeError("Incomplete catalog receipt log JSON") from exc
        if (not isinstance(data,dict) or type(data.get("schema")) is not int or data["schema"] != 1
                or type(data.get("sequence")) is not int or data["sequence"] <= 0):
            raise RuntimeError("Invalid catalog receipt schema or sequence")
        sequence = data["sequence"]
        if sequence in completed or sequence <= last_sequence:
            raise RuntimeError("Repeated or reordered catalog receipt sequence")
        if marker == CATALOG_IDS_MARKER:
            index,parts,ids = data.get("index"),data.get("parts"),data.get("ids")
            if (set(data) != {"schema","sequence","index","parts","ids"}
                    or type(index) is not int or type(parts) is not int
                    or not 0 <= index < parts <= (CATALOG_MAX_IDS+CATALOG_IDS_PER_PART-1)//CATALOG_IDS_PER_PART
                    or not isinstance(ids,list) or not 0 < len(ids) <= CATALOG_IDS_PER_PART
                    or any(not isinstance(i,str) or not i for i in ids)):
                raise RuntimeError("Invalid catalog ID part")
            if index < parts-1 and len(ids) != CATALOG_IDS_PER_PART:
                raise RuntimeError("Short non-final catalog ID part")
            received = pending.setdefault(sequence,{})
            if index in received or (received and any(p["parts"] != parts for p in received.values())):
                raise RuntimeError("Duplicate or conflicting catalog ID parts")
            received[index] = data
            continue
        count,parts = data.get("ids_count"),data.get("ids_parts")
        if (type(count) is not int or not 0 <= count <= CATALOG_MAX_IDS
                or type(parts) is not int or parts != (count+CATALOG_IDS_PER_PART-1)//CATALOG_IDS_PER_PART
                or not isinstance(data.get("state"),str) or "matched_ids" in data
                or (data["state"]=="closed" and (count!=0 or "cards" in data))
                or (data["state"]!="closed" and (type(data.get("cards")) is not int or data["cards"]!=count))
                or not re.fullmatch(r"[a-f0-9]{64}",str(data.get("ids_sha256","")))):
            raise RuntimeError("Invalid catalog summary")
        received = pending.pop(sequence,{})
        if pending:
            raise RuntimeError("Foreign catalog receipt parts before summary")
        if set(received) != set(range(parts)) or any(p["parts"]!=parts for p in received.values()):
            raise RuntimeError("Incomplete or foreign catalog ID parts")
        ids = [id for i in range(parts) for id in received[i]["ids"]]
        signature = hashlib.sha256(json.dumps(ids,separators=(",",":"),ensure_ascii=False).encode("utf-8")).hexdigest()
        if len(ids)!=count or len(set(ids))!=count or signature!=data["ids_sha256"]:
            raise RuntimeError("Catalog ID count, uniqueness or digest mismatch")
        completed.add(sequence)
        last_sequence = sequence
        results.append({**data,"matched_ids":ids})
    return results

def find_marker(pid_value,marker,deadline,condition=lambda data:True):
    while time.monotonic()<deadline:
        if pid()!=pid_value:raise RuntimeError(f"Preview PID {pid_value} died or changed while waiting for {marker}")
        text=logs_for_pid(pid_value)
        observations = catalog_markers(text) if marker == CATALOG_MARKER else follow_markers(text) if marker == FOLLOW_MARKER else markers(text,marker)
        for x in reversed(observations):
            if condition(x):return x
        if re.search(r"(SCRIPT ERROR:|FATAL EXCEPTION|Fatal signal|ORIGINFALL_PREVIEW_PROBE_RESULT .*\"ok\":false)",text):
            raise RuntimeError(f"Preview runtime error before {marker}: {text[-2500:]}")
        time.sleep(.4)
    raise RuntimeError(f"Timed out waiting for {marker}")

def landscape_home(event):
    # The API 24 guest can publish a portrait frame while Android is still
    # rotating. Never send that frame's coordinates to the landscape menu.
    geometry=event.get("screen_geometry")
    if not isinstance(geometry,dict):
        return False
    size=geometry.get("window_px")
    point=event.get("play")
    return (isinstance(size,list) and len(size)==2 and all(type(v) is int for v in size)
            and size[0]>size[1]>0 and isinstance(point,list) and len(point)==2
            and all(type(v) is int and 0<=v<size[i] for i,v in enumerate(point)))

def tap(pos):
    if len(pos)!=2 or any(not isinstance(x,int) or x<0 or x>10000 for x in pos):
        raise RuntimeError("Invalid screen-coordinate probe")
    shell("input","tap",pos[0],pos[1])

VIRTUAL_CONTRACT = "originfall.virtual_square.v3"

STARTUP_LOG_MAX_BYTES = 950
STARTUP_MARKER = "ORIGINFALL_PREVIEW_PROBE_RESULT "
STARTUP_DIAGNOSTIC_MARKER = "ORIGINFALL_PREVIEW_PROBE_DIAGNOSTICS "
STARTUP_DIAGNOSTICS = {"world_elapsed_ms", "settled_ms", "max_chunk_apply_ms", "max_decoration_apply_ms", "process_frame_samples", "p95_process_frame_ms", "static_memory_bytes", "static_memory_peak_bytes", "engine"}
WINDOW_REQUIRED = {"render_window_km", "coarse_loaded", "coarse_requested", "coarse_pending", "coarse_bounds_m"}
WINDOW_DIAGNOSTICS = {"coarse_sector_m", "coarse_triangles", "coarse_max_upload_usec", "coarse_publications", "coarse_evictions"}

def reconstruct_startup_report(primary, diagnostic):
    """Restore the complete prior startup receipt without accepting an override."""
    if not isinstance(primary, dict) or not isinstance(diagnostic, dict) or primary.get("schema") != 1 or diagnostic.get("schema") != 1:
        raise RuntimeError("Invalid startup receipt schema")
    if any(k in primary for k in STARTUP_DIAGNOSTICS) or not STARTUP_DIAGNOSTICS.issubset(diagnostic):
        raise RuntimeError("Missing or overlapping startup diagnostics")
    expected = STARTUP_DIAGNOSTICS | {"schema"}
    combined = {**primary, **{k: diagnostic[k] for k in STARTUP_DIAGNOSTICS}}
    if "virtual_window" in primary:
        expected |= {"virtual_window_diagnostics"}
        core = primary["virtual_window"]
        extras = diagnostic.get("virtual_window_diagnostics")
        if not isinstance(core, dict) or set(core) != WINDOW_REQUIRED or not isinstance(extras, dict) or set(extras) != WINDOW_DIAGNOSTICS:
            raise RuntimeError("Invalid or overlapping virtual window receipt fields")
        combined["virtual_window"] = {**core, **extras}
    if set(diagnostic) != expected:
        raise RuntimeError("Unexpected startup diagnostic fields")
    return combined

def valid_virtual_window(state):
    bounds=state.get("coarse_bounds_m")
    return (state.get("world_contract")==VIRTUAL_CONTRACT and state.get("world_size_km")==[500,500]
            and state.get("render_window_km")==12 and state.get("coarse_loaded")==36 and state.get("coarse_requested")==36
            and isinstance(bounds,list) and len(bounds)==4 and all(type(v) in (int,float) and 0<=v<=500000 for v in bounds)
            and bounds[2]-bounds[0]==12000 and bounds[3]-bounds[1]==12000
            and all(v%2000==0 for v in bounds))

def valid_map_state(state,visible,expanded,min_sequence=0):
    def uv(key):
        a=state.get(key)
        return isinstance(a,list) and len(a)==2 and all(type(v) in (float,int) and 0<=v<=1 for v in a)
    is_virtual=state.get("world_contract")==VIRTUAL_CONTRACT
    if is_virtual and not valid_virtual_window(state):return False
    expected_texture=[256,256] if is_virtual else [1000,500]
    return (state.get("seed")=="20261227" and state.get("map_visible") is visible
            and state.get("expanded") is expanded and state.get("hidden_3d") is expanded
            and state.get("texture")==expected_texture and uv("center") and uv("camera")
            and type(state.get("zoom")) in (int,float) and 1<=state["zoom"]<=8
            and type(state.get("accepted_points")) is int and state["accepted_points"]>=0
            and type(state.get("chunks")) is int and 1<=state["chunks"]<=25
            and type(state.get("sequence")) is int and state["sequence"]>min_sequence)

def same_map_view(a,b):
    return a.get("camera")==b.get("camera") and a.get("accepted_points")==b.get("accepted_points")

def valid_camp_presence(result):
    # Actual 30 original resident identities, with exact loaded individual
    # or batched artwork. Performance may lower animated rigs, never people.
    expected_ids=[f"camp-{n:02d}" for n in range(1,31)]
    digest=hashlib.sha256(json.dumps(expected_ids,separators=(",",":")).encode()).hexdigest()
    expected={"men":10,"women":20,"visible_residents":30,"branches":54,"resident_ids_sha256":digest}
    if (any(result.get(k)!=v for k,v in expected.items()) or result.get("fire") is not True
            or result.get("firelight") is not False or result.get("build") is not True
            or type(result.get("flag_meshes")) is not int or result["flag_meshes"]!=1
            or type(result.get("flag_triangles")) is not int or not 30<=result["flag_triangles"]<=64):return False
    metrics=result.get("citizen_lod")
    if not isinstance(metrics,dict):return False
    keys=("individual_actors","crowd_instances","visible_total","fallback_instances","desired_individuals","desired_crowd","individual_close")
    if any(type(metrics.get(k)) is not int or metrics[k]<0 for k in keys):return False
    individuals=metrics["individual_actors"];crowd=metrics["crowd_instances"]
    return (type(result.get("actors")) is int and result["actors"]==individuals and individuals in (12,30) and metrics["individual_close"]<=4
            and individuals+crowd==30 and metrics["visible_total"]==30 and metrics["fallback_instances"]==0
            and metrics["desired_individuals"]==individuals and metrics["desired_crowd"]==crowd)

def verify_camp_placement(process,out):
    ready = find_marker(process, "ORIGINFALL_CAMP_READY ", time.monotonic()+45)
    if ready.get("empty") is not True or ready.get("paused") is not True:
        raise RuntimeError(f"World advanced or supplied settlers before placement: {ready}")
    screenshot(out/"camp_placement.png")
    tap(ready["button"])
    result = find_marker(process, "ORIGINFALL_CAMP_SETTLED ", time.monotonic()+90)
    if not valid_camp_presence(result):
        raise RuntimeError(f"Invalid opening scene after confirmation: {result}")
    screenshot(out/"camp_arrival.png")
    return result

def valid_starter_roads(roads):
    ids = roads.get("matched_ids")
    return (roads.get("v1") is True and roads.get("road_art_available") is True
            and roads.get("hidden_road") is True and roads.get("road_research_locked") is True
            and roads.get("footpath") is True and roads.get("cards")==2
            and isinstance(ids,list) and all(isinstance(i,str) for i in ids)
            and sorted(ids)==["BLD-000751","BLD-920001"]
            and roads.get("forbidden_visible")==0 and roads.get("gallery_cards")==0)

def valid_catalog_navigation(ticket):
    if not isinstance(ticket,dict) or set(ticket)!={"mode","action","point","scroll","window","origin"}:
        return False
    mode,action=ticket["mode"],ticket["action"]
    if mode not in ("dock","tabs") or action not in ("roads","build","next","previous") or (mode=="tabs" and action not in ("roads","build")):
        return False
    if type(ticket["scroll"]) is not int or ticket["scroll"]<0:
        return False
    for name in ("point","window","origin"):
        v=ticket[name]
        if not isinstance(v,list) or len(v)!=2 or any(type(n) is not int for n in v):
            return False
    point,window,origin=ticket["point"],ticket["window"],ticket["origin"]
    return (window[0]>window[1]>0 and all(0<=p<=10000 for p in point)
            and all(origin[i]<=point[i]<origin[i]+window[i] for i in range(2)))

def verify_build_catalog(process,out,camp):
    def observe(state,after=0):
        return find_marker(process, CATALOG_MARKER, time.monotonic()+35,
                           lambda event: event.get("state")==state and event.get("sequence",0)>after)
    tap(camp["build_button"])
    opened=observe("All")
    if (opened.get("v1") is not True or opened.get("cards")!=opened.get("expected_unlocked") or opened.get("live")!=opened.get("expected_unlocked")
            or opened.get("houses")!=opened.get("expected_houses") or opened.get("gallery_cards")!=0
            or opened.get("forbidden_visible")!=0 or not 0<opened.get("live",0)<opened.get("catalog_total",0)
            or opened.get("catalog_total",0)<153 or not 0<opened["tiles"]<48):
        raise RuntimeError(f"Invalid or unbounded catalog: {opened}")
    screenshot(out/"build_catalog.png")
    shell("input","swipe",*opened["swipe"],550)
    moved=observe("scrolled",opened["sequence"])
    if moved.get("v1") is not True or moved.get("cards")!=moved.get("expected_unlocked") or moved.get("live")!=moved.get("expected_unlocked") or moved.get("forbidden_visible")!=0 or not 0<moved["tiles"]<48 or moved.get("matched_ids")!=opened.get("matched_ids"):
        raise RuntimeError(f"Unbounded catalog after swipe: {moved}")
    # The build cards and the bottom category dock scroll independently.
    # Use only a fresh actionable ticket from the real visible dock.
    current=moved
    navigation_receipts=[]
    for _ in range(12):
        nav=current.get("navigation")
        if not valid_catalog_navigation(nav) or nav["mode"]!="dock" or nav["action"]=="build":
            raise RuntimeError(f"Missing or unsafe actual catalog navigation ticket: {current}")
        navigation_receipts.append({"sequence":current["sequence"],"navigation":nav})
        tap(nav["point"])
        if nav["action"]=="roads":
            break
        next_state=observe("scrolled",current["sequence"])
        next_nav=next_state.get("navigation")
        if (not valid_catalog_navigation(next_nav) or next_nav["mode"]!="dock"
                or next_state.get("matched_ids")!=moved.get("matched_ids") or next_state.get("cards")!=moved.get("cards")
                or (nav["action"]=="next" and next_nav["scroll"]<=nav["scroll"])
                or (nav["action"]=="previous" and next_nav["scroll"]>=nav["scroll"])):
            raise RuntimeError(f"Actual category dock did not page toward Roads: {next_state}")
        current=next_state
    else:
        raise RuntimeError("Roads remains outside the real category dock after 12 bounded actions")
    roads=observe("Roads",current["sequence"])
    if not valid_starter_roads(roads):
        raise RuntimeError(f"Missing dirt road artwork or category filter: {roads}")
    screenshot(out/"build_roads.png")
    tap(roads["close"])
    observe("closed",roads["sequence"])
    return {"opened":opened,"scrolled":moved,"navigation_receipts":navigation_receipts,"roads":roads}

def verify_city_planning(process,out):
    # Historical function/marker retained for the CI contract; actual UX is
    # now direct build. This proof taps only real visible controls.
    marker="ORIGINFALL_PLANNING_STATE "
    def observe(state,seq=0,predicate=lambda _r:True):
        return find_marker(process,marker,time.monotonic()+35,lambda r:r.get("state")==state and r.get("sequence",0)>seq and predicate(r))
    ready=observe("ready",predicate=lambda r:r.get("catalog_closed") is True)
    if not ready.get("planning_removed"):raise RuntimeError("District planning still exposed")
    if not ready.get("paused"):
        tap(ready["pause"])
        ready=observe("ready",ready["sequence"],lambda r:r.get("paused") is True and r.get("settled") is True)
    elif not ready.get("settled"):
        ready=observe("ready",ready["sequence"],lambda r:r.get("paused") is True and r.get("settled") is True)
    # Roads can leave Build physically clipped in the independent bottom
    # dock. Return by real observed page arrows, never a stale button center.
    for _ in range(12):
        nav=ready.get("build_navigation")
        if not valid_catalog_navigation(nav) or nav["mode"]!="dock" or nav["action"]=="roads":
            raise RuntimeError(f"Missing or unsafe actual Build navigation ticket: {ready}")
        if nav["action"]=="build":
            if ready.get("button")!=nav["point"]:
                raise RuntimeError(f"Build ticket does not name its actual visible button: {ready}")
            break
        tap(nav["point"])
        next_ready=observe("ready",ready["sequence"],lambda r:r.get("catalog_closed") is True and r.get("paused") is True and r.get("settled") is True)
        next_nav=next_ready.get("build_navigation")
        if (not valid_catalog_navigation(next_nav) or next_nav["mode"]!="dock"
                or (nav["action"]=="next" and next_nav["scroll"]<=nav["scroll"])
                or (nav["action"]=="previous" and next_nav["scroll"]>=nav["scroll"])
                or next_ready.get("site_count")!=ready.get("site_count") or next_ready.get("stock_sha256")!=ready.get("stock_sha256")):
            raise RuntimeError(f"Actual dock did not page toward Build without mutation: {next_ready}")
        ready=next_ready
    else:
        raise RuntimeError("Build remains outside the real category dock after 12 bounded actions")
    tap(ready["button"])
    browsing=observe("browsing",ready["sequence"])
    tap(browsing["card"])
    opened=observe("opened",browsing["sequence"])
    bounds=opened.get("bounds",[]);window=opened.get("window",[]);origin=opened.get("window_origin",[])
    if (len(bounds)!=4 or len(window)!=2 or len(origin)!=2 or not (origin[0]-2<=bounds[0]<bounds[2]<=origin[0]+window[0]+2 and origin[1]-2<=bounds[1]<bounds[3]<=origin[1]+window[1]+2)
            or opened.get("close_px_height",0)<47 or opened.get("rotate_px_height",0)<47
            or opened.get("build_label")!="Build" or opened.get("preview_visible") is not True or opened.get("definition")!=browsing.get("definition")):
        raise RuntimeError(f"Direct construction preview unsafe or did not open from one card tap: {opened}")
    screenshot(out/"direct_build_preview.png")
    tap(opened["rotate"])
    rotated=observe("rotated",opened["sequence"])
    if rotated.get("orientation")!=(opened["orientation"]+90)%360 or rotated.get("definition")!=opened["definition"]:
        raise RuntimeError(f"Actual rotate did not update exact preview: {rotated}")
    if not rotated.get("move"):raise RuntimeError("No actual unobstructed map point to move preview")
    tap(rotated["move"])
    moved=observe("moved",rotated["sequence"])
    if moved.get("site")==rotated.get("site") or moved.get("definition")!=opened["definition"] or moved.get("orientation")!=rotated["orientation"]:
        raise RuntimeError(f"Actual terrain tap did not reposition exact preview: {moved}")
    screenshot(out/"direct_build_moved.png")
    tap(moved["close"])
    closed=observe("closed",moved["sequence"])
    if closed.get("preview_hidden") is not True:raise RuntimeError("Closing construction left the preview active")
    for row in (browsing,opened,rotated,moved,closed):
        if row.get("site_count")!=ready.get("site_count") or row.get("stock_sha256")!=ready.get("stock_sha256"):
            raise RuntimeError(f"Preview changed construction or owned stock without Build confirmation: {row}")
    return {"opened":opened,"rotated":rotated,"moved":moved,"closed":closed}

FOLLOW_MARKER = "ORIGINFALL_FOLLOW_STATE "
FOLLOW_LOG_MAX_BYTES = 950
FOLLOW_STATES = ("ready", "following", "stopped", "closed")

def _follow_num(value, low, high):
    return type(value) in (int, float) and low <= value <= high and math.isfinite(value)

def _follow_int_vector(value, count):
    return isinstance(value,list) and len(value)==count and all(type(v) is int for v in value)

def _follow_world_point(data, key):
    point=data.get(key)
    window=data.get("window")
    origin=data.get("window_origin")
    return (_follow_int_vector(point,2) and _follow_int_vector(window,2) and _follow_int_vector(origin,2)
            and 0<window[1]<window[0]<=16000 and all(0<=v<=16000 for v in origin)
            and all(origin[i]<=point[i]<origin[i]+window[i] and 0<=point[i]<=10000 for i in range(2)))

def _follow_id(value):
    return type(value) is str and re.fullmatch(r"[A-Za-z0-9_-]{1,80}",value) is not None

def follow_markers(lines):
    """Strict exact-PID receipt protocol; no missing, stale or forged state."""
    records=[]
    def unique_object(pairs):
        out={}
        for key,value in pairs:
            if key in out:raise RuntimeError("Duplicate citizen-follow JSON field")
            out[key]=value
        return out
    def no_constant(value):
        raise RuntimeError("Nonfinite citizen-follow JSON constant")
    for line in lines.splitlines():
        if FOLLOW_MARKER not in line:continue
        raw=line.split(FOLLOW_MARKER,1)[1].strip()
        if len((FOLLOW_MARKER+raw).encode("utf-8"))>FOLLOW_LOG_MAX_BYTES:
            raise RuntimeError("Overlong citizen-follow receipt")
        try:
            row=json.loads(raw,object_pairs_hook=unique_object,parse_constant=no_constant)
        except ValueError as exc:
            raise RuntimeError("Incomplete citizen-follow receipt") from exc
        if (type(row) is not dict or type(row.get("schema")) is not int or row["schema"]!=1
                or type(row.get("sequence")) is not int or row["sequence"]!=len(records)+1):
            raise RuntimeError("Missing, duplicate or out-of-order citizen-follow receipt")
        if row.get("state")=="error":
            raise RuntimeError(f"Citizen-follow world pick failed: {row}")
        if len(records)>=len(FOLLOW_STATES) or row.get("state")!=FOLLOW_STATES[len(records)]:
            raise RuntimeError("Unexpected citizen-follow state")
        if not _follow_id(row.get("id")) or (records and row["id"]!=records[0]["id"]) or row.get("paused") is not True:
            raise RuntimeError("Citizen-follow identity or paused scope mismatch")
        state=row["state"]
        shared={"schema","sequence","state","id","paused"}
        fields={
            "ready":{"point","resident_count","candidate_count","tested_points","margin_px","settled","planning_closed","catalog_closed","zoom_before","window","window_origin"},
            "following":{"profile_id","zoom","target_error_m","camera_offset_error_m","camera_alignment","button_visible","resident_label_visible","stop","stop_bounds","stop_px_height","stop_px_width","window","window_origin"},
            "stopped":{"follow_id","button_hidden","profile_visible","profile_close","window","window_origin"},
            "closed":{"follow_id","button_hidden","profile_hidden","map_sequence_floor"},
        }
        if set(row)!=shared|fields[state]:
            raise RuntimeError("Unexpected citizen-follow receipt fields")
        if state=="ready":
            if (row.get("settled") is not True or row.get("planning_closed") is not True
                    or type(row.get("catalog_closed")) is not bool or type(row.get("resident_count")) is not int
                    or row["resident_count"]!=30 or type(row.get("candidate_count")) is not int
                    or not 30<=row["candidate_count"]<=12000 or type(row.get("tested_points")) is not int
                    or not 1<=row["tested_points"]<=30 or type(row.get("margin_px")) is not int
                    or row["margin_px"]!=1 or not _follow_num(row.get("zoom_before"),12.000001,6000)
                    or not _follow_world_point(row,"point")):
                raise RuntimeError(f"Invalid actual visible world-pick receipt: {row}")
        elif state=="following":
            bounds=row.get("stop_bounds")
            origin=row.get("window_origin")
            window=row.get("window")
            if (row.get("profile_id")!=row["id"] or row.get("button_visible") is not True or row.get("resident_label_visible") is not True
                    or row.get("window")!=records[0].get("window") or row.get("window_origin")!=records[0].get("window_origin")
                    or not _follow_num(row.get("zoom"),5,12) or row["zoom"]>=records[0]["zoom_before"]
                    or not _follow_num(row.get("target_error_m"),0,.100001)
                    or not _follow_num(row.get("camera_offset_error_m"),0,.100001)
                    or not _follow_num(row.get("camera_alignment"),.999,1.00001)
                    or not _follow_int_vector(bounds,4) or not _follow_world_point(row,"stop")
                    or not (origin[0]-2<=bounds[0]<bounds[2]<=origin[0]+window[0]+2
                            and origin[1]-2<=bounds[1]<bounds[3]<=origin[1]+window[1]+2)
                    or not (bounds[0]<=row["stop"][0]<=bounds[2] and bounds[1]<=row["stop"][1]<=bounds[3])
                    or type(row.get("stop_px_height")) is not int or row["stop_px_height"]<47
                    or type(row.get("stop_px_width")) is not int or row["stop_px_width"]<(160 if window[0]>=640 else 47)
                    or bounds[2]-bounds[0]<47 or bounds[3]-bounds[1]<47):
                raise RuntimeError(f"Citizen follow did not track the same resident at close zoom with an accessible stop target: {row}")
        elif state=="stopped":
            if (row.get("follow_id")!="" or row.get("button_hidden") is not True
                    or row.get("window")!=records[0].get("window") or row.get("window_origin")!=records[0].get("window_origin")
                    or row.get("profile_visible") is not True or not _follow_world_point(row,"profile_close")):
                raise RuntimeError(f"Actual stop did not release citizen follow: {row}")
        elif (row.get("follow_id")!="" or row.get("button_hidden") is not True or row.get("profile_hidden") is not True
                or type(row.get("map_sequence_floor")) is not int or row["map_sequence_floor"]<1):
            raise RuntimeError(f"Citizen profile or follow remained active after close: {row}")
        records.append(row)
    return records

def verify_citizen_follow(process,out):
    # Direct-build inspection already paused the actual city and closed the preview. Tap
    # the world pixel from exact rendered mesh/ray evidence, never a hidden
    # QA control or a direct call to the selection/follow method.
    def observe(state,seq=0):
        return find_marker(process,FOLLOW_MARKER,time.monotonic()+20,
            lambda row:row.get("state")==state and row.get("sequence",0)>seq)
    ready=observe("ready")
    if ready.get("catalog_closed") is not True:
        raise RuntimeError("Citizen-follow proof requires the actual preceding Android catalog-close receipt")
    tap(ready["point"])
    following=observe("following",ready["sequence"])
    screenshot(out/"citizen_follow_close.png")
    tap(following["stop"])
    stopped=observe("stopped",following["sequence"])
    tap(stopped["profile_close"])
    closed=observe("closed",stopped["sequence"])
    return {"ready":ready,"following":following,"stopped":stopped,"closed":closed,
            "scope":"Paused actual resident identity/close camera/visible stop touch; no simulated moving citizen or physical-device claim"}

def verify_actual_planet_map(process,out,min_sequence=0):
    # The active entry point now creates the finite square world. Keep the
    # legacy helper predicate for archived-mode fixtures, but do not accept
    # an old sphere in this actual new-game Android smoke.
    marker="ORIGINFALL_MAP_STATE "
    initial=find_marker(process,marker,time.monotonic()+45,lambda r:valid_map_state(r,False,False,min_sequence) and valid_virtual_window(r) and "World map" in r.get("buttons",{}))
    tap(initial["buttons"]["World map"])
    expanded=find_marker(process,marker,time.monotonic()+25,lambda r:valid_map_state(r,True,True,initial["sequence"]) and valid_virtual_window(r) and "+" in r.get("buttons",{}))
    def same_position(a,b):
        return a.get("origin_chunk")==b.get("origin_chunk") and a.get("view_local")==b.get("view_local")
    if not same_position(initial,expanded):raise RuntimeError("Opening virtual map moved the real 3D viewpoint")
    screenshot(out/"virtual_map_open.png")
    tap(expanded["buttons"]["+"])
    zoomed=find_marker(process,marker,time.monotonic()+25,lambda r:valid_map_state(r,True,True,expanded["sequence"]) and valid_virtual_window(r) and r["zoom"]>expanded["zoom"])
    if not same_map_view(expanded,zoomed) or not same_position(expanded,zoomed):raise RuntimeError("Map zoom requested a local-world jump")
    shell("input","swipe",*zoomed["swipe_start"],*zoomed["swipe_end"],400)
    panned=find_marker(process,marker,time.monotonic()+25,lambda r:valid_map_state(r,True,True,zoomed["sequence"]) and valid_virtual_window(r) and r["center"]!=zoomed["center"])
    if not same_map_view(zoomed,panned) or not same_position(zoomed,panned):raise RuntimeError("Map drag requested a local-world jump")
    screenshot(out/"virtual_map_panned.png")
    tap(panned["buttons"]["Close"])
    restored=find_marker(process,marker,time.monotonic()+45,lambda r:valid_map_state(r,False,False,panned["sequence"]) and valid_virtual_window(r))
    if not same_map_view(panned,restored) or not same_position(panned,restored):raise RuntimeError("Closing map did not retain local camera viewpoint")
    screenshot(out/"virtual_map_returned.png")
    return {"initial":initial,"expanded":expanded,"zoomed":zoomed,"panned":panned,"restored":restored}

def screenshot(path):
    path.parent.mkdir(parents=True,exist_ok=True)
    # Translated guests can briefly reject a screenshot during a UI surface
    # transition. Retry the actual capture, never invent or reuse a previous
    # frame, and retain the original hard failure after bounded attempts.
    temporary=path.with_suffix(".capture.part")
    errors=[]
    for attempt in range(3):
        try:
            with temporary.open("wb") as out:
                r=subprocess.run(["adb","exec-out","screencap","-p"],stdout=out,stderr=subprocess.PIPE,check=False,timeout=30)
            size=temporary.stat().st_size
            if r.returncode==0 and 1000<=size<=64*1024*1024:
                with temporary.open("rb") as image:
                    header=image.read(24);image.seek(-12,2);tail=image.read(12)
                if header[:8]==b"\x89PNG\r\n\x1a\n" and header[12:16]==b"IHDR" and 0<int.from_bytes(header[16:20],"big")<=4096 and 0<int.from_bytes(header[20:24],"big")<=4096 and tail[4:8]==b"IEND":
                    temporary.replace(path);return
            errors.append(f"attempt {attempt+1}: exit={r.returncode}, bytes={size}")
        except subprocess.TimeoutExpired:
            errors.append(f"attempt {attempt+1}: timeout")
        finally:
            temporary.unlink(missing_ok=True)
        if attempt<2:time.sleep(1)
    raise RuntimeError("Emulator screenshot failed: "+"; ".join(errors))

def immersive_education_button(xml):
    """Only a known Android SystemUI fullscreen education prompt; no generic
    dismissal of arbitrary dialogs or permissions."""
    if not isinstance(xml,str) or len(xml)>1_000_000:return None
    try:root=ET.fromstring(xml)
    except ET.ParseError:return None
    nodes=list(root.iter("node"))
    def system_ui(n):
        return n.get("package")=="com.android.systemui"
    if not any(system_ui(n) and n.get("text")=="Viewing full screen" for n in nodes):return None
    buttons=[n for n in nodes if system_ui(n) and (n.get("text") or "").casefold()=="got it" and n.get("enabled")=="true"]
    if len(buttons)!=1:return None
    b=re.fullmatch(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]",buttons[0].get("bounds",""))
    if not b:return None
    x0,y0,x1,y1=map(int,b.groups())
    if not (0<=x0<x1<=10000 and 0<=y0<y1<=10000):return None
    return [(x0+x1)//2,(y0+y1)//2]

def dismiss_immersive_education(out):
    """Act on actual UIAutomator evidence in the disposable CI guest."""
    remote="/data/local/tmp/originfall-immersive-window.xml"
    try:
        shell("uiautomator","dump",remote,timeout=25,check=False)
        xml=shell("cat",remote,timeout=15,check=False)
        (out/"immersive-education.xml").write_text(xml[:1_000_000])
        pos=immersive_education_button(xml)
        if pos is None:return False
        screenshot(out/"immersive-education-before.png")
        tap(pos)
        time.sleep(1.0)
        return True
    except (RuntimeError,subprocess.TimeoutExpired) as exc:
        (out/"immersive-education-diagnostic.txt").write_text(str(exc))
        return False
    finally:
        try:shell("rm","-f",remote,timeout=10,check=False)
        except (RuntimeError,subprocess.TimeoutExpired):pass

CI_LAUNCHER_PACKAGE = "com.google.android.apps.nexuslauncher"

def focused_ci_launcher_anr(window_state):
    """Recognize only the unrelated Pixel Launcher ANR over our live app.

    No OriginFall ANR, arbitrary popup, permission dialog or ambiguous window
    state is eligible. This matches the actual API35 translated guest receipt.
    """
    if not isinstance(window_state, str) or len(window_state)>2_000_000:
        return False
    focus = re.findall(r"^\s*mCurrentFocus=(.+)$", window_state, re.M)
    app = re.findall(r"^\s*mFocusedApp=(.+)$", window_state, re.M)
    return (len(focus)==1 and len(app)==1
            and focus[0].endswith(" Application Not Responding: "+CI_LAUNCHER_PACKAGE+"}")
            and re.search(r" u0 "+re.escape(APP)+r"/[^ ]+ ", app[0]) is not None)

def focused_originfall(window_state):
    focus = re.findall(r"^\s*mCurrentFocus=(.+)$", window_state, re.M)
    return (len(focus)==1 and re.search(r" u0 "+re.escape(APP)+r"/[^ }]+}",focus[0]) is not None)

def recover_ci_launcher_anr(process,out):
    """Clear exactly the guest launcher ANR before a real menu-coordinate tap.

    This is only a disposable CI guest, not an app fallback or test bypass.
    Preserve actual evidence and verify the same live OriginFall process and
    restored focus. Never force-stop OriginFall itself or another package.
    """
    before=shell("dumpsys","window",timeout=15,check=False)
    if not focused_ci_launcher_anr(before):return False
    if getprop("ro.kernel.qemu") not in ("1","true") or pid()!=process:
        raise RuntimeError("Refusing unrelated launcher recovery outside the same live CI emulator process")
    (out/"ci-launcher-anr-before.txt").write_text(before)
    screenshot(out/"ci-launcher-anr-before.png")
    # Re-read focus immediately before acting; an unrelated new dialog or
    # an already-resolved launcher must not cause a package force-stop.
    current=shell("dumpsys","window",timeout=15,check=False)
    if not focused_ci_launcher_anr(current):
        if focused_originfall(current) and pid()==process:return False
        raise RuntimeError("CI launcher focus changed during recovery")
    shell("am","force-stop",CI_LAUNCHER_PACKAGE,timeout=15)
    deadline=time.monotonic()+12
    while time.monotonic()<deadline:
        if pid()!=process:raise RuntimeError("OriginFall process changed during unrelated launcher recovery")
        state=shell("dumpsys","window",timeout=15,check=False)
        if focused_originfall(state):
            (out/"ci-launcher-anr-after.txt").write_text(state)
            screenshot(out/"ci-launcher-anr-after.png")
            return True
        time.sleep(.4)
    raise RuntimeError("OriginFall did not regain focus after exact CI launcher recovery")

def prepare_ci_immersive_confirmation(api):
    """Android's first immersive-mode education is not part of game UI.
    Match AOSP CTS's own setup on a verified disposable emulator only.
    https://android.googlesource.com/platform/cts/+/master/tests/tests/systemui/src/android/systemui/cts/WindowInsetsBehaviorTests.java
    """
    if api<24:return None
    if getprop("ro.kernel.qemu") not in ("1","true"):
        raise RuntimeError("Refusing CI tutorial setup on a physical device")
    key="immersive_mode_confirmations"
    before=shell("settings","get","secure",key).strip()
    shell("settings","put","secure",key,"confirmed")
    after=shell("settings","get","secure",key).strip()
    if after!="confirmed":raise RuntimeError("CI fullscreen tutorial confirmation was not accepted by guest Settings")
    return {"previous":before,"verified":after}

def restore_ci_immersive_confirmation(receipt):
    if receipt is None:return
    if getprop("ro.kernel.qemu") not in ("1","true"):
        raise RuntimeError("Refusing CI tutorial cleanup on a physical device")
    key="immersive_mode_confirmations"
    before=receipt["previous"]
    if before in ("","null"):shell("settings","delete","secure",key)
    else:shell("settings","put","secure",key,before)

def screenshot_world_pixels(path):
    """Inspect the known fixed-seed unobstructed world band, no image dependency.
    ADB screenshots are ordinary non-interlaced 8-bit RGB/RGBA PNG. Reject
    unsupported/corrupt format explicitly rather than claiming visual success.
    """
    if path.stat().st_size>64*1024*1024:raise ValueError("Screenshot exceeds bounded input size")
    blob=path.read_bytes()
    if blob[:8]!=b"\x89PNG\r\n\x1a\n":raise ValueError("Not an ADB PNG screenshot")
    offset=8;pixels=[];width=height=channels=0
    while offset+12<=len(blob):
        size=struct.unpack_from(">I",blob,offset)[0]
        tag=blob[offset+4:offset+8];data=blob[offset+8:offset+8+size]
        if len(data)!=size:raise ValueError("Truncated screenshot")
        if tag==b"IHDR":
            width,height,depth,kind,compression,filter_method,interlace=struct.unpack(">IIBBBBB",data)
            channels={2:3,6:4}.get(kind,0)
            if not channels or depth!=8 or compression or filter_method or interlace or not 1<=width<=4096 or not 1<=height<=4096:
                raise ValueError("Unsupported screenshot PNG geometry")
        elif tag==b"IDAT":pixels.append(data)
        elif tag==b"IEND":break
        offset+=size+12
    if not channels:raise ValueError("Missing PNG header")
    stride=width*channels;expected=(stride+1)*height
    inflater=zlib.decompressobj();raw=inflater.decompress(b"".join(pixels),expected+1)
    if len(raw)!=expected or not inflater.eof or inflater.unconsumed_tail:raise ValueError("Unexpected screenshot pixel data size")
    previous=bytearray(stride);black=total=0;histogram=[0]*256
    y0=int(height*.294);y1=int(height*.81875)
    def paeth(a,b,c):
        p=a+b-c;pa=abs(p-a);pb=abs(p-b);pc=abs(p-c)
        return a if pa<=pb and pa<=pc else b if pb<=pc else c
    for y in range(height):
        base=y*(stride+1);filter_id=raw[base];row=bytearray(raw[base+1:base+1+stride])
        if filter_id>4:raise ValueError("Unsupported PNG filter")
        if filter_id:
            for i in range(stride):
                left=row[i-channels] if i>=channels else 0
                above=previous[i];diagonal=previous[i-channels] if i>=channels else 0
                predictor=left if filter_id==1 else above if filter_id==2 else (left+above)//2 if filter_id==3 else paeth(left,above,diagonal)
                row[i]=(row[i]+predictor)&255
        if y0<=y<y1:
            for x in range(0,stride,channels):
                r,g,b=row[x:x+3];black+=int(r==g==b==0);total+=1
                histogram[(54*r+183*g+19*b)//256]+=1
        previous=row
    if not total:raise ValueError("No world pixels")
    middle=(total+1)//2;count=0;median=0
    for value,n in enumerate(histogram):
        count+=n
        if count>=middle:median=value;break
    return {"width":width,"height":height,"crop_y":[y0,y1],"pixels":total,"exact_black_fraction":round(black/total,6),"median_luma":median}

def install_checked_apk(apk,out,expected_abi=None):
    """API24 predates modern install streaming. Separate transfer and PM work.
    Record both durations and guest capacity; fail explicitly at either stage.
    Only called after dedicated-emulator/API/ABI verification in main().
    """
    remote='/data/local/tmp/originfall-ci.apk'
    stats={'host_bytes':apk.stat().st_size,'method':'adb_push_then_pm_install'}
    receipt=out/'install.json'
    (out/'guest-data-disk.txt').write_text(shell('df','/data',timeout=30,check=False))
    start=time.monotonic()
    try:
        # Large API24 APKs can spend several minutes in transfer or extraction.
        # No streaming ambiguity, no hidden retries, and no success on timeout.
        adb('push',apk,remote,timeout=600)
        stats['transfer_s']=round(time.monotonic()-start,3)
        remote_bytes=shell('wc','-c',remote,timeout=30).split()[0]
        if not remote_bytes.isdigit() or int(remote_bytes)!=stats['host_bytes']:
            raise RuntimeError('APK guest transfer size mismatch')
        stats['guest_bytes']=int(remote_bytes)
        stage=time.monotonic()
        # Explicit package-manager ABI override forces translated ARM execution
        # from the same universal APK on an x86_64 emulator.
        args=['pm','install','-r']
        if expected_abi is not None:args+=['--abi',expected_abi]
        output=shell(*args,remote,timeout=720)
        stats['package_manager_s']=round(time.monotonic()-stage,3)
        stats['package_manager_result']=output[-400:]
        if 'Success' not in output.splitlines():
            raise RuntimeError('APK install did not report Success: '+output[-300:])
        if not shell('pm','path',APP,timeout=30).startswith('package:'):
            raise RuntimeError('Package not installed after package manager response')
        if expected_abi is not None:
            package=shell('dumpsys','package',APP,timeout=30)
            (out/'installed-package-abi.txt').write_text(package)
            match=re.search(r'^\s*primaryCpuAbi=(\S+)\s*$',package,re.M)
            stats['expected_abi']=expected_abi
            stats['installed_primary_abi']=match.group(1) if match else None
            if stats['installed_primary_abi']!=expected_abi:
                raise RuntimeError('Installed package primary ABI differs from requested lane')
        stats['ok']=True
    except Exception as exc:
        stats.update(ok=False,error=str(exc))
        raise
    finally:
        receipt.write_text(json.dumps(stats,indent=2))
        try:shell('rm','-f',remote,timeout=30,check=False)
        except Exception as exc:(out/'install-cleanup-error.txt').write_text(str(exc))

def launch_failed(receipt):
    return re.search(r"(?m)^(Error|Exception|Status: (?!ok\b))", receipt) is not None

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--apk",type=Path,required=True)
    p.add_argument("--static-report",type=Path,required=True)
    p.add_argument("--expected-api",type=int,required=True)
    p.add_argument("--expected-abi",choices=["arm64-v8a","armeabi-v7a","x86","x86_64"],help="Explicit selected ABI of a checked universal APK")
    p.add_argument("--allow-unsupported-translated",action="store_true")
    p.add_argument("--output",type=Path,required=True)
    a=p.parse_args()
    a.output.mkdir(parents=True,exist_ok=True)
    static=json.loads(a.static_report.read_text(encoding="utf-8"))
    multi_abi_sets={"universal":{"arm64-v8a","armeabi-v7a","x86","x86_64"},"native-integrated":{"arm64-v8a","armeabi-v7a","x86_64"}}
    universal=static["native_abi"] in multi_abi_sets
    if universal:
        expected=multi_abi_sets[static["native_abi"]]
        if a.expected_abi not in expected or set(static.get("native_abis",[]))!=expected:raise RuntimeError("Multi-ABI report requires its exact supported ABI set and explicit runtime lane")
        abi=a.expected_abi
    else:
        abi=static["native_abi"]
        if a.expected_abi and a.expected_abi!=abi:raise RuntimeError("Runtime lane differs from checked single-ABI APK")
    api=int(getprop("ro.build.version.sdk"))
    abi_list=getprop("ro.product.cpu.abilist").split(",")
    primary=getprop("ro.product.cpu.abi")
    native_bridge=getprop("ro.dalvik.vm.native.bridge")
    translated=abi!=primary
    context={"schema":1,"api":api,"emulator_gpu_request":"swangle","guest_opengles_version_property":getprop("ro.opengles.version"),"device_model":getprop("ro.product.model"),"device_primary_abi":primary,"device_abis":abi_list,"apk_abi":abi,"artifact_abi":static["native_abi"],"native_bridge":native_bridge,"translated_execution":translated,"emulator":True,"physical_android":False}
    if api!=a.expected_api:raise RuntimeError(f"Unexpected emulator API: {api}")
    if getprop("ro.kernel.qemu") not in ("1","true"):
        raise RuntimeError("This script is only for the explicitly created CI emulator, not a connected user's real phone.")
    if abi not in abi_list:
        reason="Emulator does not advertise requested translated ABI"
        if a.allow_unsupported_translated and translated:
            context.update({"ok":False,"status":"unsupported_translation","reason":reason})
            (a.output/"runtime.json").write_text(json.dumps(context,indent=2))
            print("ANDROID_RUNTIME_UNSUPPORTED",abi,reason);return
        raise RuntimeError(reason)
    current_pid=""
    launched=False
    education=None
    try:
        education=prepare_ci_immersive_confirmation(api)
        if education is not None:context["ci_fullscreen_education"]=education
        # Disposable emulator, never a physical phone. Clean old debug instance.
        if shell("pm","list","packages",APP).strip():
            result=adb("uninstall",APP,check=False)
            if "Success" not in result:raise RuntimeError("Failed to remove prior CI-only package")
        with a.apk.open("rb") as f:
            if hashlib.file_digest(f,"sha256").hexdigest()!=static.get("sha256"):raise RuntimeError("APK differs from checked artifact")
        install_checked_apk(a.apk,a.output,abi if universal else None)
        adb("logcat","-c")
        # Keep the actual launcher receipt even if a translated process crashes
        # before pidof can observe it. Previous reports could not diagnose
        # ARM64 translation startup because the PID never existed long enough.
        launched=True
        launch_result=shell("am","start","-W","-n",APP+"/"+static["launcher_activity"],timeout=120)
        (a.output/"launch.txt").write_text(launch_result)
        if launch_failed(launch_result):
            raise RuntimeError("Activity launcher reported failure: "+launch_result[-400:])
        start=time.monotonic()
        while time.monotonic()-start<45 and not current_pid:
            current_pid=pid()
            if not current_pid:time.sleep(.4)
        if not current_pid:raise RuntimeError("Installed developer preview did not retain a process after launch; inspect startup logcat and package ABI receipts")
        # An actual API24 guest can show the SystemUI tutorial before the
        # first Godot frame. Look for that exact education UI before waiting
        # for the home probe; a modal can delay the marker indefinitely.
        if api>=24 and dismiss_immersive_education(a.output):
            context["dismissed_system_fullscreen_education"]=True
        home=find_marker(current_pid,"ORIGINFALL_MENU_HOME ",time.monotonic()+90,landscape_home)
        if api>=35 and translated and recover_ci_launcher_anr(current_pid,a.output):
            context["ci_unrelated_launcher_anr_recovered"]=True
            # Read actual home geometry again after focus restoration; the
            # real Play button must still emit the original next-stage marker.
            home=find_marker(current_pid,"ORIGINFALL_MENU_HOME ",time.monotonic()+15,landscape_home)
        screenshot(a.output/"menu_home.png")
        tap(home["play"])
        play=find_marker(current_pid,"ORIGINFALL_MENU_PLAY ",time.monotonic()+45)
        tap(play["seed"])
        shell("input","text","20261227")
        entered=find_marker(current_pid,"ORIGINFALL_MENU_PLAY ",time.monotonic()+30,lambda x:x.get("reference_seed_entered") is True and x.get("start_enabled") is True)
        # Hide IME only when actually open; do not Back out of the user's menu.
        ims=shell("dumpsys","input_method",check=False)
        if "mInputShown=true" in ims or "mIsInputViewShown=true" in ims:
            shell("input","keyevent","KEYCODE_BACK")
            time.sleep(1.2)
            entered=find_marker(current_pid,"ORIGINFALL_MENU_PLAY ",time.monotonic()+10,lambda x:x.get("reference_seed_entered") is True and x.get("start_enabled") is True)
        screenshot(a.output/"menu_play.png")
        tap(entered["start"])
        primary=find_marker(current_pid,STARTUP_MARKER,time.monotonic()+195)
        if primary.get("ok") is not True:
            raise RuntimeError(f"Preview startup failed: {primary}")
        diagnostics=find_marker(current_pid,STARTUP_DIAGNOSTIC_MARKER,time.monotonic()+10)
        report=reconstruct_startup_report(primary,diagnostics)
        if report.get("ok") is not True or report.get("actual_menu") is not True or report.get("world_seed")!="20261227" or report.get("os")!="Android" or report.get("renderer")!="gl_compatibility":
            raise RuntimeError(f"Unexpected Android preview probe result: {report}")
        window=report.get("virtual_window",{})
        if report.get("world_contract")!=VIRTUAL_CONTRACT or report.get("world_size_km")!=[500,500] or not valid_virtual_window({"world_contract":report.get("world_contract"),"world_size_km":report.get("world_size_km"),**window}) or window.get("coarse_pending")!=0:
            raise RuntimeError(f"New Game did not enter the exact finite 12km virtual window: {report}")
        if report.get("content_tier")=="v1" and report.get("v1_citizen_registry_ready") is not True:
            raise RuntimeError("V1 optimized citizen registry unavailable")
        if report.get("missing_packs")!=0 or report.get("chunks")!=report.get("expected_chunks") or report.get("rendered_animals",0)<=0 or not report.get("workshop_ready"):
            raise RuntimeError(f"Scene not fully settled: {report}")
        screenshot(a.output/"reference_world.png")
        visual=screenshot_world_pixels(a.output/"reference_world.png")
        context["camp"]=verify_camp_placement(current_pid,a.output)
        context["catalog"]=verify_build_catalog(current_pid,a.output,context["camp"])
        context["planning"]=verify_city_planning(current_pid,a.output)
        context["citizen_follow"]=verify_citizen_follow(current_pid,a.output)
        context["virtual_map"]=verify_actual_planet_map(current_pid,a.output,context["citizen_follow"]["closed"]["map_sequence_floor"])
        mem=shell("dumpsys","meminfo",APP,timeout=60)
        (a.output/"meminfo.txt").write_text(mem)
        pss_match=re.search(r"TOTAL PSS:\s*(\d+)",mem) or re.search(r"^\s*TOTAL\s+(\d+)",mem,re.M)
        context.update({"ok":True,"status":"runtime_verified","pid":int(current_pid),"probe":report,"total_pss_kib":int(pss_match.group(1)) if pss_match else None,"apk_sha256":static["sha256"],"test_path":"actual APK install + launcher + adb touch Play + seed input + Start New + Place campfire + 30 visible settlers + one-tap direct build preview, rotate and reposition touch + actual citizen tap/follow/stop + 500 km square virtual map","measurement_scope":"Emulator process/PSS only; no physical ARM device or sustained physical FPS inferred","visual_world_band":visual})
        logs=logs_for_pid(current_pid)
        if visual["exact_black_fraction"]>0.20:
            context["startup_verified"]=True
            raise RuntimeError("Fixed-seed world screenshot contains excessive black rendered pixels: "+str(visual))
        if re.search(r"(SCRIPT ERROR:|FATAL EXCEPTION|Fatal signal|SceneShaderGLES3: Program linking failed|Fragment shader active uniforms exceed)",logs):
            context["startup_verified"]=True
            raise RuntimeError("World initialized but Android renderer/runtime logged errors; exact PID log retained")
        (a.output/"runtime.json").write_text(json.dumps(context,indent=2))
        print("ANDROID_RUNTIME_OK",abi,api,report["elapsed_ms"],context["total_pss_kib"])
    except Exception as exc:
        context.update({"ok":False,"status":"failed","error":str(exc)})
        (a.output/"runtime.json").write_text(json.dumps(context,indent=2))
        raise
    finally:
        if launched and context.get("ok") is not True:
            # CI emulator only; bounded diagnostics include no physical-device
            # or user data. Capture crash buffers even without a live PID.
            for filename, command in (("startup-full-logcat.txt", ("logcat","-d","-b","all","-v","threadtime","-t","3000")),
                                      ("package-state.txt", ("shell","dumpsys","package",APP)),
                                      ("activity-state.txt", ("shell","dumpsys","activity","activities"))):
                try:(a.output/filename).write_text(adb(*command,timeout=60,check=False))
                except Exception as e:(a.output/(filename+".error")).write_text(str(e))
            try:screenshot(a.output/"failure_screen.png")
            except Exception as e:(a.output/"failure-screen.error").write_text(str(e))
        if current_pid:
            try:(a.output/"pid-logcat.txt").write_text(logs_for_pid(current_pid))
            except Exception as e:(a.output/"logcat-error.txt").write_text(str(e))
        try:restore_ci_immersive_confirmation(education)
        except Exception as e:(a.output/"immersive-cleanup-error.txt").write_text(str(e))

if __name__=="__main__":main()
