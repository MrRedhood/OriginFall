#!/usr/bin/env python3
"""Stage exact, checked existing GLB packs in the Godot subproject, not duplicate Git blobs."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import tempfile

def digest(path):
    h=hashlib.sha256()
    with path.open('rb') as f:
        for block in iter(lambda:f.read(1<<20),b''):h.update(block)
    return h.hexdigest()

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--repo-root',type=Path,default=Path(__file__).resolve().parents[2])
    parser.add_argument('--verify-only',action='store_true')
    args=parser.parse_args()
    root=args.repo_root.resolve()
    project=root/'world_generation'
    records=json.loads((project/'game/data/building_definitions.json').read_text())['records']
    manifest=json.loads((project/'game/data/building_asset_manifest.json').read_text())
    if manifest.get('schema')!=1: raise RuntimeError('Unsupported building asset schema')
    expected={}
    for row in records:
        file=row['pack_file']
        if file not in expected:expected[file]={'path':row['asset_path'],'ids':set(),'meshes':set()}
        if row['asset_path']!=expected[file]['path']:raise RuntimeError('Pack basename collision')
        expected[file]['ids'].add(row['id'])
        expected[file]['meshes'].update(row['id']+'_'+role for role in row['mesh_roles'].values())
    if len(expected)!=len(manifest['packs']) or sum(len(x['ids']) for x in expected.values())!=manifest['model_count'] or sum(len(x['meshes']) for x in expected.values())!=manifest['required_mesh_count']: raise RuntimeError('Definition/pack manifest mismatch')
    seen=set();mapping={}
    for row in manifest['packs']:
        name=row['file'];source_rel=Path(row['repository_path'])
        if name in seen or name not in expected or name!=source_rel.name or name!=Path(name).name or source_rel.is_absolute() or '..' in source_rel.parts or source_rel.parts[:3]!=('assets','runtime','buildings') or not name.endswith('.glb'):
            raise RuntimeError('Unsafe/duplicate building pack path')
        if len(source_rel.parts) not in [4,5] or (len(source_rel.parts)==5 and source_rel.parts[3]!='priority'):raise RuntimeError('Pack path unapproved')
        if row['path']!='res://game/building_assets/'+name or expected[name]['path']!=str(source_rel) or set(row['model_ids'])!=expected[name]['ids'] or set(row['mesh_names'])!=expected[name]['meshes']:
            raise RuntimeError('Pack registry mismatch')
        src=(root/source_rel).resolve()
        if not src.is_relative_to(root) or not src.is_file() or src.stat().st_size!=row['bytes'] or digest(src)!=row['sha256']:raise RuntimeError('Canonical pack missing/hash mismatch: '+str(source_rel))
        mapping[name]=(src,row['sha256'])
        seen.add(name)
    dest=project/'game/building_assets'
    if dest.exists() and not dest.resolve().is_relative_to(project.resolve()):raise RuntimeError('Unapproved stage directory')
    if args.verify_only:
        for name,(_,sha) in mapping.items():
            path=dest/name
            if not path.is_file() or digest(path)!=sha:raise RuntimeError('Missing/mismatched staged pack: '+name)
    else:
        dest.mkdir(parents=True,exist_ok=True)
        for name,(src,sha) in mapping.items():
            path=dest/name
            if path.is_file() and digest(path)==sha:continue
            fd,tmp=tempfile.mkstemp(prefix=name+'.',suffix='.tmp',dir=dest);os.close(fd)
            try:
                shutil.copyfile(src,tmp)
                if digest(Path(tmp))!=sha:raise RuntimeError('Copy integrity mismatch')
                os.replace(tmp,path)
            finally:
                if os.path.exists(tmp):os.remove(tmp)
    print('BUILDING_ASSET_STAGING_OK',len(mapping),'files',sum(src.stat().st_size for src,_ in mapping.values()),'bytes',manifest['model_count'],'canonical building types',manifest['required_mesh_count'],'explicit runtime roles')

if __name__=='__main__':main()
