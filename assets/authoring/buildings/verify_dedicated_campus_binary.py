import json,struct,pathlib,hashlib,math,zlib
R=pathlib.Path(__file__).resolve().parents[3]
M=json.loads((R/'docs/assets/dedicated_campus_exteriors_manifest.json').read_text())
P=json.loads((R/'world_generation/game/data/campus_visual_manifest.json').read_text())
n=0
def ck(q,msg):
 global n
 assert q,msg
 n+=1
p=R/P['packs'][0]['repository_path'];b=p.read_bytes();magic,ver,total,jlen,kind=struct.unpack_from('<4sIIII',b)
ck((magic,ver,total,kind)==(b'glTF',2,len(b),0x4e4f534a),'GLB header')
g=json.loads(b[20:20+jlen]);base=20+jlen+8
def arr(idx):
 a=g['accessors'][idx];v=g['bufferViews'][a['bufferView']];fmt={5126:'f',5123:'H',5121:'B',5125:'I'}[a['componentType']];size=struct.calcsize('<'+fmt);width=1 if a['type']=='SCALAR' else int(a['type'][-1]);off=base+v.get('byteOffset',0)+a.get('byteOffset',0);stride=v.get('byteStride',size*width)
 vals=[struct.unpack_from('<'+fmt*width,b,off+i*stride) for i in range(a['count'])]
 if a.get('normalized'):
  denom=255 if fmt=='B' else 65535;vals=[tuple(x/denom for x in r) for r in vals]
 return vals
def png_pixels(raw):
 ck(raw[:8]==b'\x89PNG\r\n\x1a\n','actual PNG')
 w,h,depth,ctype,_,_,interlace=struct.unpack_from('>IIBBBBB',raw,16)
 ck(depth==8 and ctype in (2,6) and interlace==0,'bounded PNG encoding')
 channels=3 if ctype==2 else 4;stride=w*channels;chunks=[];pos=8
 while pos+12<=len(raw):
  length,kind=struct.unpack_from('>I4s',raw,pos)
  if kind==b'IDAT':chunks.append(raw[pos+8:pos+8+length])
  pos+=12+length
 decoded=zlib.decompress(b''.join(chunks));ck(len(decoded)==h*(stride+1),'PNG decoded length')
 lo=[255]*channels;hi=[0]*channels;prev=bytearray(stride);pixels=[]
 for y in range(h):
  k=decoded[y*(stride+1)];line=bytearray(decoded[y*(stride+1)+1:(y+1)*(stride+1)])
  for x in range(stride):
   a=line[x-channels] if x>=channels else 0;bb=prev[x];c0=prev[x-channels] if x>=channels else 0
   if k==1:f=a
   elif k==2:f=bb
   elif k==3:f=(a+bb)//2
   elif k==4:
    v=a+bb-c0;pa=abs(v-a);pb=abs(v-bb);pc=abs(v-c0);f=a if pa<=pb and pa<=pc else bb if pb<=pc else c0
   else:assert k==0;f=0
   line[x]=(line[x]+f)&255;q=x%channels;lo[q]=min(lo[q],line[x]);hi[q]=max(hi[q],line[x])
  prev=line
  pixels.extend(line)
 return w,h,channels,lo,hi,bytes(pixels)
ck(len(M['records'])==15 and P['model_count']==15,'15 identities')
ck(len(g['nodes'])==len(g['meshes'])==len(g['scenes'][0]['nodes'])==75,'75 individually rooted runtime meshes')
ck(not g.get('animations') and not g.get('skins'),'static exteriors')
ck(len(g['materials'])==1,'one shared material')
mat=g['materials'][0];ck(mat['name']=='CampusExterior_PBR' and 'normalTexture' in mat and 'baseColorTexture' in mat['pbrMetallicRoughness'],'actual material atlas binding')
ck(len(g['images'])==2,'two embedded textures')
for image in g['images']:
 v=g['bufferViews'][image['bufferView']];off=base+v.get('byteOffset',0);w,h,ch,lo,hi,pixels=png_pixels(b[off:off+v['byteLength']])
 ck((w,h)==(512,512),'atlas bounds')
 if 'Normal' in image['name']:ck(lo[2]>200 and hi[0]-lo[0]>8,'actual varied nonblack normal map')
 else:ck(lo[0]>100 and hi[0]-lo[0]>8,'actual varied albedo map')
ck(hashlib.sha256(b).hexdigest()==M['runtime_sha256']==P['packs'][0]['sha256'] and len(b)==P['packs'][0]['bytes']<8*1024**2,'exact bounded runtime bytes+SHA')
src=R/M['records'][0]['source_path'];ck(hashlib.sha256(src.read_bytes()).hexdigest()==M['source_sha256'],'source SHA')
nodes={v['name']:v for v in g['nodes']};ck(len(nodes)==75 and set(nodes)==set(P['packs'][0]['mesh_names']),'exact named meshes')
seen=set()
for row in M['records']:
 for role,data in row['runtime_mesh_roles'].items():
  node=nodes[data['node']]
  ck(node['extras']=={'building_id':row['id'],'role':role,'exterior_only':True},'asset metadata')
  ck('translation' not in node and 'rotation' not in node and 'scale' not in node,'independent local root at origin')
  primitive=g['meshes'][node['mesh']]['primitives'];ck(len(primitive)==1,'one draw surface')
  prim=primitive[0];a=prim['attributes'];ck(all(k in a for k in ['POSITION','NORMAL','TANGENT','TEXCOORD_0','COLOR_0']),'real PBR attributes')
  tri=g['accessors'][prim['indices']]['count']//3
  ck(tri==data['triangles']<=M['role_budgets'][role],'exact triangle budget')
  pos=arr(a['POSITION']);ck(all(math.isfinite(q) for v in pos for q in v),'finite geometry')
  w=row['site_width_m']/2;d=row['site_depth_m']/2;ck(all(-w-.002<=v[0]<=w+.002 and v[1]>=-.002 and -d-.002<=v[2]<=d+.002 for v in pos),'actual glTF site footprint and y-up ground')
  ck(len(set(arr(a['COLOR_0'])))>2,'actual nonuniform vertex palette')
  if role=='R0':
   digest=hashlib.sha256(str([(round(q[0],5),round(q[1],5),round(q[2],5)) for q in pos]).encode()).hexdigest()
   ck(digest not in seen,'distinct primary geometry (not duplicate mesh)');seen.add(digest)
ck(len(seen)==15,'15 distinct R0 mesh payloads')
# Icon atlas source proof after rendering.
i=json.loads((R/'docs/assets/dedicated_campus_exteriors_icon_manifest.json').read_text());ip=R/i['repository_path'];png=ip.read_bytes()
ck(hashlib.sha256(png).hexdigest()==i['atlas_sha256'],'icon atlas exact SHA');w,h,ch,_,_,pix=png_pixels(png);ck((w,h,ch)==(800,480,4),'icon atlas 5×3 RGBA tile bounds')
icons=set()
for row in i['records']:
 x,y,ww,hh=row['rect'];tile=bytearray()
 for yy in range(y,y+hh):
  tile.extend(pix[(yy*w+x)*4:(yy*w+x+ww)*4])
 for q in range(0,len(tile),4):
  if tile[q+3]<255:tile[q:q+3]=b'\0\0\0'
 digest=hashlib.sha256(tile).hexdigest();ck(digest==row['coverage_and_opaque_rgba_sha256'] and digest not in icons,'exact distinct icon payload');icons.add(digest)
ck(len(icons)==15,'15 unique exact icons')
print('CAMPUS_GLB_AND_ICON_QA_OK',n,'checks')
