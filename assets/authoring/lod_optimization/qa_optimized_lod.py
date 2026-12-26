"""Compare actual before/after projection masks and glTF data with Godot import.
Only candidate meshes meeting thresholds are eligible. No claim of measured Android performance.
"""
import pathlib,struct,json,hashlib,sys
from PIL import Image,ImageDraw
import numpy as np
p=pathlib.Path(sys.argv[1]);g=pathlib.Path(sys.argv[2]);log=pathlib.Path(sys.argv[3]);b=g.read_bytes()
assert b[:4]==b'glTF' and struct.unpack('<I',b[4:8])[0]==2 and struct.unpack('<I',b[8:12])[0]==len(b)
l,t=struct.unpack('<II',b[12:20]);j=json.loads(b[20:20+l]);q=20+l;blen,btype=struct.unpack('<II',b[q:q+8]);buf=b[q+8:q+8+blen]
def acc(i):
 a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];offset=v.get('byteOffset',0)+a.get('byteOffset',0)
 typ={5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']];n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
 return np.ndarray((a['count'],n),dtype=typ,buffer=buf,offset=offset,strides=(v.get('byteStride',n*np.dtype(typ).itemsize),np.dtype(typ).itemsize))
r=json.loads((p/'draft_manifest.json').read_text());godot=json.loads(log.read_text().split('GODOT IMPORT: ')[1].splitlines()[0])
assert len(j['nodes'])==len(j['meshes'])==len(r)==len(godot) and len(j['materials'])==1
nod={n['name']:j['meshes'][n['mesh']] for n in j['nodes']};seen=set()
sheet=Image.new('RGB',(4*240,len(r)*260),(39,44,45));draw=ImageDraw.Draw(sheet)
for i,x in enumerate(r):
 n=x['optimized'];m=nod[n];assert len(m['primitives'])==1;pr=m['primitives'][0];pos=acc(pr['attributes']['POSITION']);uv=acc(pr['attributes']['TEXCOORD_0']);idx=acc(pr['indices']).reshape(-1)
 assert np.isfinite(pos).all() and np.isfinite(uv).all() and idx.max()<len(pos) and len(idx)%3==0
 tri=pos[idx.reshape(-1,3)];areas=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1)
 actual=len(idx)//3;degenerate=int((areas<1e-9).sum());digest=hashlib.sha256(pos.tobytes()+idx.tobytes()).hexdigest()
 assert digest not in seen;seen.add(digest)
 x.update({'glb_triangles':actual,'godot_triangles':godot[n],'degenerate':degenerate,'mesh_sha256':digest,'material_count':1,'vertex_count':len(pos),'views':[]})
 for angle in range(2):
  a,b=[Image.open(p/f'{x["source"]}_{angle}_{s}.png').convert('RGBA') for s in ('before','exported')]
  aa,bb=np.array(a)/255,np.array(b)/255
  ma,mb=aa[:,:,3]>.5,bb[:,:,3]>.5;inter=ma&mb;union=ma|mb
  iou=float(inter.sum()/union.sum());color=float(np.abs(aa[:,:,:3]-bb[:,:,:3])[inter].mean()) if inter.any() else 1.0
  x['views'].append({'silhouette_iou':round(iou,5),'mean_rgb_error':round(color,5)})
  for col,img in [(angle*2,a),(angle*2+1,b)]:
   tile=Image.new('RGBA',img.size,(110,126,130,255));tile.alpha_composite(img);sheet.paste(tile.convert('RGB').resize((240,240)),(col*240,i*260))
   draw.text((col*240+5,i*260+242),f'{x["source"]} {"before" if col%2==0 else "GLB"} {angle+1}',fill='white')
 x['rendered_after']='Blender round-trip imported actual GLB';x['exporter_omitted_triangles']=x['triangles']-actual
 x['pass']=actual==godot[n] and actual<=x['triangles'] and actual<=x['target'] and actual<x['source_triangles'] and degenerate==0 and all(v['silhouette_iou']>=.90 and v['mean_rgb_error']<=.10 for v in x['views'])
 print(x['source'],x['source_triangles'],actual,x['views'],x['pass'])
sheet.save(p/'contact.jpg',quality=89)
(p/'validated_manifest.json').write_text(json.dumps(r,indent=2)+'\n')
assert all(x['pass'] for x in r),'Candidate requires visual/geometry revision; do not publish unaccepted variants.'
