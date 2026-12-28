#!/usr/bin/env python3
"""Prove the normalized visual catalog changes only three existing rows."""
import json,sys
from pathlib import Path
before,after=map(Path,sys.argv[1:3])
rel='world_generation/game/data/citizen_visual_registry.json'
a=json.loads((before/rel).read_text());b=json.loads((after/rel).read_text())
m=json.loads((after/'docs/assets/practical_garment_manifest.json').read_text())
old={r['id']:r for r in a['archetypes']};new={r['id']:r for r in b['archetypes']};checked={r['id']:r for r in m['records']};count=0
def ck(x,msg):
 global count
 assert x,msg;count+=1
ck(len(a['archetypes'])==len(b['archetypes'])==len(old)==len(new)==138,'exact existing appearance count')
ck(set(old)==set(new) and a['founder_bindings']==b['founder_bindings'],'no identity/founder changes')
ck(set(checked)=={'CIT-SPC-000001-adult-male-02','CIT-SPC-000001-elder-male-01','CIT-SPC-000001-elder-female-01'},'exact approved non-founder rows')
for id,x in old.items():
 y=new[id]
 if id not in checked:ck(x==y,'all other exact normalized rows '+id);continue
 r=checked[id]
 for k in x:
  if k not in ['lods','cloth_materials','r0_position_sha256']:ck(x[k]==y[k],id+' exact visual group field '+k)
 ck(set(x['lods'])==set(y['lods'])=={'R0','R1'},id+' original tier identities')
 ck(y['cloth_materials']==list(dict.fromkeys(x['cloth_materials']+r['practical_garment_materials'])),id+' bounded additive cloth semantics')
 for tier,i in [('R0',0),('R1',1)]:
  ox=x['lods'][tier];ny=y['lods'][tier]
  for k in ('repo_path','path','node','visible_mesh','animations'):ck(ox[k]==ny[k],id+' exact role and native clip '+tier+' '+k)
  ck(ny['triangles']==r['triangles'][i] and ny['sha256']==r['sha256'] and ny['bytes']==r['bytes'],id+' exact new pack metadata')
  ck(ny['cloth_materials']==y['cloth_materials'],id+' checked explicit cloth semantics')
 ck(x['lods']['R1']['triangles']==y['lods']['R1']['triangles']==500,id+' unchanged lower mesh budget')
 ck(x['r0_position_sha256']!=y['r0_position_sha256'],id+' meaningful actual close geometry')
print('PRACTICAL_REGISTRY_DELTA_QA',count,'checks; 135 exact unchanged rows, 3 revised clothing meshes')
