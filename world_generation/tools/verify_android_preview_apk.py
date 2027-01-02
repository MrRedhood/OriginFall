#!/usr/bin/env python3
"""Inspect the real APK: ABI, platform contract, signatures, package content and size."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
import zipfile

MAX_APK_BYTES = 400 * 1024**2
MAX_UNPACKED_BYTES = 700 * 1024**2
MAX_UNIVERSAL_APK_BYTES = 512 * 1024**2
MAX_UNIVERSAL_UNPACKED_BYTES = 1024 * 1024**2
UNIVERSAL_ABIS = {"arm64-v8a", "armeabi-v7a", "x86", "x86_64"}
NATIVE_INTEGRATED_ABIS = {"arm64-v8a", "armeabi-v7a", "x86_64"}

def run(*cmd):
    return subprocess.check_output([str(x) for x in cmd], stderr=subprocess.STDOUT, text=True)

def need(ok, description):
    if not ok:
        raise RuntimeError(description)

def expected_abis(abi):
    if abi == "universal": return UNIVERSAL_ABIS.copy()
    if abi == "native-integrated": return NATIVE_INTEGRATED_ABIS.copy()
    return {abi}

def verify_native_tree(abi, badging_abis, names):
    expected=expected_abis(abi)
    need(len(badging_abis)==len(expected) and set(badging_abis)==expected, f"Unexpected native architectures {badging_abis}")
    native=[n for n in names if n.startswith("lib/") and n.endswith(".so")]
    need(native and {n.split("/")[1] for n in native}==expected,"APK native library tree mismatch")
    need(all(f"lib/{arch}/libgodot_android.so" in native for arch in expected),"Missing real Godot native library for an admitted ABI")
    return native

def verify_size_budget(abi, apk_bytes, infos):
    # A universal ZIP includes four mutually exclusive native libraries, not
    # four copies of content. Preserve every historical single-ABI ceiling
    # by subtracting only actual other-ABI native .so payload bytes. Keep ZIP
    # metadata/overheads in every projected size (conservative), and also cap
    # the entire downloaded and unpacked universal package independently.
    expected=expected_abis(abi)
    unpacked=sum(x.file_size for x in infos)
    per_abi={arch:{"compressed_native_bytes":0,"unpacked_native_bytes":0} for arch in sorted(expected)}
    for entry in infos:
        parts=entry.filename.split("/")
        if len(parts)==3 and parts[0]=="lib" and parts[1] in per_abi and parts[-1].endswith(".so"):
            per_abi[parts[1]]["compressed_native_bytes"]+=entry.compress_size
            per_abi[parts[1]]["unpacked_native_bytes"]+=entry.file_size
    if abi in {"universal","native-integrated"}:
        need(apk_bytes<=MAX_UNIVERSAL_APK_BYTES,"Universal APK exceeds complete package cap (512 MiB)")
        need(unpacked<=MAX_UNIVERSAL_UNPACKED_BYTES,"Universal APK exceeds complete unpacked cap (1 GiB)")
    for arch,row in per_abi.items():
        other_file=sum(v["compressed_native_bytes"] for k,v in per_abi.items() if k!=arch)
        other_unpacked=sum(v["unpacked_native_bytes"] for k,v in per_abi.items() if k!=arch)
        row["equivalent_apk_bytes"]=apk_bytes-other_file
        row["equivalent_unpacked_bytes"]=unpacked-other_unpacked
        need(row["equivalent_apk_bytes"]<=MAX_APK_BYTES,f"Equivalent {arch} APK exceeds original 400 MiB package cap")
        need(row["equivalent_unpacked_bytes"]<=MAX_UNPACKED_BYTES,f"Equivalent {arch} APK exceeds original 700 MiB unpacked cap")
    return unpacked,per_abi

def verify_application_label(badging):
    labels=re.findall(r"(?m)^application-label:'([^']*)'$",badging)
    need(labels==["OriginFall"],f"Unexpected launcher application label {labels}")
    return labels[0]


def main():
    p=argparse.ArgumentParser()
    p.add_argument("--apk", type=Path, required=True)
    p.add_argument("--abi", choices=["arm64-v8a","armeabi-v7a","x86","x86_64","universal","native-integrated"], required=True)
    p.add_argument("--sdk", type=Path, required=True)
    p.add_argument("--application-id", choices=["com.originfall.preview","com.originfall.preview.feedback","com.originfall.preview.city"], default="com.originfall.preview", help="Explicit side-by-side private feedback package; normal CI remains canonical.")
    p.add_argument("--stage-manifest", type=Path, required=True)
    p.add_argument("--texture-report", type=Path, help="Verified actual ETC2 file report")
    p.add_argument("--report", type=Path, required=True)
    a=p.parse_args()
    apk=a.apk.resolve()
    root=a.sdk/"build-tools/36.1.0"
    badging=run(root/"aapt","dump","badging",apk)
    permissions=run(root/"aapt","dump","permissions",apk)
    signed=run(root/"apksigner","verify","--min-sdk-version","24","--verbose","--print-certs",apk)
    aligned=run(root/"zipalign","-c","-P","16","4",apk)
    need(f"package: name='{a.application_id}'" in badging,"Unexpected application package ID")
    app_label=verify_application_label(badging)
    need("sdkVersion:'24'" in badging and "targetSdkVersion:'36'" in badging,"Android min/target SDK mismatch")
    need("uses-gl-es: '0x30000'" in badging,"GLES3 feature requirement mismatch")
    abis=re.findall(r"'([^']+)'",next((x for x in badging.splitlines() if x.startswith("native-code:")),""))
    forbidden_permissions=["android.permission.INTERNET","android.permission.READ_EXTERNAL_STORAGE","android.permission.WRITE_EXTERNAL_STORAGE","android.permission.MANAGE_EXTERNAL_STORAGE","android.permission.ACCESS_FINE_LOCATION","android.permission.RECORD_AUDIO","android.permission.CAMERA"]
    need(not any(x in permissions for x in forbidden_permissions),"Preview must not request network/external private device permissions")
    manifest=json.loads(a.stage_manifest.read_text(encoding="utf-8"))
    with zipfile.ZipFile(apk) as z:
        names=z.namelist()
        need(len(names)==len(set(names)),"APK duplicate zip paths")
        need(z.testzip() is None,"APK ZIP CRC failed")
        native=verify_native_tree(a.abi,abis,names)
        unpacked,per_abi=verify_size_budget(a.abi,apk.stat().st_size,z.infolist())
        # Private content only: no authoring, QA tests, code tools, Blender assets, HQ duplicates.
        lower=[n.lower() for n in names if n.startswith("assets/")]
        bad_assets=[n for n in lower if any(segment in n.split("/") for segment in ["blender","verification","tests","tools","qa","qa_soak","authoring","assets_archive"]) or n.endswith((".blend",".blend1",".py",".md",".log")) or re.search(r"\.part[^/]*$|_contact\.(?:jpg|png|webp)$|(?:^|[/_-])master(?:$|[/_.-])",n)]
        need(not bad_assets,"Authoring/QA source in APK: "+str(bad_assets[:5]))
        raw_data=[]
        for row in manifest["runtime_sources"]:
            rel=row["path"]
            if rel.endswith((".json",".gz")):
                raw_data.append("assets/"+rel)
        missing_data=set(raw_data)-set(names)
        need(not missing_data,"FileAccess raw data missing from APK: "+str(sorted(missing_data)[:10]))
        # A generated reference-pack index is separate from canonical Git
        # data. Check its exact bytes inside the actual APK, never just presence.
        optional=manifest.get("optional_content")
        if optional is not None:
            index_name="assets/game/data/optional_content_index.json"
            receipt_rows=[row for row in manifest["runtime_sources"] if row["path"]==index_name.removeprefix("assets/")]
            need(len(receipt_rows)==1 and receipt_rows[0].get("generated_external_reference_index") is True,
                 "Missing external optional index provenance")
            need(index_name in names and z.getinfo(index_name).file_size<=128*1024,"Missing/over-budget optional APK index")
            raw=z.read(index_name)
            need(len(raw)==optional["index_bytes"] and hashlib.sha256(raw).hexdigest()==optional["index_sha256"]==receipt_rows[0]["sha256"],
                 "Optional APK index differs from explicitly compiled lock")
        # Exported imported resources must retain their exact original-path .import
        # or .remap record. Do not allow the original binary pack to disappear silently.
        missing_packs=[]
        for row in manifest["asset_packs"]+manifest.get("icon_atlases",[]):
            target="assets/"+row["target"]
            if not any(n in names for n in [target,target+".import",target+".remap"]):
                missing_packs.append(target)
        need(not missing_packs,"Runtime GLB path remaps missing: "+str(missing_packs[:10]))
        verified_texture_count=0
        if a.texture_report:
            textures=json.loads(a.texture_report.read_text())
            need(textures["phase"]=="verified_actual_etc2_files","Actual ETC2 import verification required")
            required={row["archive_required_path"] for row in textures["textures"]}
            need(len(required)==textures["texture_count"] and None not in required,"Duplicate or missing actual ETC2 remap")
            missing=required-set(names)
            desktop_only=[n for n in names if n.startswith("assets/") and n.endswith((".s3tc.ctex",".bptc.ctex"))]
            need(not desktop_only,"Desktop-only VRAM textures in Android APK: "+str(desktop_only[:5]))
            need(not missing,"Actual ETC2 textures absent from APK: "+str(sorted(missing)[:10]))
            verified_texture_count=len(required)
    h=hashlib.sha256()
    with apk.open("rb") as f:
        for block in iter(lambda:f.read(1<<20),b""):h.update(block)
    launchable=re.search(r"launchable-activity: name='([^']+)'",badging)
    manifest_xml=run(root/"aapt","dump","xmltree",apk,"AndroidManifest.xml")
    launcher_name=launchable.group(1) if launchable else None
    # Godot 4.8 uses an exported activity-alias launcher; aapt badging does not
    # always list aliases. Inspect the actual binary manifest intent filter.
    if launcher_name is None:
        lines=manifest_xml.splitlines()
        for i,line in enumerate(lines):
            if re.match(r"^\s*E: activity-alias\b",line):
                indent=len(line)-len(line.lstrip())
                end=i+1
                while end<len(lines) and len(lines[end])-len(lines[end].lstrip())>indent:end+=1
                block="\n".join(lines[i:end])
                m=re.search(r'android:name\([^)]*\)="([^"]+)"',block)
                if m and "android.intent.action.MAIN" in block and "android.intent.category.LAUNCHER" in block and re.search(r"android:exported\([^)]*\)=\(type 0x12\)0xffffffff",block):
                    launcher_name=m.group(1);break
    need(launcher_name is not None,"No exported MAIN/LAUNCHER activity or alias in actual APK")
    need("org.godotengine.rendering.method" in manifest_xml and "gl_compatibility" in manifest_xml,"Godot Compatibility metadata missing")
    report={"schema":1,"ok":True,"apk":apk.name,"sha256":h.hexdigest(),"bytes":apk.stat().st_size,"unpacked_bytes":unpacked,"zip_file_count":len(names),"native_abi":a.abi,"native_abis":sorted(expected_abis(a.abi)),"native_libraries":native,"native_size_budget":per_abi,"full_package_limit_bytes":MAX_UNIVERSAL_APK_BYTES if a.abi in {"universal","native-integrated"} else MAX_APK_BYTES,"full_unpacked_limit_bytes":MAX_UNIVERSAL_UNPACKED_BYTES if a.abi in {"universal","native-integrated"} else MAX_UNPACKED_BYTES,"min_sdk":24,"target_sdk":36,"gles_required":"3.0","application_id":a.application_id,"application_label":app_label,"launcher_activity":launcher_name,"raw_runtime_files":len(raw_data),"checked_asset_pack_paths":len(manifest["asset_packs"]),"verified_icon_atlas_paths":len(manifest.get("icon_atlases",[])),"signature_verification":signed,"zipalign_verification":aligned,"permissions":permissions,"verified_etc2_textures":verified_texture_count,"source_commit":manifest.get("source_commit"),"content_tier":manifest.get("content_tier","legacy"),"runtime_execution":"not verified by static APK inspection"}
    a.report.parent.mkdir(parents=True,exist_ok=True)
    a.report.write_text(json.dumps(report,indent=2),encoding="utf-8")
    print("ANDROID_APK_STATIC_OK",a.abi,report["bytes"],report["sha256"])
if __name__=="__main__":main()
