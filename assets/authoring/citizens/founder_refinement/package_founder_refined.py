#!/usr/bin/env python3
"""Replace only founder R0 meshes; copy original R1, rig and clip arrays verbatim."""
from pathlib import Path
import sys,copy,json,struct,hashlib
import numpy as np
from PIL import Image
ROOT=Path(__file__).resolve().parents[4]
def read(p):
 b=p.read_bytes();n,t=struct.unpack_from('<II',b,12);assert t==0x4e4f534a
 return json.loads(b[20:20+n]),b[28+n:]
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def array(d,b,i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];o=v.get('byteOffset',0)+a.get('byteOffset',0);w={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];dt=np.dtype({5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']])
 return np.ndarray((a['count'],w),dtype=dt,buffer=b,offset=o,strides=(v.get('byteStride',w*dt.itemsize),dt.itemsize)).copy()
def img(d,b,i):
 v=d['bufferViews'][d['images'][i]['bufferView']];o=v.get('byteOffset',0);return b[o:o+v['byteLength']]
def write(p,d,b):
 while len(b)%4:b.append(0)
 d['buffers']=[{'byteLength':len(b)}]
 a=json.dumps(d,separators=(',',':')).encode();a+=b' '*((-len(a))%4)
 p.parent.mkdir(parents=True,exist_ok=True)
 p.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(a)+len(b))+struct.pack('<II',len(a),0x4e4f534a)+a+struct.pack('<II',len(b),0x004e4942)+b)
def main():
 base=Path(sys.argv[1]);reg=json.loads((base/'world_generation/game/data/citizen_visual_registry.json').read_text());rows={r['id']:r for r in reg['archetypes']};records=[]
 for name,aid in reg['founder_bindings'].items():
  if len(sys.argv)>2 and name not in sys.argv[2:]:continue
  r=rows[aid];repo=r['lods']['R0']['repo_path'];old=base/repo;assert sha(old)==r['lods']['R0']['sha256'];o,ob=read(old);c,cb=read(ROOT/'qa'/f'{name}_candidate.glb')
  assert len(o['meshes'])==2 and len(c['meshes'])==1 and o['meshes'][0]['name']==c['meshes'][0]['name']
  assert [o['nodes'][j]['name'] for j in o['skins'][0]['joints']]==[c['nodes'][j]['name'] for j in c['skins'][0]['joints']]
  err=float(np.max(np.abs(array(o,ob,o['skins'][0]['inverseBindMatrices'])-array(c,cb,c['skins'][0]['inverseBindMatrices']))));assert err<.002
  d=copy.deepcopy(o);d['accessors']=[];d['bufferViews']=[];d['asset']['generator']='OriginFall exact founder high visual graft';b=bytearray();views={};accs={}
  def cv(tag,i):
   k=(tag,i)
   if k in views:return views[k]
   src,bin=(o,ob) if tag=='o' else (c,cb);v=copy.deepcopy(src['bufferViews'][i]);off=v.get('byteOffset',0);raw=bin[off:off+v['byteLength']];assert len(raw)==v['byteLength']
   while len(b)%4:b.append(0)
   v['byteOffset']=len(b);v['buffer']=0;b.extend(raw);j=len(d['bufferViews']);d['bufferViews'].append(v);views[k]=j;return j
  def ca(tag,i):
   k=(tag,i)
   if k in accs:return accs[k]
   src=o if tag=='o' else c;a=copy.deepcopy(src['accessors'][i]);assert not a.get('sparse')
   a['bufferView']=cv(tag,a['bufferView']);j=len(d['accessors']);d['accessors'].append(a);accs[k]=j;return j
  for im in d['images']:im['bufferView']=cv('o',im['bufferView'])
  for sk in d['skins']:sk['inverseBindMatrices']=ca('o',sk['inverseBindMatrices'])
  for anim in d['animations']:
   for s in anim['samplers']:
    for k in ('input','output'):s[k]=ca('o',s[k])
  mindices={m['name']:i for i,m in enumerate(d['materials'])}
  def ctex(i):
   tex=copy.deepcopy(c['textures'][i]);im=copy.deepcopy(c['images'][tex['source']]);im['bufferView']=cv('c',im['bufferView']);tex['source']=len(d['images']);d['images'].append(im)
   if 'sampler' in tex:
    ss=c['samplers'][tex['sampler']]
    if ss not in d['samplers']:d['samplers'].append(copy.deepcopy(ss))
    tex['sampler']=d['samplers'].index(ss)
   it=len(d['textures']);d['textures'].append(tex);return it
  def cm(i):
   mat=copy.deepcopy(c['materials'][i]);nm=mat['name']
   if nm in mindices:return mindices[nm]
   assert nm.endswith('_refined_face_hair_atlas')
   for rec,key in [(mat,'normalTexture'),(mat['pbrMetallicRoughness'],'baseColorTexture'),(mat['pbrMetallicRoughness'],'metallicRoughnessTexture')]:
    rec[key]['index']=ctex(rec[key]['index'])
   j=len(d['materials']);d['materials'].append(mat);mindices[nm]=j;return j
  def mesh(src,tag):
   m=copy.deepcopy(src)
   for p in m['primitives']:
    for k,v in p['attributes'].items():p['attributes'][k]=ca(tag,v)
    p['indices']=ca(tag,p['indices'])
    if tag=='c':p['material']=cm(p['material'])
   return m
  d['meshes']=[mesh(c['meshes'][0],'c'),mesh(o['meshes'][1],'o')]
  dest=ROOT/repo;write(dest,d,b);f,fb=read(dest)
  assert f['nodes']==o['nodes'] and f['scenes']==o['scenes'] and f['materials'][:len(o['materials'])]==o['materials']
  checks=0
  def check(cond): 
   nonlocal checks
   assert cond;checks+=1
  for i in range(len(o['images'])):check(img(o,ob,i)==img(f,fb,i))
  check(array(o,ob,o['skins'][0]['inverseBindMatrices']).tobytes()==array(f,fb,f['skins'][0]['inverseBindMatrices']).tobytes())
  for pp,qq in zip(o['meshes'][1]['primitives'],f['meshes'][1]['primitives']):
   check(pp['material']==qq['material']);check(set(pp['attributes'])==set(qq['attributes']))
   for k in pp['attributes']:check(array(o,ob,pp['attributes'][k]).tobytes()==array(f,fb,qq['attributes'][k]).tobytes())
   check(array(o,ob,pp['indices']).tobytes()==array(f,fb,qq['indices']).tobytes())
  for an,fn in zip(o['animations'],f['animations']):
   check(an['name']==fn['name']);check(an['channels']==fn['channels'])
   for s,t in zip(an['samplers'],fn['samplers']):
    check(s.get('interpolation')==t.get('interpolation'))
    for k in ('input','output'):check(array(o,ob,s[k]).tobytes()==array(f,fb,t[k]).tobytes())
  # Body material position and skinning sets remain exact independent of
  # exporter seam/vertex ordering; original skin includes superseded head.
  oldpr={o['materials'][p['material']]['name']:p for p in o['meshes'][0]['primitives']}
  for p in f['meshes'][0]['primitives']:
   mat=f['materials'][p['material']]['name']
   if mat not in oldpr:continue
   prior=oldpr[mat]
   def sw(d,bin,q):
    a=q['attributes'];pos=array(d,bin,a['POSITION']);js=array(d,bin,a['JOINTS_0']);ws=array(d,bin,a['WEIGHTS_0'])
    return {(tuple(v.round(6)),tuple(sorted((int(j),round(float(w),6)) for j,w in zip(jr,wr) if w>1e-7))) for v,jr,wr in zip(pos,js,ws)}
   pre=sw(o,ob,prior);post=sw(f,fb,p)
   check(post<=pre if mat.endswith('_skin') else post==pre)
   def mesh_triangles(d,bin,q):
    at=q['attributes'];pos=array(d,bin,at['POSITION']);uv=array(d,bin,at['TEXCOORD_0']);norm=array(d,bin,at['NORMAL'])
    ix=array(d,bin,q['indices']).ravel().reshape(-1,3)
    rows=[tuple(v.round(5)) for v in np.concatenate((pos,uv,norm),axis=1)]
    return {tuple(sorted(rows[j] for j in t)) for t in ix}
   pretri=mesh_triangles(o,ob,prior);posttri=mesh_triangles(f,fb,p)
   check(posttri<=pretri if mat.endswith('_skin') else posttri==pretri)

  triangles=[];verts=[];poshash=hashlib.sha256()
  for i,m in enumerate(f['meshes']):
   triangles.append(sum(f['accessors'][p['indices']]['count']//3 for p in m['primitives']))
   verts.append(sum(f['accessors'][p['attributes']['POSITION']]['count'] for p in m['primitives']))
   for p in m['primitives']:
    at=p['attributes'];pos=array(f,fb,at['POSITION']);j=array(f,fb,at['JOINTS_0']);w=array(f,fb,at['WEIGHTS_0']);check(np.isfinite(pos).all());check(np.all(j<18));check(np.max(np.abs(w.sum(1)-1))<.001)
    if i==0:poshash.update(pos.tobytes())
  check(triangles[0]<=10000 and triangles[1]==500)
  newmaps=[]
  for i in range(len(o['images']),len(f['images'])):
   import io
   raw=img(f,fb,i);im=Image.open(io.BytesIO(raw));check(im.size==(512,512));newmaps.append({'name':f['images'][i]['name'],'bytes':len(raw),'sha256':hashlib.sha256(raw).hexdigest(),'resolution':list(im.size)})
  check(len(newmaps)==3)
  source=ROOT/'assets/blender/citizens/overrides'/f'{aid}_REFINED.blend'
  records.append(dict(id=aid,founder=name,repository_path=repo,original_sha256=sha(old),sha256=sha(dest),bytes=dest.stat().st_size,old_bytes=old.stat().st_size,triangles={'R0':triangles[0],'R1':triangles[1]},vertex_records_by_lod={'R0':verts[0],'R1':verts[1]},material_names=[m['name'] for m in f['materials']],material_count=len(f['materials']),r0_position_sha256=poshash.hexdigest(),normal_maps_embedded_bytes=sum(len(img(f,fb,i)) for i in range(len(f['images']))),refined_head_atlas=newmaps,source=str(source.relative_to(ROOT)),source_sha256=sha(source),bind_max_error=err,original_r1_and_animation_exact=True,binary_checks=checks))
  print(name,triangles,verts,dest.stat().st_size-old.stat().st_size,checks,flush=True)
 out=ROOT/'docs/assets/founder_refinement_manifest.json';out.parent.mkdir(parents=True,exist_ok=True);out.write_text(json.dumps({'schema':1,'records':records},indent=2)+'\n')
if __name__=='__main__':main()
