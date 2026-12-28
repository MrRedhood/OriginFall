"""Verify actual GLB source hashes, compact geometry, weights, PBR and age-appropriate clips."""
from pathlib import Path
import json,math,struct,hashlib,zlib
R=Path(__file__).resolve().parents[3]
M=json.loads((R/'docs/assets/citizen_human_early_life_registry.json').read_text())
checks=0;seen=set();noms=set()
def ck(ok,msg):
 global checks
 assert ok,msg
 checks+=1
def png_extrema(raw):
 ck(raw[:8]==b'\x89PNG\r\n\x1a\n','embedded PNG')
 w,h,d,ct,_,_,it=struct.unpack_from('>IIBBBBB',raw,16);ck((w,h,d,it)==(128,128,8,0) and ct in (2,6),'bounded normal atlas')
 channels=3 if ct==2 else 4;stride=w*channels;chunks=[];off=8
 while off+12<=len(raw):
  ln,kind=struct.unpack_from('>I4s',raw,off)
  if kind==b'IDAT':chunks.append(raw[off+8:off+8+ln])
  off+=12+ln
 buf=zlib.decompress(b''.join(chunks));ck(len(buf)==h*(stride+1),'bounded decoded image')
 prev=bytearray(stride);low=[255]*3;high=[0]*3
 for y in range(h):
  k=buf[y*(stride+1)];line=bytearray(buf[y*(stride+1)+1:(y+1)*(stride+1)])
  for i in range(stride):
   a=line[i-channels] if i>=channels else 0;b=prev[i];c=prev[i-channels] if i>=channels else 0
   if k==1:f=a
   elif k==2:f=b
   elif k==3:f=(a+b)//2
   elif k==4:
    p=a+b-c;pa=abs(p-a);pb=abs(p-b);pc=abs(p-c);f=a if pa<=pb and pa<=pc else b if pb<=pc else c
   else:assert k==0;f=0
   line[i]=(line[i]+f)&255;q=i%channels
   if q<3:low[q]=min(low[q],line[i]);high[q]=max(high[q],line[i])
  prev=line
 ck(low[2]>200 and high[0]-low[0]>4,'actual varying nonblack normal map pixels')
ck(len(M['records'])==12 and len({r['id'] for r in M['records']})==12,'12 exact new identities')
expected={f'CIT-SPC-000001-{s}-{p}-{v:02d}' for s in ('infant','young-child','adolescent') for p in ('male','female') for v in (1,2)}
ck({r['id'] for r in M['records']}==expected,'exact queue IDs only')
for row in M['records']:
 stage=row['stage'];infant=stage=='infant';p=R/row['runtime'];b=p.read_bytes()
 ck(hashlib.sha256(b).hexdigest()==row['sha256'] and len(b)==row['bytes']<2*1024**2,'exact compact GLB hash and bytes')
 ck(hashlib.sha256((R/row['source']).read_bytes()).hexdigest()==row['source_sha256'],'exact Blender source SHA')
 magic,version,total,ln,kind=struct.unpack_from('<4sIIII',b);ck((magic,version,total,kind)==(b'glTF',2,len(b),0x4e4f534a),'GLB header')
 g=json.loads(b[20:20+ln]);base=28+ln
 def arr(idx,raw=False):
  a=g['accessors'][idx];v=g['bufferViews'][a['bufferView']];fmt={5121:'B',5123:'H',5125:'I',5126:'f'}[a['componentType']];num=1 if a['type']=='SCALAR' else int(a['type'][-1]);fmt=struct.Struct('<'+fmt*num);off=base+v.get('byteOffset',0)+a.get('byteOffset',0);stride=v.get('byteStride',fmt.size)
  if raw:return b[off:off+a['count']*fmt.size]
  out=[fmt.unpack_from(b,off+j*stride) for j in range(a['count'])]
  if a.get('normalized'):
   maxn={5121:255,5123:65535,5125:4294967295}[a['componentType']];out=[tuple(x/maxn for x in q) for q in out]
  return out
 ck(len(g['skins'])==1 and len(g['skins'][0]['joints'])==(6 if infant else 18),'actual age-specific skin')
 clips={a['name'] for a in g['animations']}
 ck(clips==set(row['clips'])==({'idle_rest_breathing'} if infant else {'idle','walk'}),'exact safe clip set')
 # Inspect actual animation output: infant root/limbs cannot move like a walking actor.
 if infant:
  varied=[]
  for a in g['animations']:
   for ch in a['channels']:
    nodes=g['nodes'][ch['target']['node']]['name'];path=ch['target']['path'];vals=arr(a['samplers'][ch['sampler']]['output'])
    spread=max(max(v[i] for v in vals)-min(v[i] for v in vals) for i in range(len(vals[0])))
    if spread>.0001:varied.append((nodes,path))
  ck(set(varied)=={('head','rotation'),('chest','scale')},'actual infant motion restricted to chest breathing and tiny head turn')
 ck(2<=len(g['images'])<=3 and not any('uri' in x for x in g['buffers']),'packed bounded original textures')
 for im in g['images']:
  v=g['bufferViews'][im['bufferView']];off=base+v.get('byteOffset',0);png_extrema(b[off:off+v['byteLength']])
 ck({m['name'] for m in g['materials']}==set(row['material_names']),'exact named material semantics')
 ck(sum('normalTexture' in m for m in g['materials'])>=3,'actual PBR normal textures used')
 nodes={n['name']:n for n in g['nodes']};geometry=hashlib.sha256()
 for tier,name in enumerate(row['lod_nodes']):
  prims=g['meshes'][nodes[name]['mesh']]['primitives'];tris=sum(g['accessors'][q['indices']]['count']//3 for q in prims)
  ck(tris==row['triangles'][tier] and tris<=(10000 if tier==0 else 1000),'actual tier triangles')
  pts=[];blended=0
  for pr in prims:
   attrs=pr['attributes'];ck({'POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0'}<=set(attrs),'real normals/UV/weights')
   xyz=arr(attrs['POSITION']);joints=arr(attrs['JOINTS_0']);weights=arr(attrs['WEIGHTS_0']);ix=arr(pr['indices']);pts.extend(xyz)
   ck(all(math.isfinite(x) for v in xyz for x in v),'finite actual vertices')
   ck(len(xyz)==len(joints)==len(weights) and all(all(0<=j<(6 if infant else 18) for j in js) for js in joints),'skin joint range')
   ck(all(abs(sum(w)-1)<.003 and min(w)>=0 for w in weights),'normalized skin weights')
   ck(all(0<=j[0]<len(xyz) for j in ix),'valid triangle indexes')
   blended+=sum(sum(x>.01 for x in w)>1 for w in weights)
   if tier==0:geometry.update(arr(attrs['POSITION'],True))
  ck(blended>5,'actual blended weights for both active LODs')
  mins=[min(v[i] for v in pts) for i in range(3)];maxs=[max(v[i] for v in pts) for i in range(3)];ext=[b-a for a,b in zip(mins,maxs)]
  ck(mins[1]>=-.002,'local y-up floor origin')
  if infant:ck(ext[2]>.50 and ext[1]<.20 and ext[2]>ext[1]*3.1,'supine infant geometry rather than adult scale')
  elif stage=='young-child':ck(.83<ext[1]<1.06,'authored young-child height')
  else:ck(1.37<ext[1]<1.66,'authored adolescent height')
 digest=geometry.hexdigest();ck(digest==row['r0_position_sha256'] and digest not in seen,'unique actual exported R0 geometry');seen.add(digest)
ck(len(seen)==12,'all 12 unique')
print('EARLY_LIFE_BINARY_QA_OK',checks,'checks')
