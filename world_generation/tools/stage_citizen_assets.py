#!/usr/bin/env python3
"""Stage exactly checked citizen packs for independent Godot QA/integration.
Native integration and model CI stage these packs explicitly; the independent
preview continues without requiring them.
"""
from __future__ import annotations
import argparse, hashlib, json, re, shutil
from pathlib import Path

MAX_PACK_BYTES=8*1024*1024
MAX_PACKS=160
MAX_TOTAL_BYTES=96*1024*1024  # checked source bytes on disk; runtime pack cache remains bounded
SAFE=re.compile(r'^[A-Za-z0-9_.-]+$')

def digest(p:Path)->str:
    with p.open('rb') as f:return hashlib.file_digest(f,'sha256').hexdigest()

def relsafe(p:str)->Path:
    x=Path(p)
    if x.is_absolute() or not x.parts or any(v in ('.','..') or not SAFE.fullmatch(v) for v in x.parts):raise ValueError(f'Unsafe path: {p}')
    return x

def main():
    ap=argparse.ArgumentParser();ap.add_argument('--repo-root',type=Path,required=True);ap.add_argument('--project',type=Path,required=True);ap.add_argument('--registry',type=Path);ap.add_argument('--manifest-only',action='store_true');args=ap.parse_args()
    root=args.repo_root.resolve();project=args.project.resolve();registry=args.registry or project/'game/data/citizen_visual_registry.json';raw=json.loads(registry.read_text());assert raw['schema']==1
    packs={};source_paths=set()
    for a in raw['archetypes']:
        for lod in a['lods'].values():
            src=relsafe(lod['repo_path']);runtime=lod['path']
            if src.parts[:3]!=('assets','runtime','citizens') or src.suffix!='.glb' or not runtime.startswith('res://citizen_assets/'):raise ValueError('Invalid citizen pack location')
            dst=relsafe(runtime.removeprefix('res://'))
            if dst.parts[0]!='citizen_assets' or dst.suffix!='.glb':raise ValueError('Invalid stage target')
            row=(src,lod['sha256'],int(lod['bytes']))
            if dst in packs and packs[dst]!=row:raise ValueError('Conflicting stage target')
            packs[dst]=row;source_paths.add(src)
    if len(packs)>MAX_PACKS or sum(x[2] for x in packs.values())>MAX_TOTAL_BYTES:raise ValueError('Citizen pack cap exceeded')
    if args.manifest_only:
        for name in sorted(source_paths):print('/'+str(name))
        return
    report=[]
    for dst,(src,sha,size) in sorted(packs.items()):
        source=(root/src).resolve();target=(project/dst).resolve()
        if not source.is_relative_to(root) or not target.is_relative_to(project) or not 0<size<=MAX_PACK_BYTES or not source.is_file() or source.stat().st_size!=size or digest(source)!=sha:raise ValueError(f'Pack integrity failure: {src}')
        with source.open('rb') as f:
            if f.read(4)!=b'glTF':raise ValueError(f'Invalid GLB: {src}')
        target.parent.mkdir(parents=True,exist_ok=True)
        if target.exists():
            if target.stat().st_size!=size or digest(target)!=sha:raise ValueError(f'Won’t overwrite changed target: {dst}')
        else:
            with source.open('rb') as fi,target.open('xb') as fo:shutil.copyfileobj(fi,fo)
        if digest(target)!=sha:raise ValueError('Staged hash differed')
        report.append({'repo_path':str(src),'target':str(dst),'sha256':sha,'bytes':size})
    print(json.dumps({'status':'verified','packs':len(report),'bytes':sum(x['bytes'] for x in report),'entries':report},indent=2))

if __name__=='__main__':main()
