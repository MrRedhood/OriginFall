"""Audit actual authored GLB LODs, not synthetic mesh reductions.
Create a bounded runtime ID allowlist and development evidence.
"""
from pathlib import Path
import argparse,collections,hashlib,json,struct
root=Path(__file__).resolve().parents[1]
bindings=json.loads((root/'data/vegetation_motion_bindings.json').read_text())
def scan(pack):
    path=root/'natural_assets'/pack
    with path.open('rb') as f:
        assert f.read(4)==b'glTF'
        f.read(8);size,typ=struct.unpack('<II',f.read(8));assert typ==0x4e4f534a
        j=json.loads(f.read(size))
    nodes={}
    for n in j['nodes']:
        if 'mesh' not in n:continue
        parts=j['meshes'][n['mesh']]['primitives']
        a=[j['accessors'][x['attributes']['POSITION']] for x in parts]
        mi=[min(x['min'][i] for x in a) for i in range(3)]
        ma=[max(x['max'][i] for x in a) for i in range(3)]
        mats=tuple(x['material'] for x in parts)
        acc={x['indices'] for x in parts}
        for part in parts:acc.update(part['attributes'].values())
        views={j['accessors'][k]['bufferView'] for k in acc}
        nodes[n.get('name','')]={'triangles':sum(j['accessors'][x['indices']]['count']//3 for x in parts),'material_indices':list(mats),'material_names':[j['materials'][i]['name'] for i in mats],
            'min':mi,'max':ma,'size':[ma[i]-mi[i] for i in range(3)],'geometry_buffer_views':sorted(views),'geometry_bytes':sum(j['bufferViews'][v]['byteLength'] for v in views)}
    return nodes,j['bufferViews'],{'bytes':path.stat().st_size,'sha256':hashlib.sha256(path.read_bytes()).hexdigest()}
packs={p:scan(p) for p in sorted(set(v['pack'] for v in bindings.values()))}
def bounds_reasons(variant,base):
    ratio=[variant['size'][i]/base['size'][i] if base['size'][i]>.0001 else 1.0 for i in range(3)]
    reasons=[]
    if not (.85<=ratio[1]<=1.15 and .65<=ratio[0]<=1.35 and .65<=ratio[2]<=1.35):reasons.append('bounds')
    if abs(variant['min'][1]-base['min'][1])>.12*max(base['size'][1],.01):reasons.append('ground_origin')
    return reasons,ratio
rows=[];low=[];high=[];counts=collections.Counter();pack_cost={}
for id,b in bindings.items():
    d,views,pinfo=packs[b['pack']]
    a,r,c=[d[id+'_'+tier] for tier in ['R0','R1','R2']]
    hwhy,hratio=bounds_reasons(a,r)
    lwhy,lratio=bounds_reasons(c,r)
    if a['material_indices']!=r['material_indices']:hwhy.append('materials')
    if a['triangles']<1.3*r['triangles'] or a['triangles']>1000:hwhy.append('detail_budget')
    if c['triangles']<=6 or any('Far Cutout' in n for n in c['material_names']):lwhy.append('baked_card_or_planar')
    if c['material_indices']!=r['material_indices']:lwhy.append('materials')
    if c['triangles']>.75*r['triangles']:lwhy.append('insufficient_reduction')
    for why in lwhy:counts['R2_'+why]+=1
    for why in hwhy:counts['R0_'+why]+=1
    base_views=set(r['geometry_buffer_views'])
    cost=pack_cost.setdefault(b['pack'],{'low_far_extra_views':set(),'high_near_extra_views':set(),'baseline_views':set()})
    cost['baseline_views'].update(base_views)
    if not lwhy:
        low.append(id);cost['low_far_extra_views'].update(c['geometry_buffer_views'])
    if not hwhy:
        high.append(id);cost['high_near_extra_views'].update(a['geometry_buffer_views'])
    rows.append({'id':id,'name':b['name'],'kind':b['kind'],'pack':b['pack'],'R0':a,'R1':r,'R2':c,'low_far_allowed':not lwhy,'high_near_allowed':not hwhy,'low_reasons':lwhy,'high_reasons':hwhy,'low_extent_ratios':lratio,'high_extent_ratios':hratio})
pack_report={}
for name,cost in pack_cost.items():
    _,views,pinfo=packs[name]
    byte_counts={}
    for key,indices in cost.items():
        selected=indices if key=='baseline_views' else indices-cost['baseline_views']
        byte_counts[key+'_bytes']=sum(views[i]['byteLength'] for i in selected)
    pack_report[name]={**pinfo,**byte_counts}
policy={'schema':1,'low_far_ids':sorted(low),'high_near_ids':sorted(high)}
(root/'data/vegetation_lod_policy.json').write_text(json.dumps(policy,indent=2)+'\n')
summary={'bindings':len(bindings),'packs':len(packs),'staged_glb_bytes':sum(x[2]['bytes'] for x in packs.values()),'R0_total_triangles':sum(r['R0']['triangles'] for r in rows),'R1_total_triangles':sum(r['R1']['triangles'] for r in rows),'R2_total_triangles':sum(r['R2']['triangles'] for r in rows),'low_far_allowed':len(low),'low_far_R1_triangles':sum(r['R1']['triangles'] for r in rows if r['low_far_allowed']),'low_far_R2_triangles':sum(r['R2']['triangles'] for r in rows if r['low_far_allowed']),'high_near_allowed':len(high),'high_near_R1_triangles':sum(r['R1']['triangles'] for r in rows if r['high_near_allowed']),'high_near_R0_triangles':sum(r['R0']['triangles'] for r in rows if r['high_near_allowed']),'reasons':dict(counts),'all_allowed_variant_material_indices_exact':True}
for name in ['low_far_extra_views_bytes','high_near_extra_views_bytes']:
    summary[name+'_all_packs']=sum(r[name] for r in pack_report.values())
    summary[name+'_worst_eight_packs']=sum(sorted((r[name] for r in pack_report.values()),reverse=True)[:8])
report={'summary':summary,'packs':pack_report,'rows':rows}
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('--report',type=Path,default=root/'verification/flora_lod_policy_audit.json')
out=parser.parse_args().report
out.parent.mkdir(parents=True,exist_ok=True)
out.write_text(json.dumps(report,indent=2)+'\n')
print(json.dumps(summary,indent=2))
