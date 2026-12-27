import struct,json,hashlib,math,pathlib
p=pathlib.Path(__file__).parent;f=p/'Priority_Fictional_Grazers_001.glb';b=f.read_bytes();magic,version,length=struct.unpack_from('<4sII',b);assert magic==b'glTF' and length==len(b) and version==2
n,t=struct.unpack_from('<II',b,12);g=json.loads(b[20:20+n]);bn,bt=struct.unpack_from('<II',b,20+n);buf=b[28+n:28+n+bn]
def data(i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];fmt={5126:'f',5125:'I',5123:'H',5121:'B'}[a['componentType']];num={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];size=struct.calcsize(fmt)*num;stride=v.get('byteStride',size);start=v.get('byteOffset',0)+a.get('byteOffset',0);return [struct.unpack_from('<'+fmt*num,buf,start+j*stride) for j in range(a['count'])]
hashes=set();rows=[];bad=[]
for node in g['nodes']:
 if 'mesh' not in node:continue
 pr=g['meshes'][node['mesh']]['primitives'][0];vs=data(pr['attributes']['POSITION']);ix=[x[0] for x in data(pr['indices'])];assert 'COLOR_0' in pr['attributes'];assert all(0<=i<len(vs) for i in ix)
 deg=0
 for i in range(0,len(ix),3):
  a,b,c=(vs[ix[i+j]] for j in range(3));u=[b[k]-a[k] for k in range(3)];v=[c[k]-a[k] for k in range(3)]
  cr=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]]
  if sum(x*x for x in cr)<1e-18:deg+=1
 if deg:bad.append((node['name'],deg))
 h=hashlib.sha256(repr((vs,ix)).encode()).hexdigest();assert h not in hashes;hashes.add(h)
 skinned='skin' in node
 if skinned:
  assert 'JOINTS_0' in pr['attributes'] and 'WEIGHTS_0' in pr['attributes']
  weights=data(pr['attributes']['WEIGHTS_0']);assert all(abs(sum(v)-1)<.001 for v in weights)
 rows.append({'node':node['name'],'triangles':len(ix)//3,'vertices':len(vs),'degenerate':deg,'geometry_sha256':h,'skinned':skinned})
print('DEGENERATE',bad)
assert len(rows)==24 and len(g['materials'])==1 and not bad and len(g.get('skins',[]))==8 and len(g.get('animations',[]))==24
assert len(g.get('images',[]))==1 and 'baseColorTexture' in g['materials'][0]['pbrMetallicRoughness']
assert all('TEXCOORD_0' in m['primitives'][0]['attributes'] for m in g['meshes'])
def descendants(i):return {i}|set().union(*(descendants(j) for j in g['nodes'][i].get('children',[])))
for a in g['animations']:
 prefix=a['name'].split('_')[0];rid=next(i for i,n in enumerate(g['nodes']) if n['name']==prefix+'_rig');assert all(c['target']['node'] in descendants(rid) for c in a['channels'])
qa={'meshes':rows,'unique_geometry':len(hashes),'skins':len(g['skins']),'animations':len(g['animations']),'materials':1,'texture_bytes':g['bufferViews'][g['images'][0]['bufferView']]['byteLength'],'texture_decoded_rgba_bytes':512*512*4,'isolated_animations':True,'bytes':len(f.read_bytes()),'sha256':hashlib.sha256(f.read_bytes()).hexdigest()}
(p/'geometry_qa.json').write_text(json.dumps(qa,indent=2));print('verified',len(rows),'meshes')
