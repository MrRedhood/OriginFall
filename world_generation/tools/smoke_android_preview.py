#!/usr/bin/env python3
"""Actual emulator execution of the exported menu→reference world, no physical-phone claims.

Fresh private CI emulator only; normal Android APK remains interactive. Input reaches the
real buttons via adb, using screen centers observed from the developer preview probe.
"""
import argparse
import json
import hashlib
from pathlib import Path
import re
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

def logs_for_pid(pid_value):
    # threadtime has PID in column three; do not rely on newer logcat --pid support.
    text=adb("logcat","-d","-v","threadtime","-t","4000",timeout=30)
    selected=[]
    for line in text.splitlines():
        parts=line.split()
        if len(parts)>=5 and parts[2]==pid_value:
            selected.append(line)
    return "\n".join(selected)

def markers(lines, marker):
    found=[]
    for line in lines.splitlines():
        if marker not in line:continue
        try: found.append(json.loads(line.split(marker,1)[1].strip()))
        except json.JSONDecodeError as exc: raise RuntimeError(f"Incomplete {marker} log JSON: {line[-220:]}") from exc
    return found

def find_marker(pid_value,marker,deadline,condition=lambda data:True):
    while time.monotonic()<deadline:
        if pid()!=pid_value:raise RuntimeError(f"Preview PID {pid_value} died or changed while waiting for {marker}")
        text=logs_for_pid(pid_value)
        for x in reversed(markers(text,marker)):
            if condition(x):return x
        if re.search(r"(SCRIPT ERROR:|FATAL EXCEPTION|Fatal signal|ORIGINFALL_PREVIEW_PROBE_RESULT .*\"ok\":false)",text):
            raise RuntimeError(f"Preview runtime error before {marker}: {text[-2500:]}")
        time.sleep(.4)
    raise RuntimeError(f"Timed out waiting for {marker}")

def tap(pos):
    if len(pos)!=2 or any(not isinstance(x,int) or x<0 or x>10000 for x in pos):
        raise RuntimeError("Invalid screen-coordinate probe")
    shell("input","tap",pos[0],pos[1])

def screenshot(path):
    path.parent.mkdir(parents=True,exist_ok=True)
    with path.open("wb") as out:
        r=subprocess.run(["adb","exec-out","screencap","-p"],stdout=out,stderr=subprocess.PIPE,check=False,timeout=30)
    if r.returncode!=0 or path.stat().st_size<1000:raise RuntimeError("Emulator screenshot failed")

def install_checked_apk(apk,out):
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
        output=shell('pm','install','-r',remote,timeout=720)
        stats['package_manager_s']=round(time.monotonic()-stage,3)
        stats['package_manager_result']=output[-400:]
        if 'Success' not in output.splitlines():
            raise RuntimeError('APK install did not report Success: '+output[-300:])
        if not shell('pm','path',APP,timeout=30).startswith('package:'):
            raise RuntimeError('Package not installed after package manager response')
        stats['ok']=True
    except Exception as exc:
        stats.update(ok=False,error=str(exc))
        raise
    finally:
        receipt.write_text(json.dumps(stats,indent=2))
        try:shell('rm','-f',remote,timeout=30,check=False)
        except Exception as exc:(out/'install-cleanup-error.txt').write_text(str(exc))

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--apk",type=Path,required=True)
    p.add_argument("--static-report",type=Path,required=True)
    p.add_argument("--expected-api",type=int,required=True)
    p.add_argument("--allow-unsupported-translated",action="store_true")
    p.add_argument("--output",type=Path,required=True)
    a=p.parse_args()
    a.output.mkdir(parents=True,exist_ok=True)
    static=json.loads(a.static_report.read_text(encoding="utf-8"))
    abi=static["native_abi"]
    api=int(getprop("ro.build.version.sdk"))
    abi_list=getprop("ro.product.cpu.abilist").split(",")
    primary=getprop("ro.product.cpu.abi")
    native_bridge=getprop("ro.dalvik.vm.native.bridge")
    translated=abi!=primary
    context={"schema":1,"api":api,"device_model":getprop("ro.product.model"),"device_primary_abi":primary,"device_abis":abi_list,"apk_abi":abi,"native_bridge":native_bridge,"translated_execution":translated,"emulator":True,"physical_android":False}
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
    try:
        # Disposable emulator, never a physical phone. Clean old debug instance.
        if shell("pm","list","packages",APP).strip():
            result=adb("uninstall",APP,check=False)
            if "Success" not in result:raise RuntimeError("Failed to remove prior CI-only package")
        with a.apk.open("rb") as f:
            if hashlib.file_digest(f,"sha256").hexdigest()!=static.get("sha256"):raise RuntimeError("APK differs from checked artifact")
        install_checked_apk(a.apk,a.output)
        adb("logcat","-c")
        shell("am","start","-W","-n",APP+"/"+static["launcher_activity"],timeout=120)
        start=time.monotonic()
        while time.monotonic()-start<45 and not current_pid:
            current_pid=pid()
            if not current_pid:time.sleep(.4)
        if not current_pid:raise RuntimeError("Installed developer preview never started a process")
        home=find_marker(current_pid,"ORIGINFALL_MENU_HOME ",time.monotonic()+90)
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
        report=find_marker(current_pid,"ORIGINFALL_PREVIEW_PROBE_RESULT ",time.monotonic()+195)
        if report.get("ok") is not True or report.get("actual_menu") is not True or report.get("world_seed")!="20261227" or report.get("os")!="Android" or report.get("renderer")!="gl_compatibility":
            raise RuntimeError(f"Unexpected Android preview probe result: {report}")
        if report.get("missing_packs")!=0 or report.get("chunks")!=report.get("expected_chunks") or report.get("rendered_animals",0)<=0 or not report.get("workshop_ready"):
            raise RuntimeError(f"Scene not fully settled: {report}")
        screenshot(a.output/"reference_world.png")
        mem=shell("dumpsys","meminfo",APP,timeout=60)
        (a.output/"meminfo.txt").write_text(mem)
        pss_match=re.search(r"TOTAL PSS:\s*(\d+)",mem) or re.search(r"^\s*TOTAL\s+(\d+)",mem,re.M)
        context.update({"ok":True,"status":"runtime_verified","pid":int(current_pid),"probe":report,"total_pss_kib":int(pss_match.group(1)) if pss_match else None,"apk_sha256":static["sha256"],"test_path":"actual APK install + launcher + adb touch Play + seed input + Start New; actual seeded world rendered","measurement_scope":"Emulator process/PSS only; no physical ARM device or sustained physical FPS inferred"})
        (a.output/"runtime.json").write_text(json.dumps(context,indent=2))
        print("ANDROID_RUNTIME_OK",abi,api,report["elapsed_ms"],context["total_pss_kib"])
    except Exception as exc:
        context.update({"ok":False,"status":"failed","error":str(exc)})
        (a.output/"runtime.json").write_text(json.dumps(context,indent=2))
        raise
    finally:
        if current_pid:
            try:(a.output/"pid-logcat.txt").write_text(logs_for_pid(current_pid))
            except Exception as e:(a.output/"logcat-error.txt").write_text(str(e))

if __name__=="__main__":main()
