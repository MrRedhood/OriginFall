"""Binary pack integrity, authentic vertex palettes, materials, smooth weights and actor locality."""
import json,hashlib,struct,pathlib,math,zlib
R=pathlib.Path(__file__).resolve().parents[1]
M=json.loads((R/'docs/assets/citizen_fictional_011_015_manifest.json').read_text())
n=0
def ck(c,msg):
 global n
 assert c,msg
 n+=1
def readglb(p):
 b=p.read_bytes();magic,ver,total,jlen,kind=struct.unpack_from('<4sIIII',b)
 ck((magic,ver,total,kind)==(b'glTF',2,len(b),0x4e4f534a),str(p))
 return json.loads(b[20:20+jlen]),b,20+jlen+8
def tris(g,node):
 mesh=g['meshes'][node['mesh']];return sum(g['accessors'][p['indices']]['count']//3 for p in mesh['primitives'])
def desc(g,i):
 a=[i]
 for j in g['nodes'][i].get('children',[]):a.extend(desc(g,j))
 return a
def arr(g,b,base,index):
 a=g['accessors'][index];v=g['bufferViews'][a['bufferView']];fmt={5126:'f',5123:'H',5121:'B',5125:'I'}[a['componentType']];size=struct.calcsize('<'+fmt);width=1 if a['type']=='SCALAR' else int(a['type'][-1]);stride=v.get('byteStride',size*width);offset=base+v.get('byteOffset',0)+a.get('byteOffset',0)
 vals=[struct.unpack_from('<'+fmt*width,b,offset+i*stride) for i in range(a['count'])]
 if a.get('normalized'):
  div=255 if fmt=='B' else 65535
  vals=[tuple(x/div for x in row) for row in vals]
 return vals
def embedded_png(g,b,base,index):
 v=g['bufferViews'][g['images'][index]['bufferView']];off=base+v.get('byteOffset',0)
 ck(b[off:off+8]==b'\x89PNG\r\n\x1a\n','embedded PNG')
 ck(struct.unpack_from('>II',b,off+16)==(256,256),'atlas dimensions')
 png=b[off:off+v['byteLength']];w,h,depth,ctype,_,_,interlace=struct.unpack_from('>IIBBBBB',png,16)
 ck(depth==8 and ctype in (2,6) and interlace==0,'bounded PNG format')
 channels=3 if ctype==2 else 4;stride=w*channels;chunks=[];pos=8
 while pos+12<=len(png):
  length,kind=struct.unpack_from('>I4s',png,pos)
  if kind==b'IDAT':chunks.append(png[pos+8:pos+8+length])
  pos+=12+length
 raw=zlib.decompress(b''.join(chunks));ck(len(raw)==h*(stride+1),'PNG decoded bounds')
 lo=[255]*3;hi=[0]*3;prev=bytearray(stride)
 for y in range(h):
  kind=raw[y*(stride+1)];line=bytearray(raw[y*(stride+1)+1:(y+1)*(stride+1)])
  for x in range(stride):
   a=line[x-channels] if x>=channels else 0;bb=prev[x];c=prev[x-channels] if x>=channels else 0
   if kind==1:f=a
   elif kind==2:f=bb
   elif kind==3:f=(a+bb)//2
   elif kind==4:
    p=a+bb-c;pa=abs(p-a);pb=abs(p-bb);pc=abs(p-c);f=a if pa<=pb and pa<=pc else bb if pb<=pc else c
   else:
    assert kind==0;f=0
   line[x]=(line[x]+f)&255
   q=x%channels
   if q<3:lo[q]=min(lo[q],line[x]);hi[q]=max(hi[q],line[x])
  prev=line
 ex=list(zip(lo,hi))
 if 'Normal' in g['images'][index]['name']:
  ck(ex[2][0]>200 and ex[0][1]-ex[0][0]>8,'actual nonblack micro-normal pixels')
 else:ck(ex[0][0]>100 and ex[0][1]-ex[0][0]>8,'actual nonuniform albedo pixels')
ck(len(M['models'])==40,'model count');ck(len({r['id'] for r in M['models']})==40,'IDs');ck(len({r['geometry_sha256'] for r in M['models']})==40,'geometry')
for sp in M['species_ids']:
 rows=[r for r in M['models'] if r['species_id']==sp];g,b,base=readglb(R/rows[0]['runtime_path']);nodes={x['name']:i for i,x in enumerate(g['nodes'])};roots=g['scenes'][0]['nodes'];ck(len(rows)==8,sp);ck(len(g['materials'])==1,'one material');ck(len(g['skins'])==8,'skins')
 mat=g['materials'][0];ck('baseColorTexture' in mat['pbrMetallicRoughness'],'PBR albedo texture');ck('normalTexture' in mat,'PBR normal texture');ck(len(g['images'])==2,'bounded texture count')
 for i in range(2):embedded_png(g,b,base,i)
 for r in rows:
  ck(hashlib.sha256((R/r['runtime_path']).read_bytes()).hexdigest()==r['runtime_sha256'],'runtime sha')
  ck(hashlib.sha256((R/r['source_path']).read_bytes()).hexdigest()==r['source_sha256'],'source sha')
  i=nodes[r['r0_node']];m=nodes[r['r0_mesh']];j=nodes[r['r1_node']]
  d=desc(g,i);ck(i in roots and j in roots and m in d,'self-contained scene')
  ck(4000<=tris(g,g['nodes'][m])==r['r0_triangles']<=10000,'r0 count');ck(tris(g,g['nodes'][j])==r['r1_triangles']<=1000,'r1 count')
  skin=g['skins'][g['nodes'][m]['skin']];ck(set(skin['joints'])<=set(d),'local skin');ck(len(skin['joints'])==r['bones']==18,'bone count')
  for idx in (m,j):
   p=g['meshes'][g['nodes'][idx]['mesh']]['primitives'][0];attrs=p['attributes']
   ck(all(q in attrs for q in ('COLOR_0','TEXCOORD_0','NORMAL','TANGENT')),'vertex palette, UV, tangents')
   colors=arr(g,b,base,attrs['COLOR_0']);ck(len(set(colors))>20,'actual nonwhite vertex colors')
   ck(all(math.isfinite(v) for a in arr(g,b,base,attrs['NORMAL']) for v in a),'finite normals')
   ck(all(math.isfinite(v) for a in arr(g,b,base,attrs['TANGENT']) for v in a),'finite tangents')
   if idx==m:
    weights=arr(g,b,base,attrs['WEIGHTS_0'])
    ck(sum(sum(w>.02 for w in x)>1 for x in weights)>70,'actual blended joints')
    ck(all(abs(sum(w)-1)<.007 for w in weights),'normalized weights')
  for a in g['animations']:
   if a['name'].startswith(r['id']):
    ck(all(c['target']['node'] in d for c in a['channels']),'animation local')
  anim=[a for a in g['animations'] if a['name'].startswith(r['id'])]
  ck(len(anim)==2,'two local animations');ck({a['name'].rsplit('__',1)[-1] for a in anim}=={'idle','walk'},'clip names')
  for a in anim:ck(len(a['channels'])>0,'channels')
print('CITIZEN_V2_GLB_QA_PASS',n,'checks')
