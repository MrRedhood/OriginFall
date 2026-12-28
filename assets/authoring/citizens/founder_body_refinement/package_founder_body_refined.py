#!/usr/bin/env python3
"""Graft new clothed R0 body to exact published face, R1 and native motion."""
from pathlib import Path
import sys,json,copy,hashlib,io
import numpy as np
from PIL import Image
ROOT=Path(__file__).resolve().parents[4]
FACE_COMMIT='a70648ce46f4542b5265233bc6bc8717f2f2d09a'
from body_spec import SPECS
def main():
 base=Path(sys.argv[1]).resolve();selected=set(sys.argv[2:])
 sys.path.insert(0,str(base/'assets/authoring/citizens/founder_refinement'));from package_founder_refined import read,array,img,write,sha
 fpath=base/'docs/assets/founder_refinement_manifest.json';faces=json.loads(fpath.read_text())['records'];updates=[]
 for row in faces:
  name,aid=row['founder'],row['id']
  if selected and name not in selected:continue
  repo=row['repository_path'];src=base/repo;assert sha(src)==row['sha256'];o,ob=read(src);c,cb=read(ROOT/'qa'/f'{name}_body_candidate.glb')
  assert len(o['meshes'])==2 and len(c['meshes'])==1
  assert [o['nodes'][j]['name'] for j in o['skins'][0]['joints']]==[c['nodes'][j]['name'] for j in c['skins'][0]['joints']]
  binderr=float(np.max(np.abs(array(o,ob,o['skins'][0]['inverseBindMatrices'])-array(c,cb,c['skins'][0]['inverseBindMatrices']))));assert binderr<.002
  d=copy.deepcopy(o);d['asset']['generator']='OriginFall exact founder clothing R0 graft';d['accessors']=[];d['bufferViews']=[];b=bytearray();views={};accs={}
  def rawview(raw,v=None):
   while len(b)%4:b.append(0)
   z=copy.deepcopy(v or {});z.update({'buffer':0,'byteOffset':len(b),'byteLength':len(raw)});b.extend(raw);j=len(d['bufferViews']);d['bufferViews'].append(z);return j
  def cv(tag,i):
   key=(tag,i)
   if key in views:return views[key]
   src,bin=(o,ob) if tag=='o' else (c,cb);v=src['bufferViews'][i];p=v.get('byteOffset',0);raw=bin[p:p+v['byteLength']];assert len(raw)==v['byteLength'];j=rawview(raw,v);views[key]=j;return j
  def ca(tag,i):
   key=(tag,i)
   if key in accs:return accs[key]
   src=o if tag=='o' else c;a=copy.deepcopy(src['accessors'][i]);assert not a.get('sparse');a['bufferView']=cv(tag,a['bufferView']);j=len(d['accessors']);d['accessors'].append(a);accs[key]=j;return j
  for im in d['images']:im['bufferView']=cv('o',im['bufferView'])
  for sk in d['skins']:sk['inverseBindMatrices']=ca('o',sk['inverseBindMatrices'])
  for anim in d['animations']:
   for s in anim['samplers']:
    for k in ('input','output'):s[k]=ca('o',s[k])
  # New neutral weave maps shared among close-only garment materials.
  sampler={'magFilter':9729,'minFilter':9987,'wrapS':10497,'wrapT':10497}
  if sampler not in d['samplers']:d['samplers'].append(sampler)
  si=d['samplers'].index(sampler);maps=[];tex={}
  for kind in ('albedo','normal'):
   p=ROOT/'qa/weave'/name/(kind+'.png');raw=p.read_bytes();w,h=Image.open(p).size;assert (w,h)==(256,256)
   nm=name+'_body_weave_'+kind;ii=len(d['images']);d['images'].append({'name':nm,'mimeType':'image/png','bufferView':rawview(raw)});tex[kind]=len(d['textures']);d['textures'].append({'name':nm,'source':ii,'sampler':si})
   maps.append({'name':nm,'resolution':[w,h],'bytes':len(raw),'sha256':sha(p),'kind':kind,'repeat':True,'mipmapped_sampler':True})
  matters={m['name']:i for i,m in enumerate(d['materials'])};newmaterials=[]
  for label,oldlabel,strength in [('woven','woven_overgarment',.52),('trouser','trouser',.42),('seam','cloth_seam',.39)]:
   oldmat=copy.deepcopy(d['materials'][matters[aid+'_'+oldlabel]]);nm=aid+'_body_'+label+'_close';oldmat['name']=nm
   oldmat['pbrMetallicRoughness']['baseColorTexture']={'index':tex['albedo']};oldmat['normalTexture']={'index':tex['normal'],'scale':strength}
   if label=='seam':
    color=oldmat['pbrMetallicRoughness']['baseColorFactor'];oldmat['pbrMetallicRoughness']['baseColorFactor']=[x*SPECS[name]['trim'] for x in color[:3]]+[color[3]]
   matters[nm]=len(d['materials']);d['materials'].append(oldmat);newmaterials.append(nm)
  oldhead=next(p for p in o['meshes'][0]['primitives'] if o['materials'][p['material']]['name']==aid+'_refined_face_hair_atlas')
  cand_head=next(p for p in c['meshes'][0]['primitives'] if c['materials'][p['material']]['name']==aid+'_refined_face_hair_atlas')
  def head_points(g,bin,p):
   at=p['attributes'];pos=array(g,bin,at['POSITION']);uv=array(g,bin,at['TEXCOORD_0']);j=array(g,bin,at['JOINTS_0']);w=array(g,bin,at['WEIGHTS_0'])
   return {(tuple(v.round(6)),tuple(u.round(6)),tuple(sorted((int(k),round(float(a),6)) for k,a in zip(js,ws) if a>1e-7))) for v,u,js,ws in zip(pos,uv,j,w)}
  assert head_points(o,ob,oldhead)==head_points(c,cb,cand_head),'candidate source preserved face/UV/skinning'
  # Graft exact original published face primitive, not a regenerated head.
  def prim(src,tag,newmat):
   p=copy.deepcopy(src)
   for k,i in p['attributes'].items():p['attributes'][k]=ca(tag,i)
   p['indices']=ca(tag,p['indices']);p['material']=newmat;return p
  ps=[]
  for q in c['meshes'][0]['primitives']:
   nm=c['materials'][q['material']]['name']
   if nm==aid+'_refined_face_hair_atlas':ps.append(prim(oldhead,'o',oldhead['material']))
   else:ps.append(prim(q,'c',matters[nm]))
  d['meshes']=[{'name':o['meshes'][0]['name'],'primitives':ps},{'name':o['meshes'][1]['name'],'primitives':[prim(q,'o',q['material']) for q in o['meshes'][1]['primitives']]}]
  dest=ROOT/repo;write(dest,d,b);f,fb=read(dest)
  checks=0
  def ck(ok):
   nonlocal checks
   assert ok;checks+=1
  ck(f['nodes']==o['nodes'] and f['scenes']==o['scenes']);ck(f['materials'][:len(o['materials'])]==o['materials'])
  for i in range(len(o['images'])):ck(img(o,ob,i)==img(f,fb,i))
  ck(array(o,ob,o['skins'][0]['inverseBindMatrices']).tobytes()==array(f,fb,f['skins'][0]['inverseBindMatrices']).tobytes())
  newhead=next(q for q in f['meshes'][0]['primitives'] if f['materials'][q['material']]['name']==aid+'_refined_face_hair_atlas')
  for a,q in [(oldhead,newhead)]+list(zip(o['meshes'][1]['primitives'],f['meshes'][1]['primitives'])):
   ck(a['material']==q['material']);ck(set(a['attributes'])==set(q['attributes']))
   for k in a['attributes']:ck(array(o,ob,a['attributes'][k]).tobytes()==array(f,fb,q['attributes'][k]).tobytes())
   ck(array(o,ob,a['indices']).tobytes()==array(f,fb,q['indices']).tobytes())
  for a,q in zip(o['animations'],f['animations']):
   ck(a['name']==q['name'] and a['channels']==q['channels'])
   for s,t in zip(a['samplers'],q['samplers']):
    ck(s.get('interpolation')==t.get('interpolation'))
    for k in ('input','output'):ck(array(o,ob,s[k]).tobytes()==array(f,fb,t[k]).tobytes())
  positions=hashlib.sha256();tri=[];verts=[]
  for i,mesh in enumerate(f['meshes']):
   tri.append(sum(f['accessors'][p['indices']]['count']//3 for p in mesh['primitives']));verts.append(sum(f['accessors'][p['attributes']['POSITION']]['count'] for p in mesh['primitives']))
   for p in mesh['primitives']:
    a=p['attributes'];pos=array(f,fb,a['POSITION']);j=array(f,fb,a['JOINTS_0']);w=array(f,fb,a['WEIGHTS_0'])
    ck(np.all(np.isfinite(pos)));ck(np.all(j<18));ck(np.max(np.abs(w.sum(1)-1))<.001)
    if i==0:positions.update(pos.tobytes())
  ck(tri[0]==row['triangles']['R0'] and tri[0]<=10000 and tri[1]==500)
  ck(positions.hexdigest()!=row['r0_position_sha256'])
  # Original close and low material factors retained exactly; the new
  # neutral cloth map supplies texture, not an arbitrary colour change.
  for label,oldlabel in [('woven','woven_overgarment'),('trouser','trouser'),('seam','cloth_seam')]:
   a=f['materials'][matters[aid+'_body_'+label+'_close']];q=o['materials'][matters[aid+'_'+oldlabel]]
   expected=q['pbrMetallicRoughness']['baseColorFactor']
   if label=='seam':expected=[x*SPECS[name]['trim'] for x in expected[:3]]+[expected[3]]
   ck(a['pbrMetallicRoughness']['baseColorFactor']==expected)
  source=ROOT/'assets/blender/citizens/overrides'/f'{aid}_BODY_REFINED.blend'
  u={'id':aid,'founder':name,'repository_path':repo,'baseline_face_sha256':sha(src),'baseline_face_source':row['source'],'baseline_face_source_sha256':row['source_sha256'],'sha256':sha(dest),'bytes':dest.stat().st_size,'old_bytes':src.stat().st_size,'triangles':{'R0':tri[0],'R1':tri[1]},'vertex_records_by_lod':{'R0':verts[0],'R1':verts[1]},'material_names':[m['name'] for m in f['materials']],'material_count':len(f['materials']),'r0_position_sha256':positions.hexdigest(),'body_cloth_maps':maps,'body_cloth_materials':newmaterials,'source':str(source.relative_to(ROOT)),'source_sha256':sha(source),'bind_max_error':binderr,'published_face_and_r1_native_arrays_exact':True,'binary_checks':checks}
  updates.append(u);print(name,tri,verts,'added bytes',u['bytes']-u['old_bytes'],'checks',checks,flush=True)
 p=ROOT/'docs/assets/founder_body_refinement_manifest.json';p.write_text(json.dumps({'schema':1,'baseline_face_commit':FACE_COMMIT,'baseline_face_manifest_sha256':sha(fpath),'records':updates},indent=2)+'\n')
if __name__=='__main__':main()
