#!/usr/bin/env python3
"""Rebuild the normalized visual-only registry from checked authoring manifests.
Run from any directory: python world_generation/tools/build_citizen_visual_registry.py --repo-root .
Never generates citizens, names, population, or simulation state.
"""
from pathlib import Path
import argparse, hashlib, json

def main():
    ap=argparse.ArgumentParser();ap.add_argument('--repo-root',type=Path,required=True);ap.add_argument('--check',action='store_true');args=ap.parse_args();root=args.repo_root.resolve();rows=[]
    def load(p):return json.loads((root/p).read_text())
    def tier(path,node,tri,animations,visible_mesh=None,cloth=()):
        p=root/path;b=p.read_bytes();row={'repo_path':path,'path':'res://citizen_assets/'+path.removeprefix('assets/runtime/citizens/'),'node':node,'triangles':tri,'animations':list(animations),'sha256':hashlib.sha256(b).hexdigest(),'bytes':len(b),'cloth_materials':list(cloth)}
        if visible_mesh:row['visible_mesh']=visible_mesh
        return row
    human=load('docs/assets/citizen_hominins_registry.json')
    elders=load('docs/assets/citizen_human_elders_registry.json')
    assert all(r['species_id']=='SPC-000001' and r['stage']=='elder' for r in elders['records']) and len(elders['records'])==4
    early=load('docs/assets/citizen_human_early_life_registry.json')
    expected_early={f'CIT-SPC-000001-{stage}-{sex}-{variant:02d}' for stage in ('infant','young-child','adolescent') for sex in ('male','female') for variant in (1,2)}
    assert len(early['records'])==12 and {r['id'] for r in early['records']}==expected_early
    assert all(r['species_id']=='SPC-000001' and r['id']==f"CIT-SPC-000001-{r['stage']}-{r['sex']}-{r['variant']:02d}" and r['clips']==(['idle_rest_breathing'] if r['stage']=='infant' else ['idle','walk']) for r in early['records'])
    for r in human['records']+elders['records']+early['records']:
        cloth=r.get('material_semantics',{}).get('cloth',[]);a={k:r[k] for k in ['id','species_id','stage','sex','variant','height_m','rig_family','r0_position_sha256']};a['bones']=r['bones'];a['cloth_materials']=cloth;a['lods']={}
        for i,t in enumerate(['R0','R1']):a['lods'][t]=tier(r['runtime'],r['id'],r['triangles'][i],r['clips'],r['lod_nodes'][i],cloth)
        assert a['lods']['R0']['sha256']==r['sha256'];rows.append(a)
    founders={r['founder_name'].lower():r['appearance_id'] for r in human['founder_appearance_bindings']}
    for sp in range(6,11):
        reg=load('docs/assets/citizen_species_006_010/SPC-%06d.json'%sp)
        for id,ld in reg['archetypes'].items():
            r=ld['R0'];a={'id':id,'species_id':r['species'],'stage':r['stage'],'sex':r['sex'],'variant':r['appearance_variant'],'height_m':r['height_m'],'rig_family':'fictional_006_010_v1','bones':r['bones'],'r0_position_sha256':r['geometry_sha256'],'cloth_materials':[],'lods':{}}
            for t,x in ld.items():
                tags=x.get('material_semantics',{});cloth=[k for k,v in tags.items() if v=='cloth'] if isinstance(tags,dict) else []
                if not cloth:cloth=[m for m in x.get('materials',[]) if any(m.startswith(k) for k in ['woven_outer','woven_trousers','trim'])]
                a['lods'][t]=tier('assets/runtime/citizens/'+Path(x['pack']).name,x['node'],x['triangles'],x['animation_names'],cloth=cloth);assert a['lods'][t]['sha256']==x['pack_sha256']
            rows.append(a)
    other=load('docs/assets/citizen_fictional_011_015_manifest.json')
    for r in other['models']:
        a={k:r[k] for k in ['id','species_id','stage','sex','variant','height_m','bones','variation_tags']};a['rig_family']='fictional_011_015_v1';a['r0_position_sha256']=r['geometry_sha256'];a['cloth_materials']=[]
        a['lods']={'R0':tier(r['runtime_path'],r['r0_node'],r['r0_triangles'],r['clip_names']), 'R1':tier(r['runtime_path'],r['r1_node'],r['r1_triangles'],[])};assert a['lods']['R0']['sha256']==r['runtime_sha256'];rows.append(a)
    rows.sort(key=lambda a:a['id']);ids={a['id'] for a in rows};groups={}
    for a in rows:groups.setdefault((a['species_id'],a['stage'],a['sex']),[]).append(a['id'])
    assert len(rows)==len(ids)==len({a['r0_position_sha256'] for a in rows}) and set(groups)=={(f'SPC-{sp:06d}',stage,sex) for sp in range(1,16) for stage in ('adult','child') for sex in ('male','female')}|{('SPC-000001',stage,sex) for stage in ('elder','infant','young-child','adolescent') for sex in ('male','female')} and min(map(len,groups.values()))>=2 and len(founders)==len(set(founders.values()))==5
    text=json.dumps({'schema':1,'scope':'Verified original citizen visual archetypes only; OriginAI retains authority for identity, name, biology and behavior.','archetypes':rows,'founder_bindings':founders},indent=2)+'\n';path=root/'world_generation/game/data/citizen_visual_registry.json'
    if args.check:assert path.read_text()==text,'Registry is not exactly reproducible'
    else:path.write_text(text)
    print(f'CITIZEN_REGISTRY_OK {len(rows)} primary archetypes {len(groups)} groups')
if __name__=='__main__':main()
