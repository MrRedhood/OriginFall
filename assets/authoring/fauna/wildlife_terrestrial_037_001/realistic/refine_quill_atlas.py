"""Isolated texture-only dorsal quill density correction for two real species.
Preserves all non-image bufferViews byte-for-byte and original exact mesh/skin/
animation JSON. 16-species shared pack remains one mobile and one optional HQ.
"""
import hashlib,io,json,math,struct,sys
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw
D=Path(sys.argv[1]).resolve();before=Path(sys.argv[2]);before_hq=Path(sys.argv[3]);D.mkdir(parents=True,exist_ok=True)
sha=lambda b:hashlib.sha256(b).hexdigest()
def read(path):
 raw=path.read_bytes();magic,ver,total=struct.unpack_from('<4sII',raw)
 assert magic==b'glTF' and total==len(raw) and ver==2
 n,typ=struct.unpack_from('<II',raw,12);assert typ==0x4e4f534a
 g=json.loads(raw[20:20+n]);bn,bt=struct.unpack_from('<II',raw,20+n);assert bt==0x004e4942
 return g,raw[28+n:28+n+bn],sha(raw)
def png(raw):
 return Image.open(io.BytesIO(raw)).convert('RGBA')
def encode(im):
 stream=io.BytesIO();im.save(stream,format='PNG',compress_level=9);return stream.getvalue()
def smooth(a,b,x):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def draw_species(n,kind):
 # Source UV layout uses normalized U and body theta V; PNG rows flip V.
 # At first the smooth base guard-hair material remains underneath; directional
 # individual tapered, banded quill marks add optical density without geometry.
 rng=np.random.default_rng(72437 if kind=='hedgehog' else 56239)
 S=2;n2=n*S
 coat=Image.new('RGB',(n2,n2),(72,57,43) if kind=='hedgehog' else (50,46,44))
 height=Image.new('L',(n2,n2),65);cd=ImageDraw.Draw(coat);hd=ImageDraw.Draw(height)
 count=1800 if kind=='hedgehog' else 1700
 # A deterministic normalized jittered lattice keeps the exact same
 # material frequencies at 256 and 512 pixel tiles.
 ncols=53 if kind=='hedgehog' else 49;nrows=46 if kind=='hedgehog' else 40
 for row in range(nrows):
  for col in reversed(range(ncols)):
   x=(col+rng.uniform(.04,.96))/ncols
   v=(row+rng.uniform(.04,.96))/nrows
   # Draw toward the posterior (-U), more directional tilt on flanks.
   slope=.18*math.sin(v*math.tau)+rng.uniform(-.15,.15)
   length=rng.uniform(.019,.052) if kind=='hedgehog' else rng.uniform(.021,.055)
   width=rng.uniform(.003,.0067) if kind=='hedgehog' else rng.uniform(.003,.0068)
   root=np.array((x,v));tip=root+np.array((-length,slope*length))
   delta=tip-root;delta/=max(np.linalg.norm(delta),1e-8);perp=np.array((-delta[1],delta[0]))
   def poly(t0,t1,w,off=0):
    q0=root+(tip-root)*t0+perp*off;q1=root+(tip-root)*t1+perp*off
    w0=w*(1-.7*t0);w1=w*(1-.85*t1)
    return [tuple((q*float(n2)).tolist()) for q in (q0+perp*w0/2,q1+perp*w1/2,q1-perp*w1/2,q0-perp*w0/2)]
   shade=float(rng.uniform(.75,1.22))
   if kind=='hedgehog':
    rootcol=np.array((60,45,34));mid=np.array((114,94,65));band=np.array((72,55,42));end=np.array((163,137,100))
   else:
    rootcol=np.array((37,34,32));mid=np.array((96,88,78));band=np.array((48,45,42));end=np.array((128,117,101))
   def c(rgb):return tuple(int(i) for i in np.clip(rgb*shade,0,255))
   # The quill's root overlap casts a narrow dark strip, then its body and
   # alternating pigment bands read as a coherent tapered bristle.
   cd.polygon(poly(0,1,width*1.40,width*.10),fill=c(rootcol*.65));hd.polygon(poly(0,1,width*1.40,width*.10),fill=55)
   for a,b,color,hval in [(0,.31,rootcol,100),(.29,.60,mid,140),(.58,.79,band,153),(.77,1,end,165)]:
    cd.polygon(poly(a,b,width),fill=c(color));hd.polygon(poly(a,b,width),fill=hval)
   cd.polygon(poly(.22,.91,width*.21,width*.12),fill=c(mid*1.06));hd.polygon(poly(.2,.91,width*.24,width*.12),fill=205)
 coat=coat.resize((n,n),Image.Resampling.LANCZOS)
 height=height.resize((n,n),Image.Resampling.LANCZOS)
 return np.asarray(coat,dtype=np.float32),np.asarray(height,dtype=np.float32)/255
def variant(image,kind,normal):
 arr=np.asarray(image).copy();n=arr.shape[0]//4
 # Source SPECS j6/j7 correspond to PNG row2 col2/3 respectively.
 row,col=2,2 if kind=='hedgehog' else 3
 block=arr[row*n:(row+1)*n,col*n:(col+1)*n].copy();old=block.copy()
 y,x=np.mgrid[0:n,0:n].astype(np.float32)/(n-1)
 v=1-y;dorsal=np.sin(v*2*math.pi);u=x
 # Dense coat extends down flanks while face, ears, belly and separate
 # keratin accents remain exact original. Feathered margins preserve bilinear
 # sampling across adjacent materials and avoid painted rectangular seams.
 boundary=smooth(-.42,.25,dorsal)*smooth(.015,.085,u)*(1-smooth(.46,.59,u))
 boundary*=smooth(.004,.022,y)*(1-smooth(.978,.996,y))
 strength=boundary*(.89 if kind=='hedgehog' else .73)
 coat,height=draw_species(n,kind)
 if not normal:
  over=coat
 else:
  gy,gx=np.gradient(height);scale=1.22 if kind=='hedgehog' else 1.38
  nv=np.stack((-gx*scale,-gy*scale,np.ones_like(gx)),axis=-1);nv/=np.linalg.norm(nv,axis=-1,keepdims=True)
  over=(nv*.5+.5)*255
 block[:,:,:3]=np.rint(old[:,:,:3]*(1-strength[:,:,None])+over*strength[:,:,None]).clip(0,255).astype(np.uint8)
 arr[row*n:(row+1)*n,col*n:(col+1)*n]=block
 return Image.fromarray(arr,'RGBA')
report=[]
for tier,source in [('mobile',before),('HQ',before_hq)]:
 g,b,origin=read(source);base=json.loads(json.dumps(g));image_views={};stats=[]
 for image in g['images']:
  view=image['bufferView'];v=g['bufferViews'][view];raw=b[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']]
  im=png(raw);assert im.width==im.height and im.width in (1024,2048)
  normal='normal' in image.get('name','').lower()
  new=variant(variant(im,'hedgehog',normal),'porcupine',normal)
  a0=np.asarray(im);a1=np.asarray(new);changes=np.any(a0!=a1,axis=-1);n=im.width//4;allowed=np.zeros(changes.shape,bool);allowed[2*n:3*n,2*n:4*n]=True
  assert np.all(~changes|allowed) and changes.sum()>100
  newbytes=encode(new)
  stats.append({'name':image['name'],'size':[im.width,im.height],'changed_pixels':int(changes.sum()),'other_pixels_exact':True,'before_image_sha256':sha(raw),'after_image_sha256':sha(newbytes)})
  out=D/f'{tier}_{"normal" if normal else "albedo"}.png';out.write_bytes(newbytes);image_views[view]=newbytes
 # Repack all original views in original offset order. No geometry, skin,
 # animation or unrelated image view byte is changed. Explicit exact compare.
 ordered=sorted(enumerate(g['bufferViews']),key=lambda q:q[1].get('byteOffset',0))
 assert len(g['buffers'])==1 and all(v.get('buffer',0)==0 for _,v in ordered)
 buf=bytearray();last_end=0;original_payloads={}
 for j,v in ordered:
  start=v.get('byteOffset',0);end=start+v['byteLength'];assert start>=last_end;last_end=end
  payload=b[start:end];original_payloads[j]=payload
  while len(buf)%4:buf.append(0)
  v['byteOffset']=len(buf)
  if j in image_views:payload=image_views[j];v['byteLength']=len(payload)
  buf.extend(payload)
 while len(buf)%4:buf.append(0)
 g['buffers'][0]['byteLength']=len(buf)
 js=json.dumps(g,separators=(',',':'),ensure_ascii=False).encode()
 js+=b' '*((-len(js))%4)
 out=struct.pack('<4sII',b'glTF',2,28+len(js)+len(buf))+struct.pack('<II',len(js),0x4e4f534a)+js+struct.pack('<II',len(buf),0x004e4942)+buf
 target=D/source.name;target.write_bytes(out)
 rg,rb,rev=read(target);verified=0
 for j,v in enumerate(rg['bufferViews']):
  start=v.get('byteOffset',0);newpayload=rb[start:start+v['byteLength']]
  assert newpayload==(image_views[j] if j in image_views else original_payloads[j])
  if j not in image_views:verified+=1
 for j,v in enumerate(rg['bufferViews']):
  v['byteOffset']=base['bufferViews'][j].get('byteOffset',0)
  if 'byteOffset' not in base['bufferViews'][j]:v.pop('byteOffset',None)
  v['byteLength']=base['bufferViews'][j]['byteLength']
 rg['buffers'][0]['byteLength']=base['buffers'][0]['byteLength']
 assert rg==base,'non-texture GLB structural metadata changed'
 report.append({'tier':tier,'before_sha256':origin,'after_sha256':rev,'before_bytes':source.stat().st_size,'after_bytes':target.stat().st_size,'exact_non_image_buffer_views':verified,'non_texture_metadata_exact':True,'images':stats})
(D/'texture_exactness.json').write_text(json.dumps(report,indent=2))
print(json.dumps(report))
