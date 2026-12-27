"""Taper only measured high-strain native clip excursions toward their original
canonical joint rest transforms. Preserves clip duration, keyframe times,
hierarchy, names, actual relative gait phases, and all geometry/texture data."""
import sys,json,struct,hashlib,math
from pathlib import Path
import numpy as np
src,dst=map(Path,sys.argv[1:3]);rules=json.loads(sys.argv[3]);raw=src.read_bytes()
n=struct.unpack_from('<I',raw,12)[0];g=json.loads(raw[20:20+n]);bl=struct.unpack_from('<I',raw,20+n)[0];b=bytearray(raw[28+n:28+n+bl]);orig=bytes(b)
def arr(i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];assert a['componentType']==5126;num={'SCALAR':1,'VEC3':3,'VEC4':4}[a['type']];stride=v.get('byteStride',4*num);off=v.get('byteOffset',0)+a.get('byteOffset',0);return np.ndarray((a['count'],num),np.dtype('<f4'),buffer=b,offset=off,strides=(stride,4))
def slerp(q,r,t):
 q=q/np.linalg.norm(q);r=r/np.linalg.norm(r);dot=float(np.dot(q,r))
 if dot<0:r=-r;dot=-dot
 if dot>.9995:o=(1-t)*q+t*r;return o/np.linalg.norm(o)
 angle=math.acos(min(1,max(-1,dot)));return (math.sin((1-t)*angle)*q+math.sin(t*angle)*r)/math.sin(angle)
changed={}
for anim in g.get('animations',[]):
 name=anim['name']
 if name not in rules:continue
 factor=float(rules[name]);assert .10<=factor<=1
 for ch in anim['channels']:
  t=ch['target'];path=t['path']
  if path not in ('rotation','translation'):continue
  node=g['nodes'][t['node']];sam=anim['samplers'][ch['sampler']];i=sam['output'];assert sam.get('interpolation','LINEAR') in ('LINEAR','STEP'),sam
  if i in changed:
   assert changed[i]==(factor,t['node'],path);continue
  v=arr(i)
  if path=='rotation':
   rest=np.array(node.get('rotation',[0,0,0,1]),dtype=float)
   for k in range(len(v)):v[k]=slerp(rest,v[k].astype(np.float64),factor)
  else:
   rest=np.array(node.get('translation',[0,0,0]),dtype=float)
   v[:]=rest+(v-rest)*factor
  changed[i]=(factor,t['node'],path)
assert changed or not rules
# Prove unaffected byte ranges exact. Input times, geometry, skins, inverse
# binds, textures and unrelated animation outputs never modified.
diff=np.frombuffer(orig,np.uint8)!=np.frombuffer(b,np.uint8);allowed=np.zeros(len(b),dtype=bool)
for i in changed:
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];dim={'VEC3':3,'VEC4':4}[a['type']];sz=dim*4;stride=v.get('byteStride',sz);o=v.get('byteOffset',0)+a.get('byteOffset',0)
 for j in range(a['count']):allowed[o+j*stride:o+j*stride+sz]=True
assert np.all(~diff|allowed)
dst.write_bytes(raw[:28+n]+bytes(b)+raw[28+n+bl:]);assert dst.stat().st_size==src.stat().st_size
print(json.dumps({'old_sha256':hashlib.sha256(raw).hexdigest(),'new_sha256':hashlib.sha256(dst.read_bytes()).hexdigest(),'rules':rules,'only_selected_animation_outputs_modified':True,'changed_bytes':int(diff.sum())}))
