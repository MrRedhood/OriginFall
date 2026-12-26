"""Change only a single embedded GLB texture; all non-texture view payloads stay exact."""
import argparse,struct,json,hashlib
from pathlib import Path
from PIL import Image
from io import BytesIO
import numpy as np
args=argparse.ArgumentParser(description='Preserve source geometry and all other GLB views; downsample only flora_sprays atlas.')
args.add_argument('--source',type=Path,required=True)
args.add_argument('--out',type=Path,required=True)
cfg=args.parse_args();orig=cfg.source;dst=cfg.out
assert orig.resolve()!=dst.resolve(), 'never overwrite original GLB'
out=dst.parent;out.mkdir(parents=True,exist_ok=True)
b=orig.read_bytes();l=struct.unpack('<I',b[12:16])[0];d=json.loads(b[20:20+l]);q=20+l;bl,bt=struct.unpack('<II',b[q:q+8]);buf=b[q+8:q+8+bl]
image=next(i for i in d['images'] if i['name']=='flora_sprays');target=image['bufferView'];views=d['bufferViews']
data=[buf[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']] for v in views]
old=data[target];im=Image.open(BytesIO(old)).convert('RGBA');assert im.size==(2048,1024)
new=Image.new('RGBA',(1024,512));coverage=[]
for y in range(4):
 for x in range(8):
  tile=im.crop((256*x,256*y,256*(x+1),256*(y+1)))
  tile2=tile.resize((128,128),Image.Resampling.LANCZOS)
  new.paste(tile2,(128*x,128*y));coverage.append([x,y,float((np.asarray(tile)[:,:,3]>=108).mean()),float((np.asarray(tile2)[:,:,3]>=108).mean())])
stream=BytesIO();new.save(stream,format='PNG',optimize=True);data[target]=stream.getvalue()
binary=bytearray()
for v,raw in zip(views,data):
 binary.extend(b'\0'*(-len(binary)%4));v['byteOffset']=len(binary);v['byteLength']=len(raw);binary.extend(raw)
binary.extend(b'\0'*(-len(binary)%4));d['buffers'][0]['byteLength']=len(binary)
j=json.dumps(d,separators=(',',':'),ensure_ascii=False).encode();j+=b' '*(-len(j)%4)
dst.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(binary))+struct.pack('<II',len(j),0x4e4f534a)+j+struct.pack('<II',len(binary),0x004e4942)+binary)
# Reparse and verify all non-target bytes, geometry, UVs, nodes, materials and accessors.
b2=dst.read_bytes();l2=struct.unpack('<I',b2[12:16])[0];d2=json.loads(b2[20:20+l2]);q2=20+l2;buf2=b2[q2+8:];d0=json.loads(b[20:20+l]);assert all(d0[k]==d2[k] for k in ('nodes','meshes','materials','textures','images','accessors'))
for i,(v,v2) in enumerate(zip(d0['bufferViews'],d2['bufferViews'])):
 if i==target:continue
 assert buf[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']]==buf2[v2.get('byteOffset',0):v2.get('byteOffset',0)+v2['byteLength']],i
r={'changed_only':'flora_sprays PNG; no geometry, material, emissive or opaque image changes','unchanged_buffer_views':len(views)-1,'original_png_bytes':len(old),'pilot_png_bytes':len(data[target]),'original_glb_bytes':len(b),'pilot_glb_bytes':len(b2),'original_decoded_rgba_bytes':2048*1024*4,'pilot_decoded_rgba_bytes':1024*512*4,'reduction_rgba_bytes':(2048*1024-1024*512)*4,'tile_coverage_at_alpha_cutoff_0_42':coverage,'original_sha256':hashlib.sha256(b).hexdigest(),'pilot_sha256':hashlib.sha256(b2).hexdigest()}
(out/'pilot_stats.json').write_text(json.dumps(r,indent=2)+'\n');print(json.dumps({k:v for k,v in r.items() if not k.startswith('tile_')},indent=2))
