import struct,json,hashlib,pathlib,sys,math,re
from PIL import Image, ImageDraw
from io import BytesIO
p=pathlib.Path(__file__).parent; f=next(p.glob('*.glb')); b=f.read_bytes()
magic,version,length=struct.unpack_from('<4sII',b);assert magic==b'glTF' and length==len(b) and version==2
n,t=struct.unpack_from('<II',b,12);g=json.loads(b[20:20+n]);bn,bt=struct.unpack_from('<II',b,20+n);buf=b[28+n:28+n+bn]
def data(i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];fmt={5126:'f',5125:'I',5123:'H',5121:'B'}[a['componentType']];num={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']];size=struct.calcsize(fmt)*num;stride=v.get('byteStride',size);start=v.get('byteOffset',0)+a.get('byteOffset',0);return [struct.unpack_from('<'+fmt*num,buf,start+j*stride) for j in range(a['count'])]
m=json.loads((p/'manifest.json').read_text());expected={r['id']+'_'+t:c for r in m['assets'] for t,c in r['triangle_counts'].items() if t!='MASTER'};hashes={};rows=[]
for node in g['nodes']:
 if 'mesh' not in node:continue
 pr=g['meshes'][node['mesh']]['primitives'][0];vs=data(pr['attributes']['POSITION']);ix=[x[0] for x in data(pr['indices'])];assert 'COLOR_0' in pr['attributes'] and 'TEXCOORD_0' in pr['attributes'];assert all(math.isfinite(x) for uv in data(pr['attributes']['TEXCOORD_0']) for x in uv);assert all(0<=i<len(vs) for i in ix)
 deg=0
 for i in range(0,len(ix),3):
  a,b,c=(vs[ix[i+j]] for j in range(3));u=[b[k]-a[k] for k in range(3)];v=[c[k]-a[k] for k in range(3)]
  cr=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]]
  if sum(x*x for x in cr)<1e-12:deg+=1
 assert deg==0,(node['name'],deg)
 h=hashlib.sha256(repr((vs,ix)).encode()).hexdigest();assert h not in hashes,(node['name'],hashes.get(h));hashes[h]=node['name']
 assert expected[node['name']]==len(ix)//3,(node['name'],expected[node['name']],len(ix)//3)
 bounds=[[round(min(v[k] for v in vs),4),round(max(v[k] for v in vs),4)] for k in range(3)]
 assert bounds[1][0]>=-.003 and bounds[1][1]>0.1,bounds
 rows.append({'node':node['name'],'triangles':len(ix)//3,'vertices':len(vs),'degenerate':deg,'geometry_sha256':h,'bounds':bounds})
assert len(rows)==len(expected)==len(hashes) and len(g['materials'])==1
assert len(g.get('images',[]))==1 and len(g.get('textures',[]))==1
assert g['materials'][0]['pbrMetallicRoughness']['baseColorTexture']['index']==0
iv=g['bufferViews'][g['images'][0]['bufferView']];io=iv.get('byteOffset',0);image_bytes=buf[io:io+iv['byteLength']];im=Image.open(BytesIO(image_bytes));assert im.size==(512,512)
qa={'meshes':rows,'unique_geometry':len(hashes),'materials':1,'texture_bytes':len(image_bytes),'texture_rgba8_bytes':512*512*4,'texture_sha256':hashlib.sha256(image_bytes).hexdigest(),'texture_size':[512,512],'bytes':f.stat().st_size,'sha256':hashlib.sha256(f.read_bytes()).hexdigest()}
(p/'geometry.json').write_text(json.dumps(qa,indent=2))
# create actual model thumbnail contact and native icon
im=Image.new('RGB',(1536,426*math.ceil(len(m['assets'])/4)), '#22282c'); dr=ImageDraw.Draw(im)
for i,r in enumerate(m['assets']):
 x=i%4*384;y=i//4*426;a=Image.open(p/(r['id']+'_R0.png')).convert('RGBA');im.paste(a,(x,y),a);dr.text((x+6,y+385),r['id']+' '+r['name'][:40],fill='white');a.thumbnail((160,160));a.save(p/(r['id']+'_icon.png'))
im.save(p/'contact.jpg',quality=90)
print(len(rows),'unique geometry; zero degenerate; triangle counts exact')
