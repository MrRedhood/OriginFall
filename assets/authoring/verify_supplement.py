import json,struct,sys,pathlib,hashlib
import numpy as np
from PIL import Image,ImageDraw
folder=pathlib.Path(sys.argv[1]);pack=sys.argv[2];log=pathlib.Path(sys.argv[3])
b=(folder/(pack+'.glb')).read_bytes();assert b[:4]==b'glTF' and struct.unpack('<I',b[8:12])[0]==len(b)
l,t=struct.unpack('<II',b[12:20]);j=json.loads(b[20:20+l]);q=20+l;blen,_=struct.unpack('<II',b[q:q+8]);buf=b[q+8:q+8+blen]
def acc(i):
 a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];offset=v.get('byteOffset',0)+a.get('byteOffset',0);typ={5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']];n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
 return np.ndarray((a['count'],n),dtype=typ,buffer=buf,offset=offset,strides=(v.get('byteStride',n*np.dtype(typ).itemsize),np.dtype(typ).itemsize))
d=json.loads((folder/'manifest.json').read_text());results=json.loads(log.read_text().split('GODOT IMPORT: ')[1].splitlines()[0]);assert len(j['nodes'])==len(j['meshes'])==len(d['records'])==10 and len(j['materials'])==1 and len(j['images'])==2
hashes=set();atlas=Image.new('RGBA',(640,256),(0,0,0,0));contact=Image.new('RGB',(5*320,2*344),(36,43,44));draw=ImageDraw.Draw(contact)
for i,r in enumerate(d['records']):
 n=int(r['id'].split('-')[1]);name=r['object'];node=next(a for a in j['nodes'] if a['name']==name);pr=j['meshes'][node['mesh']]['primitives'][0]
 pos=acc(pr['attributes']['POSITION']);uv=acc(pr['attributes']['TEXCOORD_0']);idx=acc(pr['indices']).reshape(-1);assert np.isfinite(pos).all() and np.isfinite(uv).all() and idx.max()<len(pos) and len(idx)%3==0
 tri=pos[idx.reshape(-1,3)];areas=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1);assert not (areas<1e-9).any()
 h=hashlib.sha256(pos.tobytes()+idx.tobytes()).hexdigest();assert h not in hashes;hashes.add(h);assert len(idx)//3==results[name]==r['triangles'];r['mesh_sha256']=h;r['vertices']=len(pos);r['min_meters']=pos.min(axis=0).tolist();r['max_meters']=pos.max(axis=0).tolist()
 map=Image.open(folder/f'map_{n:02}.png');assert map.mode=='RGBA' and map.getchannel('A').getextrema()[0]==0 and map.getchannel('A').getextrema()[1]>0
 x=(i%5)*128;y=(i//5)*128;atlas.paste(map,(x,y));r['map_rect_pixels']=[x,y,128,128]
 im=Image.open(folder/f'ruin_{n:02}.png').convert('RGB');x=(i%5)*320;y=(i//5)*344;contact.paste(im,(x,y));draw.text((x+9,y+321),r['id']+' ruined',fill='white')
d['asset_validation']={'unique_meshes':len(hashes),'degenerate_triangles':0,'godot_import':'All 10 named meshes verified with one shared material and exact triangle counts','visual_review':'Pending inspection of actual ruin render contact sheet; R3 alpha checked','performance':'No physical Android frame rate measured.'}
atlas.save(folder/(pack+'_map.png'),optimize=True);contact.save(folder/'ruins_contact.jpg',quality=88);(folder/'manifest_validated.json').write_text(json.dumps(d,indent=2))
print('PASS',pack,min(r['triangles'] for r in d['records']),max(r['triangles'] for r in d['records']))
