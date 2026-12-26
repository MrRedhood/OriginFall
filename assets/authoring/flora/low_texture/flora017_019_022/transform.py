import glob, pathlib,struct,json,io,hashlib
from PIL import Image
def blob(b):return hashlib.sha1(b'blob '+str(len(b)).encode()+b'\0'+b).hexdigest()
def read(b):
 n=struct.unpack_from('<I',b,12)[0]; j=json.loads(b[20:20+n]);binary=b[28+n:]; views=[binary[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']] for v in j['bufferViews']];return j,views
def transform(b,size=128):
 j,views=read(b);target=next(im['bufferView'] for im in j['images'] if im['name']=='flora_sprays');im=Image.open(io.BytesIO(views[target])).convert('RGBA');assert im.size==(2048,1024);out=Image.new('RGBA',(8*size,4*size))
 for y in range(4):
  for x in range(8):out.paste(im.crop((256*x,256*y,256*(x+1),256*(y+1))).resize((size,size),Image.Resampling.LANCZOS),(size*x,size*y))
 s=io.BytesIO();out.save(s,format='PNG',optimize=True);views[target]=s.getvalue();binary=bytearray()
 for v,raw in zip(j['bufferViews'],views):
  binary.extend(b'\0'*(-len(binary)%4));v['byteOffset']=len(binary);v['byteLength']=len(raw);binary.extend(raw)
 binary.extend(b'\0'*(-len(binary)%4));j['buffers'][0]['byteLength']=len(binary);enc=json.dumps(j,separators=(',',':'),ensure_ascii=False).encode();enc+=b' '*(-len(enc)%4)
 b2=struct.pack('<4sII',b'glTF',2,28+len(enc)+len(binary))+struct.pack('<II',len(enc),0x4e4f534a)+enc+struct.pack('<II',len(binary),0x004e4942)+binary
 j0,v0=read(b);j1,v1=read(b2);assert all(j0[k]==j1[k] for k in ('nodes','meshes','materials','textures','images','accessors'));assert len(v0)==len(v1)
 changed=[i for i,(a,z) in enumerate(zip(v0,v1)) if a!=z];assert changed==[target]
 return b2,{'changed_view':target,'unchanged_views':len(v0)-1,'original_texture_bytes':len(v0[target]),'low_texture_bytes':len(v1[target]),'original_glb_bytes':len(b),'low_glb_bytes':len(b2),'glb_byte_savings':len(b)-len(b2),'source_git_blob':blob(b),'new_glb_sha256':hashlib.sha256(b2).hexdigest(),'new_spray_sha256':hashlib.sha256(v1[target]).hexdigest(),'original_spray_sha256':hashlib.sha256(v0[target]).hexdigest()}

if __name__ == "__main__":
 import argparse
 p=argparse.ArgumentParser()
 p.add_argument("--source",required=True,type=pathlib.Path)
 p.add_argument("--out",required=True,type=pathlib.Path)
 a=p.parse_args();assert a.source.resolve()!=a.out.resolve()
 data,report=transform(a.source.read_bytes());a.out.parent.mkdir(parents=True,exist_ok=True);a.out.write_bytes(data);print(json.dumps(report,indent=2))
