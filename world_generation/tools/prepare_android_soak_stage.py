#!/usr/bin/env python3
"""Create/verify a *separate*, test-only x86_64 Android soak APK stage.

The original production/developer preview directory and its verified APKs are
never edited. Test fixture code is absent from normal exports. The QA app has
a different package/name and is only used by the disposable API24 CI emulator.
"""
from __future__ import annotations
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import subprocess
import zipfile

QA_PACKAGE = "com.originfall.telemetryqa"
QA_PRESET = "OriginFall Telemetry QA x86_64"


def require(ok, reason):
    if not ok:
        raise ValueError(reason)


def replace_exact(text, old, new, count=1):
    require(text.count(old) == count, f"Unexpected QA stage anchor: {old}")
    return text.replace(old, new)


def prepare(source, output, repo):
    source, output, repo = source.resolve(), output.resolve(), repo.resolve()
    require(source.is_dir() and not output.exists() and not output.is_relative_to(source) and not source.is_relative_to(output),
            "QA stage must be a new separate directory")
    cfg = (source/"project.godot").read_text()
    require('config/v1_content_tier="v1"' in cfg, "QA soak requires the actual V1 stage")
    entry='run/main_scene="res://game/ui/startup_bootstrap.tscn"'
    legacy='run/main_scene="res://game/ui/world_menu_controller.tscn"'
    require(cfg.count(entry)+cfg.count(legacy)==1,"QA stage must have exactly one known player entry scene")
    if entry not in cfg:entry=legacy
    cfg = replace_exact(cfg,entry,'run/main_scene="res://qa_soak/runner.tscn"')
    cfg = replace_exact(cfg, '[originfall]\n', '[originfall]\nqa/telemetry_soak=true\n')
    preset = (source/"export_presets.cfg").read_text()
    expected_count=4 if 'name="OriginFall Preview Universal"' in preset else 3
    preset = replace_exact(preset, 'package/unique_name="com.originfall.preview"',
                           f'package/unique_name="{QA_PACKAGE}"', count=expected_count)
    preset = replace_exact(preset, 'package/name="OriginFall Preview"', 'package/name="OriginFall Telemetry QA"', count=expected_count)
    preset = replace_exact(preset, 'name="OriginFall Preview x86_64"', f'name="{QA_PRESET}"')
    harness=(repo/"world_generation/tools/virtual_benchmark_soak_harness.gd").read_text()
    harness=replace_exact(harness, 'res://tests/fixtures/confirm_camp.gd', 'res://qa_soak/confirm_camp.gd')
    camp=(repo/"world_generation/tests/fixtures/confirm_camp.gd").read_bytes()
    # Reject accidental fixture leakage into the original real APK stage.
    require(not (source/"qa_soak").exists() and "qa/telemetry_soak=true" not in (source/"project.godot").read_text(),
            "Normal V1 stage already contains QA export controls")
    shutil.copytree(source, output, copy_function=shutil.copy2)
    qa = output/"qa_soak"
    qa.mkdir()
    (qa/"virtual_benchmark_soak_harness.gd").write_text(harness)
    (qa/"confirm_camp.gd").write_bytes(camp)
    (qa/"runner.tscn").write_text('[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://qa_soak/virtual_benchmark_soak_harness.gd" id="1"]\n\n[node name="OriginFallTelemetryQA" type="Node"]\nscript = ExtResource("1")\n')
    (output/"project.godot").write_text(cfg)
    (output/"export_presets.cfg").write_text(preset)
    print("QA_SOAK_STAGE_READY", output)


def command(*args):
    result=subprocess.run(list(map(str,args)), capture_output=True,text=True,timeout=300,check=True)
    return result.stdout+result.stderr


def zip_digest(zf, name):
    with zf.open(name) as f:
        return hashlib.file_digest(f,"sha256").hexdigest()


def verify(apk, normal_apk, sdk, stage_manifest, textures, report):
    require(apk.resolve()!=normal_apk.resolve(), "QA APK must not overwrite the normal artifact")
    # Keep the original +8MiB QA budget against the equivalent x86_64
    # payload, not the larger universal APK's additional non-x86_64 libraries.
    with zipfile.ZipFile(normal_apk) as normal:
        other_abi_bytes=sum(n.compress_size for n in normal.infolist() if n.filename.startswith(("lib/arm64-v8a/","lib/armeabi-v7a/","lib/x86/")))
    require(apk.stat().st_size<=normal_apk.stat().st_size-other_abi_bytes+8*1024*1024,"Test-only APK unexpectedly expands normal x86_64 runtime footprint")
    tools=sdk/"build-tools/36.1.0"
    badging=command(tools/"aapt","dump","badging",apk)
    permissions=command(tools/"aapt","dump","permissions",apk)
    manifest=command(tools/"aapt","dump","xmltree",apk,"AndroidManifest.xml")
    require(f"package: name='{QA_PACKAGE}'" in badging and "sdkVersion:'24'" in badging and "targetSdkVersion:'36'" in badging,
            "Incorrect isolated QA package/min SDK/target SDK")
    require(re.findall(r"'([^']+)'",next((x for x in badging.splitlines() if x.startswith("native-code:")),""))==["x86_64"] and "uses-gl-es: '0x30000'" in badging,
            "QA build must be native x86_64 GLES3")
    require("org.godotengine.rendering.method" in manifest and "gl_compatibility" in manifest,"QA GLES Compatibility metadata missing")
    require(not any("android.permission."+p in permissions for p in ("INTERNET","READ_EXTERNAL_STORAGE","WRITE_EXTERNAL_STORAGE","MANAGE_EXTERNAL_STORAGE","ACCESS_FINE_LOCATION","RECORD_AUDIO","CAMERA")),
            "Unexpected QA permissions")
    command(tools/"apksigner","verify","--min-sdk-version","24","--verbose",apk)
    command(tools/"zipalign","-c","-P","16","4",apk)
    launch=re.search(r"launchable-activity: name='([^']+)'",badging)
    activity=launch.group(1) if launch else None
    if activity is None:
        lines=manifest.splitlines()
        for i,line in enumerate(lines):
            if re.match(r"^\s*E: activity-alias\b",line):
                indent=len(line)-len(line.lstrip());end=i+1
                while end<len(lines) and len(lines[end])-len(lines[end].lstrip())>indent:end+=1
                block="\n".join(lines[i:end])
                match=re.search(r'android:name\([^)]*\)="([^"]+)"',block)
                if match and "android.intent.action.MAIN" in block and "android.intent.category.LAUNCHER" in block and re.search(r"android:exported\([^)]*\)=\(type 0x12\)0xffffffff",block):
                    activity=match.group(1);break
    require(activity is not None,"No verified QA launcher activity")
    selected=json.loads(stage_manifest.read_text())
    tex=json.loads(textures.read_text())
    require(tex.get("phase")=="verified_actual_etc2_files","Expected actual ETC2 report")
    raw_data={"assets/"+r["path"] for r in selected["runtime_sources"] if r["path"].endswith((".json",".gz"))}
    etc2={r["archive_required_path"] for r in tex["textures"]}
    require(len(etc2)==tex.get("texture_count") and None not in etc2 and raw_data,"Missing exact normal texture/data evidence")
    with zipfile.ZipFile(apk) as qa,zipfile.ZipFile(normal_apk) as normal:
        qnames=set(qa.namelist());nnames=set(normal.namelist())
        require(len(qnames)==len(qa.namelist()) and qa.testzip() is None,"QA APK corrupt")
        require(not any(n.startswith("assets/qa_soak/") for n in nnames),"QA fixture leaked into player APK")
        require(all(any(n.startswith("assets/qa_soak/"+base) for n in qnames) for base in ("runner","virtual_benchmark_soak_harness","confirm_camp")),"QA harness resources missing")
        # All actual normal imported meshes and verified ETC2 textures,
        # plus every raw runtime JSON/atlas, must be byte-identical.
        geometry={n for n in nnames if n.startswith("assets/.godot/imported/") and n.endswith((".scn",".res",".mesh",".ctex"))}
        require(geometry,"Missing normal imported geometry")
        shared=raw_data|etc2|geometry
        require(shared<=qnames and shared<=nnames,"QA archive omits normal checked runtime payloads")
        for name in sorted(shared):
            require(zip_digest(qa,name)==zip_digest(normal,name),f"QA fixture changed actual runtime data/geometry/texture {name}")
        require({n.split("/")[1] for n in qnames if n.startswith("lib/") and n.endswith(".so")}=={"x86_64"},"QA native library split changed")
    with apk.open("rb") as f:digest=hashlib.file_digest(f,"sha256").hexdigest()
    with normal_apk.open("rb") as f:normal_digest=hashlib.file_digest(f,"sha256").hexdigest()
    result={"schema":1,"qa_only":True,"package":QA_PACKAGE,"native_abi":"x86_64","min_api":24,"launcher_activity":activity,
            "sha256":digest,"normal_apk_sha256":normal_digest,"bytes":apk.stat().st_size,"exact_normal_runtime_payloads":len(shared),"physical_device_verified":False}
    report.write_text(json.dumps(result,indent=2)+"\n")
    print("QA_SOAK_APK_VERIFIED",json.dumps(result,sort_keys=True))


def main():
    p=argparse.ArgumentParser(description=__doc__)
    sub=p.add_subparsers(dest="action",required=True)
    a=sub.add_parser("prepare")
    for key in ("source","output","repo"):a.add_argument("--"+key,type=Path,required=True)
    b=sub.add_parser("verify")
    for key in ("apk","normal-apk","sdk","stage-manifest","textures","report"):b.add_argument("--"+key,type=Path,required=True)
    args=p.parse_args()
    if args.action=="prepare":prepare(args.source,args.output,args.repo)
    else:verify(args.apk,args.normal_apk,args.sdk,args.stage_manifest,args.textures,args.report)

if __name__=="__main__":main()
