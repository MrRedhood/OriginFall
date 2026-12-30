#!/usr/bin/env python3
"""Run the separate test-only QA APK on a disposable API24 x86_64 emulator.

Normal Android touch smoke has already run against the unchanged player APK.
The QA fixture uses the actual world, production ledger and speed controls,
with finite labeled test stock. Never run against a linked real phone.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import time
from types import SimpleNamespace

import android_soak_telemetry as telemetry
import smoke_android_preview as smoke

PACKAGE="com.originfall.telemetryqa"
NORMAL_PACKAGE="com.originfall.preview"


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--apk",type=Path,required=True)
    parser.add_argument("--static-report",type=Path,required=True)
    parser.add_argument("--output",type=Path,required=True)
    args=parser.parse_args()
    args.output.mkdir(parents=True,exist_ok=True)
    report={"schema":1,"ok":False,"qa_only":True,"physical_device_verified":False}
    process=""
    education=None
    try:
        telemetry.require(smoke.getprop("ro.kernel.qemu") in ("1","true") and smoke.getprop("ro.build.version.sdk")=="24"
                          and smoke.getprop("ro.product.cpu.abi")=="x86_64","CI-only API24 native x86_64 emulator required")
        static=json.loads(args.static_report.read_text())
        with args.apk.open("rb") as f:digest=hashlib.file_digest(f,"sha256").hexdigest()
        telemetry.require(static.get("qa_only") is True and static.get("package")==PACKAGE and static.get("native_abi")=="x86_64" and static.get("sha256")==digest,
                          "Wrong or unchecked QA-only APK")
        telemetry.require(not smoke.shell("pm","path",PACKAGE,check=False).startswith("package:"),"QA package must start fresh on the disposable guest")
        # The normal smoke already passed. Free its process residency only on
        # this disposable emulator; neither its package nor data are removed.
        smoke.shell("am","force-stop",NORMAL_PACKAGE)
        smoke.APP=PACKAGE
        education=smoke.prepare_ci_immersive_confirmation(24)
        smoke.install_checked_apk(args.apk,args.output)
        launch=smoke.shell("am","start","-W","-n",PACKAGE+"/"+static["launcher_activity"],timeout=120)
        (args.output/"launch.txt").write_text(launch+"\n")
        telemetry.require(not smoke.launch_failed(launch),"QA app failed to launch")
        deadline=time.monotonic()+45
        while not process and time.monotonic()<deadline:
            process=smoke.pid()
            if not process:time.sleep(.3)
        telemetry.require(process,"QA runtime did not retain a process")
        # The explicit CI immersive confirmation above completed before launch.
        # Do not block the collector on a second UIAutomator dump while this
        # fresh test-only app has already begun preparing the fixture.
        serial=smoke.adb("get-serialno").strip()
        telemetry.require(serial.startswith("emulator-"),"Unexpected disposable emulator serial")
        collected=telemetry.run_collection(SimpleNamespace(package=PACKAGE,operator_physical=False,speeds=[1,8,120],
                           seconds=15,window=12,timeout=240,poll=2,include_existing_fixture=True,output=args.output/"soak.json"),telemetry.ADB(serial))
        deadline=time.monotonic()+15
        marker=None
        while time.monotonic()<deadline:
            text=smoke.logs_for_pid(process)
            marker=re.search(r"VIRTUAL_BENCHMARK_SOAK_QA checks=(\d+) failures=(\d+) samples=(\d+) display=([^\s]+)",text)
            if marker:break
            time.sleep(.3)
        telemetry.require(marker and int(marker[1])>=69 and int(marker[2])==0 and int(marker[3])==3 and marker[4].lower()!="headless",
                          "QA fixture failed or did not complete actual Android rendering")
        telemetry.require(not re.search(r"SCRIPT ERROR:|FATAL EXCEPTION|Fatal signal|SceneShaderGLES3: Program linking failed|Fragment shader active uniforms exceed",text),
                          "Actual QA runtime diagnostics contain a failure")
        report.update(ok=True,status="runtime_verified",device=collected["device"],checks=int(marker[1]),samples=3,
                      apk_sha256=digest,measurement_scope="Disposable API24 native x86_64 emulator rendering; not physical Android hardware")
        print("ANDROID_SOAK_RUNTIME_OK",report["checks"],report["samples"],flush=True)
    except Exception as exc:
        report.update(ok=False,status="failed",error=str(exc))
        raise
    finally:
        if process:
            try:(args.output/"pid-logcat.txt").write_text(smoke.logs_for_pid(process))
            except Exception as exc:(args.output/"logcat-error.txt").write_text(str(exc))
        try:smoke.restore_ci_immersive_confirmation(education)
        except Exception as exc:(args.output/"immersive-cleanup-error.txt").write_text(str(exc))
        (args.output/"qa-runtime.json").write_text(json.dumps(report,indent=2)+"\n")


if __name__=="__main__":main()
