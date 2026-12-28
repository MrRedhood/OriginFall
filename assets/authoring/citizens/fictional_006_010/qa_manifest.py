import json,struct,hashlib,collections
from pathlib import Path
root=Path(__file__).parent
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
total=0;hashes=set();export_hashes=set();tests=0
for p in sorted((root/'registry').glob('*.json')):
 d=json.loads(p.read_text())
 for tier in ['R0','R1']:
  f=root/next(iter(d['archetypes'].values()))[tier]['pack']
  data=f.read_bytes();assert data[:4]==b'glTF';n,t=struct.unpack_from('<II',data,12);g=json.loads(data[20:20+n]);bin=data[28+n:]
  def read(i):
   a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];fm={5126:'f',5125:'I',5123:'H',5121:'B'}[a['componentType']]
   k={'VEC3':3,'VEC4':4,'SCALAR':1,'VEC2':2}[a['type']];fmt='<'+fm*k;st=v.get('byteStride',struct.calcsize(fmt));off=v.get('byteOffset',0)+a.get('byteOffset',0)
   return [struct.unpack_from(fmt,bin,off+j*st) for j in range(a['count'])]
  assert 6<=len(g.get('images',[]))<=8;tests+=1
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
   tri=sum(g['accessors'][x['indices']]['count']//3 for x in mesh['primitives']);assert tri==rec['triangles'];assert tri <= (10000 if tier=='R0' else 1000);tests+=2
   pos_hash=hashlib.sha256()
   for primitive in mesh['primitives']:
    for xyz in read(primitive['attributes']['POSITION']):pos_hash.update(struct.pack('<3f',*xyz))
   rec['exported_position_sha256']=pos_hash.hexdigest()
   if tier=='R0':
    assert rec['exported_position_sha256'] not in export_hashes;export_hashes.add(rec['exported_position_sha256']);tests+=1
   rec['material_count']=len(rec['materials']);assert rec['material_count']<=(9 if tier=='R0' else 5);tests+=1
   for primitive in mesh['primitives']:
    attrs=primitive['attributes'];assert all(k in attrs for k in ('POSITION','NORMAL','TEXCOORD_0','COLOR_0','JOINTS_0','WEIGHTS_0'));tests+=1
   cloth=next(x for x in mesh['primitives'] if g['materials'][x['material']]['name'].startswith('woven_outer'))
   mat=g['materials'][cloth['material']];pbr=mat['pbrMetallicRoughness']
   assert 'baseColorTexture' in pbr and 'baseColorFactor' in pbr and pbr['baseColorFactor']!=[1,1,1,1] and 'normalTexture' in mat;tests+=1
   if tier=='R0':
    pos=read(cloth['attributes']['POSITION']);indices=[x[0] for x in read(cloth['indices'])]
    unique={};remap=[];weld_weights={}
    joints=read(cloth['attributes']['JOINTS_0']);weights=read(cloth['attributes']['WEIGHTS_0'])
    for v,joint,weight in zip(pos,joints,weights):
     key=tuple(round(x,6) for x in v);remap.append(unique.setdefault(key,len(unique)))
     influence=sorted((j,round(w,6)) for j,w in zip(joint,weight) if w>0.000001)
     if key in weld_weights:assert weld_weights[key]==influence,('seam skin weight mismatch',name)
     else:weld_weights[key]=influence
    tests+=1
    edges=collections.Counter();graph=[set() for _ in unique]
    for i in range(0,len(indices),3):
     a,b,c=(remap[j] for j in indices[i:i+3]);assert len({a,b,c})==3
     for x,y in ((a,b),(b,c),(c,a)):edges[tuple(sorted((x,y)))]+=1;graph[x].add(y);graph[y].add(x)
    assert all(v==2 for v in edges.values()),('non-manifold exported tunic',name)
    left=set(range(len(unique)));q=[left.pop()]
    while q:
     for j in graph[q.pop()]:
      if j in left:left.remove(j);q.append(j)
    assert not left,('disconnected exported tunic',name);tests+=3
    rec['exported_garment_manifold']=True
   rec['source']='sources/'+p.stem+'.blend'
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
assert total==40,'Incomplete species batch'
assert 'Reopened source mesh/rig/packed texture checks: 400 failures: 0' in (root/'qa/source_probe.log').read_text(),'Source reopen checks missing'
assert 'Citizen Godot import checks: 1155; failures: 0' in (root/'qa/godot_probe.log').read_text(),'Godot checks missing'
assert '80/80; failures 0' in (root/'qa/godot_extract.log').read_text(),'Independent gait checks missing'
report=f'Validated {total} unique R0 geometry hashes; {tests} GLB root, bounded geometry/surfaces, shared textures, skinning attributes, manifold connected tunics and seam weights, and own-subtree animation checks.'
(root/'qa/structural.log').write_text(report+'\n');print(report)
files=[root/'build.py',root/'qa_manifest.py',root/'qa/godot/probe.gd',root/'qa/godot/extract_probe.gd',root/'qa/godot/project.godot',root/'README.md']+list((root/'sources').glob('*.blend'))+list((root/'packs').glob('*.glb'))+list((root/'registry').glob('*.json'))+list((root/'qa').glob('*.png'))+[root/'qa/godot_probe.log',root/'qa/godot_extract.log',root/'qa/godot_import.log',root/'qa/structural.log',root/'qa/source_probe.log',root/'render_existing.py']
(root/'payload_manifest.json').write_text(json.dumps({'primary_archetypes':total,'files':[{'path':str(x.relative_to(root)),'sha256':sha(x),'bytes':x.stat().st_size} for x in sorted(files)]},indent=2)+'\n')

