import struct,json,hashlib,math,pathlib
p=pathlib.Path(__file__).parent
f=p/'Priority_Resources_Seeds_002.glb'; b=f.read_bytes()
magic,version,length=struct.unpack_from('<4sII',b);assert magic==b'glTF' and length==len(b) and version==2
n,t=struct.unpack_from('<II',b,12);g=json.loads(b[20:20+n]);bn,bt=struct.unpack_from('<II',b,20+n);buf=b[28+n:28+n+bn]
def data(i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];fmt={5126:'f',5125:'I',5123:'H',5121:'B'}[a['componentType']];num={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']];size=struct.calcsize(fmt)*num;stride=v.get('byteStride',size);start=v.get('byteOffset',0)+a.get('byteOffset',0);return [struct.unpack_from('<'+fmt*num,buf,start+j*stride) for j in range(a['count'])]
hashes={};rows=[];m=json.loads((p/'manifest.json').read_text())
expected={a['id']+'_'+tier:t for a in m['assets'] for tier,t in a['lod_triangles'].items() if tier!='MASTER'}
for node in g['nodes']:
 if 'mesh' not in node:continue
 pr=g['meshes'][node['mesh']]['primitives'][0]; vs=data(pr['attributes']['POSITION']); ix=[x[0] for x in data(pr['indices'])];assert 'COLOR_0' in pr['attributes'];assert all(0<=i<len(vs) for i in ix)
 deg=0
 for i in range(0,len(ix),3):
  a,b,c=(vs[ix[i+j]] for j in range(3));u=[b[k]-a[k] for k in range(3)];v=[c[k]-a[k] for k in range(3)]
  cr=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]]
  if sum(x*x for x in cr)<1e-12:deg+=1
 assert deg==0,(node['name'],deg)
 h=hashlib.sha256(repr((vs,ix)).encode()).hexdigest();assert h not in hashes,(node["name"],hashes.get(h));hashes[h]=node["name"]
 assert expected[node['name']]==len(ix)//3
 rows.append({'node':node['name'],'triangles':len(ix)//3,'vertices':len(vs),'degenerate':deg,'geometry_sha256':h})
assert len(rows)==len(expected)==84 and len(g['materials'])==1
qa={'meshes':rows,'unique_geometry':len(hashes),'materials':1,'texture_bytes':0,'bytes':len(f.read_bytes()),'sha256':hashlib.sha256(f.read_bytes()).hexdigest()}
(p/'geometry.json').write_text(json.dumps(qa,indent=2)); print(f"Validated {len(rows)} unique, nondegenerate meshes; {len(g['materials'])} material; {len(f.read_bytes())} bytes")
