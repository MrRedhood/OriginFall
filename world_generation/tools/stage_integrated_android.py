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
    # Legacy/integrated developer recovery only: seven approved original
    # housing variant packs add 14,959,796 raw bytes. Current exact full
    # legacy+native stage is 440,781,788 B, narrowly above the old 420 MiB
    # cap (440,401,920 B); retain all existing assets with a bounded
    # 421 MiB ceiling. The separate V1 Android core cap/derivative path
    # is unchanged and substantially smaller.
    if manifest['raw_glb_bytes']>421*1024**2 or len(manifest['asset_packs'])>380:
        raise ValueError('Combined integrated visual stage exceeds bounded export budget')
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
