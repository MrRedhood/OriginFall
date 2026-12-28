import json, hashlib, struct, pathlib
R=pathlib.Path(__file__).resolve().parents[1]
M=json.loads((R/'docs/assets/citizen_fictional_011_015_manifest.json').read_text())
n=0
def ck(c,msg):
 global n
 assert c,msg
 n+=1
def readglb(p):
 b=p.read_bytes();magic,ver,total,jlen,kind=struct.unpack_from('<4sIIII',b)
 ck((magic,ver,total,kind)==(b'glTF',2,len(b),0x4e4f534a),str(p));return json.loads(b[20:20+jlen])
def tris(g,node):
 mesh=g['meshes'][node['mesh']];return sum(g['accessors'][p['indices']]['count']//3 for p in mesh['primitives'])
def descendants(g,i):
 a=[i]
 for j in g['nodes'][i].get('children',[]):a.extend(descendants(g,j))
 return a
ck(len(M['models'])==40,'model count');ck(len({r['id'] for r in M['models']})==40,'IDs');ck(len({r['geometry_sha256'] for r in M['models']})==40,'geometry')
for sp in M['species_ids']:
 rows=[r for r in M['models'] if r['species_id']==sp];g=readglb(R/rows[0]['runtime_path']);nodes={x['name']:i for i,x in enumerate(g['nodes'])};roots=g['scenes'][0]['nodes'];ck(len(rows)==8,sp);ck(len(g['materials'])==1,'material');ck(len(g['skins'])==8,'skins')
 for r in rows:
  ck(hashlib.sha256((R/r['runtime_path']).read_bytes()).hexdigest()==r['runtime_sha256'],'runtime sha')
  ck(hashlib.sha256((R/r['source_path']).read_bytes()).hexdigest()==r['source_sha256'],'source sha')
  i=nodes[r['r0_node']];m=nodes[r['r0_mesh']];j=nodes[r['r1_node']]
  d=descendants(g,i);ck(i in roots and j in roots and m in d,'self-contained scene')
  ck(tris(g,g['nodes'][m])==r['r0_triangles']<=1500,'r0 count');ck(tris(g,g['nodes'][j])==r['r1_triangles']<=500,'r1 count')
  skin=g['skins'][g['nodes'][m]['skin']];ck(set(skin['joints'])<=set(d),'local skin');ck(len(skin['joints'])==r['bones'],'bone count')
  for idx in (m,j):
   p=g['meshes'][g['nodes'][idx]['mesh']]['primitives'][0];ck('COLOR_0' in p['attributes'],'vertex palette')
  for a in g['animations']:
   if a['name'].startswith(r['id']):
    ck(all(c['target']['node'] in d for c in a['channels']),'animation local')
  anim=[a for a in g['animations'] if a['name'].startswith(r['id'])]
  ck(len(anim)==2,'two local animations');ck({a['name'].rsplit('__',1)[-1] for a in anim}=={'idle','walk'},'clip names')
  for a in anim:ck(len(a['channels'])>0,'channels')
print('CITIZEN_GLB_QA_PASS',n,'checks')
