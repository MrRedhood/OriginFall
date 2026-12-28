import json,struct,hashlib
from pathlib import Path
root=Path(__file__).parent
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
total=0;hashes=set();tests=0
for p in sorted((root/'registry').glob('*.json')):
 d=json.loads(p.read_text())
 for tier in ['R0','R1']:
  f=root/next(iter(d['archetypes'].values()))[tier]['pack']
  with f.open('rb') as s:
   assert s.read(4)==b'glTF';s.read(8);n,t=struct.unpack('<II',s.read(8));g=json.loads(s.read(n))
  nodes=g['nodes'];node_by_name={x['name']:x for x in nodes if 'name'in x}
  root_indices=set(g['scenes'][g.get('scene',0)]['nodes'])
  for id,item in d['archetypes'].items():
   rec=item[tier];name=rec['node'];rt=node_by_name[name];assert nodes.index(rt) in root_indices;assert not rt.get('translation') or rt['translation']==[0,0,0];tests+=2
   mesh_node=node_by_name[name+'_Body'];mesh=g['meshes'][mesh_node['mesh']]
   rec['materials']=[g['materials'][x['material']]['name'] for x in mesh['primitives']]
   rec['material_semantics']={x: ('cloth' if x.startswith('woven') or x.startswith('trim') else 'hair' if x.startswith('hair') else 'fixed_species_palette') for x in rec['materials']}
   rec['animation_names']=[a['name'] for a in g['animations'] if a['name'].startswith(name+'_')]
   assert len(rec['animation_names'])==2;tests+=1
   rec['pack_sha256']=sha(f)
   tri=sum(g['accessors'][x['indices']]['count']//3 for x in mesh['primitives']);assert tri==rec['triangles'];assert tri <= (1500 if tier=='R0' else 500);tests+=2
   rec['material_count']=len(rec['materials']);rec['source']='sources/'+p.stem+'.blend'
   rec['source_sha256']=sha(root/rec['source'])
   if tier=='R0':
    assert rec['geometry_sha256'] not in hashes;hashes.add(rec['geometry_sha256']);total+=1
   # animation targets must belong to the selected actor subtree, not other actors.
   idx=nodes.index(rt)
   def descendants(j):
    return {j}.union(*(descendants(x) for x in nodes[j].get('children',[])))
   sub=descendants(idx)
   for a in g['animations']:
    if a['name'] in rec['animation_names']:
     assert len(a['channels'])>0 and all(ch['target']['node'] in sub for ch in a['channels']); tests+=1
 p.write_text(json.dumps(d,indent=2)+'\n')
print('Validated',total,'unique R0 geometry hashes;',tests,'GLB root, mesh budget, and own-subtree animation checks.')
files=[root/'build.py',root/'qa_manifest.py',root/'qa/godot/probe.gd',root/'qa/godot/extract_probe.gd',root/'qa/godot/project.godot',root/'README.md']+list((root/'sources').glob('*.blend'))+list((root/'packs').glob('*.glb'))+list((root/'registry').glob('*.json'))+list((root/'qa').glob('*.png'))+[root/'qa/godot_probe.log',root/'qa/godot_extract.log',root/'qa/godot_import.log']
(root/'payload_manifest.json').write_text(json.dumps({'primary_archetypes':total,'files':[{'path':str(x.relative_to(root)),'sha256':sha(x),'bytes':x.stat().st_size} for x in sorted(files)]},indent=2)+'\n')
