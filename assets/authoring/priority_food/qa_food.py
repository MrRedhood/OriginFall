import struct,json,hashlib,math,pathlib,sys
from PIL import Image,ImageDraw
p=pathlib.Path(sys.argv[1]);f=next(p.glob('*.glb'));b=f.read_bytes()
magic,version,length=struct.unpack_from('<4sII',b);assert magic==b'glTF' and length==len(b) and version==2
n,t=struct.unpack_from('<II',b,12);g=json.loads(b[20:20+n]);bn,bt=struct.unpack_from('<II',b,20+n);buf=b[28+n:28+n+bn]
def data(i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];fmt={5126:'f',5125:'I',5123:'H',5121:'B'}[a['componentType']];num={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']];size=struct.calcsize(fmt)*num;stride=v.get('byteStride',size);start=v.get('byteOffset',0)+a.get('byteOffset',0);return [struct.unpack_from('<'+fmt*num,buf,start+j*stride) for j in range(a['count'])]
hashes=set();records=[];rows=json.loads((p/'rows.json').read_text())
for node in g['nodes']:
 if 'mesh' not in node:continue
 pr=g['meshes'][node['mesh']]['primitives'][0];vs=data(pr['attributes']['POSITION']);ix=[x[0] for x in data(pr['indices'])];assert 'COLOR_0' in pr['attributes'];assert all(0<=i<len(vs) for i in ix)
 deg=0
 for i in range(0,len(ix),3):
  a,b,c=(vs[ix[i+j]] for j in range(3));u=[b[k]-a[k] for k in range(3)];v=[c[k]-a[k] for k in range(3)]
  cr=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]]
  if sum(x*x for x in cr)<1e-18:deg+=1
 assert deg==0,(node['name'],deg)
 h=hashlib.sha256(repr((vs,ix)).encode()).hexdigest();assert h not in hashes,(node['name'],'duplicate geometry');hashes.add(h)
 records.append({'node':node['name'],'triangles':len(ix)//3,'vertices':len(vs),'degenerate':deg,'geometry_sha256':h})
assert len(records)==len(rows)*3 and len(g['materials'])==1
qa={'meshes':records,'unique_geometry':len(hashes),'materials':1,'texture_bytes':0,'bytes':len(f.read_bytes()),'sha256':hashlib.sha256(f.read_bytes()).hexdigest()}
(p/'geometry.json').write_text(json.dumps(qa,indent=2))
print([(x,max(r['triangles'] for r in records if r['node'].endswith(x))) for x in ['R0','R1','R2']])
# sheet plus icon atlas, every icon from inspected source render.
cols=5; width=240;height=265
sheet=Image.new('RGB',(cols*width,math.ceil(len(rows)/cols)*height),(30,34,37));draw=ImageDraw.Draw(sheet)
icons=Image.new('RGBA',(5*128,math.ceil(len(rows)/5)*128),(0,0,0,0))
for i,r in enumerate(rows):
 x=i%cols*width;y=i//cols*height;im=Image.open(p/(r['id']+'.png')).convert('RGBA');im.thumbnail((234,234));sheet.paste(im,(x+3,y+3),im)
 draw.text((x+6,y+238),r['id']+' '+r['name'][:23],fill=(245,245,245))
 icon=Image.open(p/(r['id']+'.png')).convert('RGBA');icon.thumbnail((128,128));icons.paste(icon,(i%5*128,i//5*128))
sheet.save(p/'contact.jpg',quality=90)
icons.save(p/'icon_atlas.png',optimize=True)
