#!/usr/bin/env python3
"""Derive one read-only guide entry per authored citizen appearance."""
import argparse,json
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument('--root',type=Path,default=Path(__file__).resolve().parents[2])
p.add_argument('--check',action='store_true')
args=p.parse_args()
root=args.root
data=root/'world_generation/game/data'
base=data/'asset_profiles'
species=['Human','Neanderthal-inspired lineage','Denisovan-inspired lineage','Homo erectus-inspired lineage','Homo floresiensis-inspired lineage','Sylvan','Stonekin','Marshborn','Tidefolk','Dunewalkers','Frostbound','Aerie','Noctari','Verdant Mycari','Astral Nomads']
archive={r['id']:r for r in json.loads((root/'assets_archive/v1_archive_index.json').read_text())['entries']}
records={}
for row in json.loads((data/'citizen_visual_registry.json').read_text())['archetypes']:
    aid=row['id']
    name=species[int(row['species_id'].split('-')[1])-1]
    stage=row['stage'].replace('_',' ')
    sex=row['sex']
    active=archive[aid]['status']=='core_citizen'
    records[aid]={
        'name':f'{name} · {stage} {sex} · {row["variant"]:02d}',
        'description':f'Authored {stage} {sex} {name} appearance, visual variant {row["variant"]}. Model height {row["height_m"]} m; appearance is not an individual identity or biological specification.',
        'category':'Citizens and species',
        'use':'Represents a citizen with matching species, life stage and appearance. Actual needs, skills, occupations and tasks come from the simulation, not this visual model.',
        'find':'Used by the independent settlement and citizen renderer for matching active population records.' if active else 'Preserved in the archived visual library; not part of the compact Android V1 roster.',
        'acquire':'Not a crafted item. A citizen must exist in the authoritative population through a valid arrival or lifecycle event; this appearance never creates a citizen.',
        'status':'Compact roster appearance; not a population grant.' if active else 'Archived appearance; no active spawn or playable species entitlement implied.',
        'source':'world_generation/game/data/citizen_visual_registry.json',
        'citizen_visual':{k:row[k] for k in ('species_id','stage','sex','variant','height_m','rig_family')}
    }
idx=json.loads((base/'index.json').read_text())
idx['counts']['CIT']=len(records)
idx['primary_count']=sum(v for k,v in idx['counts'].items() if k!='JUV')
idx['source']='completed assets.md, citizen visual registry and canonical resource/species/plant registry; all primary IDs and dedicated age variants'
for path,obj in [(base/'CIT.json',{'schema':1,'records':records}),(base/'index.json',idx)]:
    output=json.dumps(obj,ensure_ascii=False,indent=2)+'\n'
    if args.check: assert path.read_text()==output, f'Stale {path.name}'
    else: path.write_text(output)
print(f'{len(records)} exact citizen profiles')
