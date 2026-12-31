#!/usr/bin/env python3
"""Extend the checked independent preview stage with exact citizen GLBs and native smoke observation."""
import argparse
import json
from pathlib import Path
import subprocess
import sys

from stage_android_preview import sha256, verify_git_snapshot, verify_glb

def merge_citizen_packs(project, manifest, citizen, blobs):
    """Reconcile the independent human rigs with the complete native roster."""
    staged = {row['target']: row for row in manifest['asset_packs']}
    if len(staged) != len(manifest['asset_packs']):
        raise ValueError('Duplicate independent GLB target')
    seen = set()
    additions = []
    for row in citizen['entries']:
        target = row['target']
        if target in seen:
            raise ValueError('Duplicate citizen GLB target')
        seen.add(target)
        file = project / target
        verify_glb(file)
        if file.stat().st_size != row['bytes'] or sha256(file) != row['sha256']:
            raise ValueError('Citizen stage changed after verification')
        expected = {'repo_path': row['repo_path'], 'target': target,
                    'expected_bytes': row['bytes'], 'actual_bytes': row['bytes'],
                    'actual_sha256': row['sha256'], 'verified_git_blob_sha1': blobs[row['repo_path']]}
        if target in staged:
            if any(staged[target].get(k) != v for k, v in expected.items()):
                raise ValueError('Conflicting citizen pack at ' + target)
            continue
        additions.append(expected)
    manifest['asset_packs'].extend(additions)
    manifest['raw_glb_bytes'] += sum(row['actual_bytes'] for row in additions)
    manifest['verified_git_blob_count'] += len({row['repo_path'] for row in additions})

def omit_optional_close_packs(project, manifest):
    # Integrated/native developer builds are already near their bounded
    # raw-art ceiling. Do not raise that ceiling for one real carrier pack.
    # Optional inspection-only HQ packs are excluded from this isolated
    # integrated export only. Compact V2 uses measured mobile rigs. Their
    # normal mobile models, source files and legacy inspection stage are
    # untouched; the renderer already falls back when HQ is absent.
    omit = {"animal_assets/close/African_Elephant_close.glb", "animal_assets/close/Bengal_Tiger_close.glb",
            "animal_assets/close/Rabbit_close.glb", "animal_assets/close/WildBoar_close.glb",
            "animal_assets/close/Horse_close.glb", "animal_assets/close/Deer_close.glb"}
    omitted = []
    kept = []
    targets = []
    # Verify the full exact roster and every bounded isolated export copy
    # BEFORE unlinking any one of them: a late bad hash/missing file may not
    # partially trim the stage or obscure the original integrity failure.
    all_targets = [row["target"] for row in manifest["asset_packs"]]
    if len(set(all_targets)) != len(all_targets) or not omit.issubset(all_targets):
        raise ValueError("Unexpected integrated optional-inspection roster")
    root = project.resolve()
    for row in manifest["asset_packs"]:
        if row["target"] not in omit:
            kept.append(row)
            continue
        target = project / row["target"]
        if target.is_symlink() or not target.is_file() or not target.resolve().is_relative_to(root) or target.stat().st_size != row["actual_bytes"] or sha256(target) != row["actual_sha256"]:
            raise ValueError("Optional integrated inspection pack changed after staging")
        targets.append(target)
        omitted.append({"target": row["target"], "source": row["repo_path"], "bytes": row["actual_bytes"], "sha256": row["actual_sha256"]})
    for target in targets:
        target.unlink()  # only these preverified isolated export copies
    manifest["asset_packs"] = kept
    manifest["raw_glb_bytes"] -= sum(row["bytes"] for row in omitted)
    manifest["verified_git_blob_count"] -= len({row["source"] for row in omitted})
    manifest["optional_inspection_packs_omitted"] = omitted

def main():
    p=argparse.ArgumentParser()
    p.add_argument('--repo-root',type=Path,required=True)
    p.add_argument('--source-commit',required=True)
    p.add_argument('--output',type=Path,required=True)
    a=p.parse_args()
    repo=a.repo_root.resolve(); project=a.output.resolve()
    tools=repo/'world_generation/tools'
    subprocess.run([sys.executable,str(tools/'stage_android_preview.py'),'--repo-root',str(repo),'--source-commit',a.source_commit,'--output',str(project)],check=True)
    result=subprocess.run([sys.executable,str(tools/'stage_citizen_assets.py'),'--repo-root',str(repo),'--project',str(project)],check=True,text=True,stdout=subprocess.PIPE)
    citizen=json.loads(result.stdout)
    if citizen.get('status')!='verified' or citizen.get('packs',0)<3:
        raise ValueError('Citizen stage missing verified packs')
    paths={r['repo_path']:repo/r['repo_path'] for r in citizen['entries']}
    blobs=verify_git_snapshot(repo,a.source_commit,paths)
    mf=project.parent/(project.name+'.manifest.json')
    manifest=json.loads(mf.read_text())
    if manifest.get('source_git_verification')!='verified_exact_commit':
        raise ValueError('Native stage requires exact committed source')
    registry='game/data/citizen_visual_registry.json'
    if registry not in {r['path'] for r in manifest['runtime_sources']}:
        raise ValueError('Citizen registry is absent from checked export data')
    merge_citizen_packs(project,manifest,citizen,blobs)
    omit_optional_close_packs(project,manifest)
    # Legacy/integrated developer recovery only: seven approved original
    # housing variant packs add 14,959,796 raw bytes. Retain the bounded 421 MiB ceiling;
    # archive sources are never deleted and the legacy-only inspection
    # export can still stage the original high-detail assets. The separate V1 Android core cap/derivative path
    # is unchanged and substantially smaller.
    if manifest['raw_glb_bytes']>421*1024**2 or len(manifest['asset_packs'])>380:
        raise ValueError(f'Combined integrated visual stage exceeds bounded export budget: {manifest["raw_glb_bytes"]} bytes, {len(manifest["asset_packs"])} packs')
    manifest['citizen_packs']=citizen['packs']
    manifest['citizen_bytes']=citizen['bytes']
    probe='game/scripts/integrated_native_probe.gd'
    if probe not in {r['path'] for r in manifest['runtime_sources']}:
        raise ValueError('Missing exact checked native observational probe')
    # The integrated APK is a normal interactive menu. The passive probe
    # records native test progress; retain the independent observational
    # probe, which explicitly ignores native scenes.
    config=project/'project.godot'
    text=config.read_text()
    old='PreviewRuntimeProbe="*res://game/scripts/preview_runtime_probe.gd"'
    if text.count(old)!=1:
        raise ValueError('Unexpected preview autoload configuration')
    config.write_text(text.replace(old,old+'\nIntegratedNativeProbe="*res://'+probe+'"'))
    manifest['export_project_sha256']=sha256(config)
    manifest['integrated_native_preview']=True
    mf.write_text(json.dumps(manifest,indent=2))
    print('INTEGRATED_STAGE_OK',citizen['packs'],citizen['bytes'])
if __name__=='__main__':main()
