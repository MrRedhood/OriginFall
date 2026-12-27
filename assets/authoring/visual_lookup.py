#!/usr/bin/env python3
"""Read checked visual indexes without importing Godot or loading any GLB.

Coverage validation checks the two developer indexes and exact checked register.
Use each index's independent verifier for original source/pack/node evidence.
"""
from __future__ import annotations
import argparse,json,re
from pathlib import Path

def unique(pairs):
    out={}
    for k,v in pairs:
        if k in out:raise ValueError('duplicate JSON key '+k)
        out[k]=v
    return out

def read(path):return json.loads(path.read_text(encoding='utf-8'),object_pairs_hook=unique)

def selected(root,identifier):
    if not re.fullmatch(r'(?:JUV-)?[A-Z]{3}-[0-9]{6}',identifier):raise ValueError('Invalid checked asset ID')
    if identifier.startswith('JUV-'):
        data=read(root/'world_generation/game/data/juvenile_model_bindings.json')['variants']
        if identifier not in data:return None
        r=data[identifier]
        return {'kind':'dedicated_age_variant','id':identifier,'adult_id':r['adult_species_id'],'runtime':r['repository_path'],'lod_nodes':r['lods'],'primary':False,'status':'checked age visual, not a new species or primary'}
    prefix,number=identifier.split('-')
    if prefix in ('BLD','PBL'):
        directory=root/'docs/assets/building_visual_index';idx=read(directory/'index.json');key=f'{prefix}-{int(number)//idx["bucket_divisor"]:04d}'
        if key not in idx['shards']:return None
        r=read(directory/idx['shards'][key]['file'])['records'].get(identifier)
    else:
        directory=root/'docs/assets/nonbuilding_visual_index';idx=read(directory/'index.json');key=prefix.lower()+'.json'
        if key not in idx['shards']:return None
        r=read(directory/key)['records'].get(identifier)
    if r is None:return None
    return {'kind':'checked_primary_visual','id':identifier,'primary':True,'record':r,'disclaimer':'Art reference only; buildability, stock ownership, and simulation are separate.'}

def coverage(root):
    source=(root/'completed assets.md').read_text(encoding='utf-8')
    primary=re.findall(r'^\| ✅ \| ([\w-]+) \|',source,re.M)
    age=re.findall(r'^\| ✅ age variant \| (JUV-[\w-]+) \| ([\w-]+) \|',source,re.M)
    if len(primary)!=len(set(primary)) or len(age)!=len(set(x[0] for x in age)):raise ValueError('Duplicate checked IDs')
    bdir=root/'docs/assets/building_visual_index';bidx=read(bdir/'index.json');ndir=root/'docs/assets/nonbuilding_visual_index';nidx=read(ndir/'index.json')
    seen={};pack_nodes=set();unresolved=[]
    for directory,shards,building in [(bdir,bidx['shards'],True),(ndir,nidx['shards'],False)]:
        for key,entry in shards.items():
            filename=entry['file'] if building else key;expected=entry['count'] if building else entry
            if Path(filename).name!=filename:raise ValueError('Unsafe shard '+filename)
            records=read(directory/filename)['records']
            if len(records)!=expected:raise ValueError('Shard count mismatch '+filename)
            for aid,row in records.items():
                if aid in seen or (aid.startswith(('BLD-','PBL-'))!=building):raise ValueError('Duplicate or misplaced index ID '+aid)
                name=row.get('name');pack=row.get('runtime') if building else row.get('pack');tiers=row.get('lod_nodes',{})
                seen[aid]=name
                if row.get('status')=='unresolved':unresolved.append(aid);continue
                if not pack or not pack.startswith('assets/runtime/') or '..' in Path(pack).parts or not pack.endswith('.glb'):raise ValueError('Unsafe pack '+str(pack))
                for tier,values in tiers.items():
                    if tier not in ('R0','R1','R2'):raise ValueError('Bad LOD tier '+tier)
                    for node in ([values] if isinstance(values,str) else values):
                        if (pack,node) in pack_nodes:raise ValueError('Duplicate indexed mesh role '+pack+':'+node)
                        pack_nodes.add((pack,node))
    if set(primary)!=set(seen):raise ValueError('Cross-index register difference: '+str(sorted(set(primary)^set(seen))[:10]))
    if unresolved:raise ValueError('Unresolved exact visual mappings: '+str(unresolved[:10]))
    arows=read(root/'world_generation/game/data/juvenile_model_bindings.json')['variants']
    if dict(age)!={k:v['adult_species_id'] for k,v in arows.items()} or not all(parent in seen for _,parent in age):raise ValueError('Separate age variant mismatches')
    if bidx['checked_count']+nidx['nonbuilding_primary_count']!=len(primary):raise ValueError('Index header counts mismatch')
    profiles=read(root/'world_generation/game/data/asset_profiles/index.json')
    if profiles['primary_count']!=len(primary) or profiles['age_variant_count']!=len(age):raise ValueError('Profile coverage count mismatch')
    return {'primary_count':len(seen),'building_primary_count':bidx['checked_count'],'nonbuilding_primary_count':nidx['nonbuilding_primary_count'],'unresolved':len(unresolved),'age_variant_count':len(age),'unique_indexed_lod_nodes':len(pack_nodes),'scope':'cross-index coverage only; use both dedicated validators for binary/evidence verification'}

def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--root',type=Path,default=Path.cwd());p.add_argument('--lookup');p.add_argument('--verify-coverage',action='store_true');a=p.parse_args()
    if bool(a.lookup)==a.verify_coverage:p.error('choose --lookup ID or --verify-coverage')
    try:
        result=coverage(a.root) if a.verify_coverage else selected(a.root,a.lookup)
        if result is None:raise ValueError('ID is not in the checked visual index')
        print(json.dumps(result,indent=2,ensure_ascii=False));return 0
    except (ValueError,OSError,KeyError,TypeError) as e:print(str(e));return 1
if __name__=='__main__':raise SystemExit(main())
