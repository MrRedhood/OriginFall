#!/usr/bin/env python3
"""Extend the checked independent preview stage with exact citizen GLBs and native smoke observation."""
import argparse
import json
from pathlib import Path
import subprocess
import sys

from stage_android_preview import sha256, verify_git_snapshot, verify_glb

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
    used={r['target'] for r in manifest['asset_packs']}
    for row in citizen['entries']:
        if row['target'] in used:
            raise ValueError('Duplicate citizen GLB target')
        file=project/row['target'];verify_glb(file)
        if sha256(file)!=row['sha256']:
            raise ValueError('Citizen stage changed after verification')
        used.add(row['target'])
        manifest['asset_packs'].append({'repo_path':row['repo_path'],'target':row['target'],'expected_bytes':row['bytes'],'actual_bytes':row['bytes'],'actual_sha256':row['sha256'],'verified_git_blob_sha1':blobs[row['repo_path']]})
    manifest['raw_glb_bytes']+=citizen['bytes']
    if manifest['raw_glb_bytes']>420*1024**2 or len(manifest['asset_packs'])>380:
        raise ValueError('Combined integrated visual stage exceeds bounded export budget')
    manifest['verified_git_blob_count']+=len(blobs)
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
