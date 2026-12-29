#!/usr/bin/env python3
"""Real Android API24 generated local geographic native mode, no direct callbacks."""
import argparse,hashlib,json,math,re,time
from pathlib import Path
from smoke_android_preview import landscape_home,APP,adb,shell,getprop,pid,logs_for_pid,tap,screenshot,install_checked_apk
from smoke_integrated_android import wait,valid_checkpoint,valid_weather

SOURCE="8d3d80e8672477444fe194bed26a236bfee59fea4589ac1e47b364cea4b73691"
EXPANDED_SOURCE="b58e7a8b20ed949b88da881d75b1ba1bd5562f2fd6579c3c16569a91dd7989a8"
# Actual Android 7 x86_64 Godot/ANGLE receipt from V14 runtime 52390610072.
# Native source/state are identical to desktop; the 81x81 floating-point
# relief bytes differ by platform. Require the separately observed exact
# Android grid and exact same-device save reconstruction, not a wildcard.
EXPANDED_GRID_API24="68f1ae8a1fa3d83cae5ee5e2534974980535f2a4d1eb25f0e5963ae21d33a1a3"
EXPANDED_GRID_LINUX="fef2ab5a2fd27ea61d011f85e46c071d519056a3a29e1de5c8c459d93fcc211f"
SCENE="native_generated_geographic_preview"
SEED="42891"

def valid_mapped(state,day,source=SOURCE,chunk_count=9):
    geo=state.get("geographic") or {}
    return (state.get("scene")==SCENE and state.get("canonical_extension") is True
            and state.get("workforce_extension") is True and state.get("population")==5
            and state.get("day")==day and state.get("pending_days")==0
            and state.get("ids")==["1","2","3","4","5"]
            and state.get("names")==["Ananya","Ishita","Kavya","Mira","Om"]
            and geo.get("bound") is True and geo.get("validating") is False
            and geo.get("source_digest")==source and geo.get("planet_seed")==SEED
            and geo.get("mapped_chunks")==chunk_count and state.get("terrain_pending")==0
            and 1<=state.get("terrain_expected",0)<=9 and state.get("terrain_matches_plan") is True
            and state.get("visual_nodes",0)>0 and state.get("renderer")=="gl_compatibility"
            and state.get("os")=="Android" and re.fullmatch(r"[0-9a-f]{64}",state.get("hash","")) is not None)

def valid_relief(receipt,state,min_sequence=0,source=SOURCE,samples=2401):
    chunks=receipt.get("rendered_chunks")
    lo,hi=receipt.get("min_m"),receipt.get("max_m")
    return (receipt.get("day")==state.get("day") and receipt.get("hash")==state.get("hash")
            and type(receipt.get("state_sequence")) is int and receipt["state_sequence"]>min_sequence
            and receipt.get("source_digest")==source and receipt.get("sample_count")==samples
            and isinstance(receipt.get("grid_sha256"),str) and re.fullmatch(r"[0-9a-f]{64}",receipt["grid_sha256"]) is not None
            and type(chunks) is int and chunks==state.get("terrain_expected") and 1<=chunks<=9
            and receipt.get("triangles")==512*chunks
            and type(lo) in (int,float) and type(hi) in (int,float)
            and math.isfinite(lo) and math.isfinite(hi) and -460000<=lo<hi<=460000)

def main():
    p=argparse.ArgumentParser();p.add_argument("--apk",type=Path,required=True);p.add_argument("--static-report",type=Path,required=True);p.add_argument("--output",type=Path,required=True)
    a=p.parse_args();out=a.output;out.mkdir(parents=True,exist_ok=True)
    static=json.loads(a.static_report.read_text())
    if getprop("ro.build.version.sdk")!="24" or getprop("ro.product.cpu.abi")!="x86_64" or getprop("ro.kernel.qemu") not in ("1","true"):
        raise RuntimeError("Requires dedicated Android 7 x86_64 emulator")
    if static.get("native_abi")!="x86_64" or set(static.get("integrated_native_libraries",{}))!={"libcanonical.so","libworkforce.so","liboriginai.so"}:
        raise RuntimeError("Exact integrated x86_64 APK required")
    with a.apk.open("rb") as f:
        if hashlib.file_digest(f,"sha256").hexdigest()!=static.get("sha256"):raise RuntimeError("APK SHA mismatch")
    result={"schema":1,"api":24,"abi":"x86_64","physical_android":False,"emulator":True,"originai_ref":static["originai_ref"],"apk_sha256":static["sha256"],"expected_source_digest":SOURCE}
    proc="";started=time.monotonic()
    try:
        if shell("pm","list","packages",APP).strip():
            if "Success" not in adb("uninstall",APP,check=False):raise RuntimeError("Could not remove previous disposable CI package")
        install_checked_apk(a.apk,out)
        adb("logcat","-c")
        (out/"launch.txt").write_text(shell("am","start","-W","-n",APP+"/"+static["launcher_activity"],timeout=120))
        deadline=time.monotonic()+60
        while not proc and time.monotonic()<deadline:
            proc=pid()
            if not proc:time.sleep(.4)
        if not proc:raise RuntimeError("No native generated-mode process")
        home=wait(proc,"ORIGINFALL_NATIVE_HOME ",90,landscape_home);tap(home["play"])
        play=wait(proc,"ORIGINFALL_NATIVE_PLAY ",60,lambda x:x.get("seeded_enabled") is True)
        for _ in range(8):
            if play.get("seeded_in_scroll_view"):break
            old=play["seeded_button"];shell("input","swipe",*play["swipe_start"],*play["swipe_end"],350)
            play=wait(proc,"ORIGINFALL_NATIVE_PLAY ",15,lambda x:x.get("seeded_in_scroll_view") or x.get("seeded_button")!=old)
        if not play.get("seeded_in_scroll_view"):raise RuntimeError("Generated mode not reachable")
        screenshot(out/"generated_menu_play.png");tap(play["seeded_button"])
        ready=wait(proc,"ORIGINFALL_NATIVE_STATE ",90,lambda x:x.get("scene")==SCENE and "seed_input" in x and "Generate & start" in x.get("buttons",{}))
        tap(ready["seed_input"]);shell("input","keyevent","KEYCODE_MOVE_END")
        shell("input","keyevent",*(["KEYCODE_DEL"]*20))
        shell("input","text",SEED)
        entered=wait(proc,"ORIGINFALL_NATIVE_STATE ",45,lambda x:x.get("scene")==SCENE and x.get("seed_text")==SEED and "Generate & start" in x.get("buttons",{}))
        ims=shell("dumpsys","input_method",check=False)
        if "mInputShown=true" in ims or "mIsInputViewShown=true" in ims:
            shell("input","keyevent","KEYCODE_BACK");time.sleep(1.2)
            entered=wait(proc,"ORIGINFALL_NATIVE_STATE ",20,lambda x:x.get("scene")==SCENE and x.get("seed_text")==SEED and "Generate & start" in x.get("buttons",{}))
        tap(entered["buttons"]["Generate & start"])
        t=time.monotonic();initial=wait(proc,"ORIGINFALL_NATIVE_STATE ",300,lambda x:valid_mapped(x,0))
        result["generation_elapsed_s"]=round(time.monotonic()-t,3)
        result["weather_initial"]=wait(proc,"ORIGINFALL_NATIVE_WEATHER ",45,lambda r:valid_weather(r,initial,SOURCE))
        initial_relief=wait(proc,"ORIGINFALL_NATIVE_RELIEF ",30,lambda r:valid_relief(r,initial))
        screenshot(out/"generated_day0.png");tap(initial["buttons"]["+1 day"])
        day1=wait(proc,"ORIGINFALL_NATIVE_STATE ",150,lambda x:valid_mapped(x,1))
        if day1["hash"]==initial["hash"]:raise RuntimeError("Generated native day did not advance")
        tap(day1["buttons"]["Save"])
        saved=wait(proc,"ORIGINFALL_NATIVE_STATE ",90,lambda x:valid_mapped(x,1) and valid_checkpoint(x,1,day1["hash"],day1["sequence"]) and x["checkpoint_receipt"].get("source_digest")==SOURCE)
        tap(saved["buttons"]["+1 day"])
        day2=wait(proc,"ORIGINFALL_NATIVE_STATE ",150,lambda x:valid_mapped(x,2) and x["hash"]!=day1["hash"])
        tap(day2["buttons"]["Load"]);t=time.monotonic()
        restored=wait(proc,"ORIGINFALL_NATIVE_STATE ",300,lambda x:valid_mapped(x,1) and x["hash"]==day1["hash"] and x["sequence"]>day2["sequence"])
        result["restore_elapsed_s"]=round(time.monotonic()-t,3)
        restored_relief=wait(proc,"ORIGINFALL_NATIVE_RELIEF ",30,lambda r:valid_relief(r,restored,day2["sequence"]))
        if restored_relief["grid_sha256"]!=initial_relief["grid_sha256"]:raise RuntimeError("Mapped relief grid changed across checkpoint reconstruction")
        result.update(initial_relief=initial_relief,restored_relief=restored_relief)
        screenshot(out/"generated_restored.png")
        # Actual visible UI interaction: extend the checked chart, not a synthetic
        # ABI fixture. The source worker verifies all 25 chunks and central lineage.
        controls=wait(proc,"ORIGINFALL_NATIVE_EXPANSION ",40,lambda r:r.get("schema")==1 and r.get("source")==SOURCE)
        if "Manage" in controls["buttons"]:
            tap(controls["buttons"]["Manage"])
            controls=wait(proc,"ORIGINFALL_NATIVE_EXPANSION ",30,lambda r:"Terrain" in r.get("buttons",{}))
        if "Terrain" not in controls["buttons"]:raise RuntimeError("Terrain drawer unavailable")
        tap(controls["buttons"]["Terrain"])
        controls=wait(proc,"ORIGINFALL_NATIVE_EXPANSION ",30,lambda r:"swipe_start" in r)
        for _ in range(8):
            if "Expand to 16 km" in controls["buttons"]:break
            shell("input","swipe",*controls["swipe_start"],*controls["swipe_end"],420)
            time.sleep(.35)
            try:controls=wait(proc,"ORIGINFALL_NATIVE_EXPANSION ",5,lambda r:"Expand to 16 km" in r.get("buttons",{}))
            except RuntimeError as exc:
                if not str(exc).startswith("Timed out waiting for "):raise
        if "Expand to 16 km" not in controls["buttons"]:raise RuntimeError("Expand control not reachable")
        tap(controls["buttons"]["Expand to 16 km"])
        expanded_controls=wait(proc,"ORIGINFALL_NATIVE_EXPANSION ",300,lambda r:r.get("schema")==2 and r.get("parent")==SOURCE and not r.get("validating") and re.fullmatch(r"[0-9a-f]{64}",r.get("source","")) is not None)
        expanded_source=expanded_controls["source"]
        if expanded_source!=EXPANDED_SOURCE:raise RuntimeError("Actual expanded source differs from verified desktop sphere seed")
        expanded=wait(proc,"ORIGINFALL_NATIVE_STATE ",120,lambda x:valid_mapped(x,1,expanded_source,25))
        result["weather_expanded"]=wait(proc,"ORIGINFALL_NATIVE_WEATHER ",45,lambda r:valid_weather(r,expanded,expanded_source,restored["sequence"]))
        expanded_relief=wait(proc,"ORIGINFALL_NATIVE_RELIEF ",60,lambda r:valid_relief(r,expanded,restored["sequence"],expanded_source,6561))
        if expanded_relief["grid_sha256"]!=EXPANDED_GRID_API24:raise RuntimeError("Actual expanded relief grid differs from verified Android API24 terrain")
        screenshot(out/"generated_expanded.png")
        tap(expanded["buttons"]["Save"])
        wide_saved=wait(proc,"ORIGINFALL_NATIVE_STATE ",90,lambda x:valid_mapped(x,1,expanded_source,25) and valid_checkpoint(x,1,expanded["hash"],expanded["sequence"]) and x["checkpoint_receipt"].get("source_digest")==expanded_source)
        tap(wide_saved["buttons"]["+1 day"])
        wide_day2=wait(proc,"ORIGINFALL_NATIVE_STATE ",150,lambda x:valid_mapped(x,2,expanded_source,25) and x["hash"]!=expanded["hash"])
        wide_controls=wait(proc,"ORIGINFALL_NATIVE_EXPANSION ",30,lambda r:r.get("schema")==2 and r.get("day")==2 and "Load 16 km" in r.get("buttons",{}))
        tap(wide_controls["buttons"]["Load 16 km"])
        wide_restored=wait(proc,"ORIGINFALL_NATIVE_STATE ",300,lambda x:valid_mapped(x,1,expanded_source,25) and x["hash"]==expanded["hash"] and x["sequence"]>wide_day2["sequence"])
        result["weather_wide_restored"]=wait(proc,"ORIGINFALL_NATIVE_WEATHER ",45,lambda r:valid_weather(r,wide_restored,expanded_source,wide_day2["sequence"]))
        wide_relief=wait(proc,"ORIGINFALL_NATIVE_RELIEF ",60,lambda r:valid_relief(r,wide_restored,wide_day2["sequence"],expanded_source,6561))
        if wide_relief["grid_sha256"]!=expanded_relief["grid_sha256"]:raise RuntimeError("Expanded relief changed across restore")
        screenshot(out/"generated_expanded_restored.png")
        result.update(expanded=expanded,expanded_controls=expanded_controls,expanded_relief=expanded_relief,wide_save=wide_saved,wide_day2=wide_day2,wide_restored=wide_restored,wide_restored_relief=wide_relief)
        logs=logs_for_pid(proc)
        if re.search(r"SCRIPT ERROR:|FATAL EXCEPTION|Fatal signal|Unable to load GDExtension|SceneShaderGLES3: Program linking failed|Fragment shader active uniforms exceed",logs):raise RuntimeError("Generated-mode runtime/renderer error")
        mem=shell("dumpsys","meminfo",APP,timeout=60);(out/"meminfo.txt").write_text(mem)
        m=re.search(r"TOTAL PSS:\s*(\d+)",mem) or re.search(r"^\s*TOTAL\s+(\d+)",mem,re.M)
        result.update(ok=True,status="runtime_verified",initial=initial,day1=day1,day2=day2,restored=restored,save=saved,total_pss_kib=int(m.group(1)) if m else None,elapsed_s=round(time.monotonic()-started,3),scope="Actual bounded local geographic mode on software emulator; no physical FPS or whole-planet integration claim")
        print("ANDROID_GENERATED_NATIVE_RUNTIME_OK",day1["hash"],SOURCE)
    except Exception as exc:
        result.update(ok=False,status="failed",error=str(exc));raise
    finally:
        (out/"runtime.json").write_text(json.dumps(result,indent=2))
        if proc:
            try:(out/"pid-logcat.txt").write_text(logs_for_pid(proc))
            except Exception as exc:(out/"logcat-error.txt").write_text(str(exc))
if __name__=="__main__":main()
