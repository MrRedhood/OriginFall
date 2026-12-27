"""Produce field-only patches for the existing game model and growth registries."""
import pathlib,struct,json,hashlib,sys,numpy as np
P=pathlib.Path(__file__).resolve().parent
B=P.parent/'planet_work/world_generation/game/data'
bindings=json.loads((B/'juvenile_model_bindings.json').read_text())['variants'];growth=json.loads((B/'juvenile_growth_scales.json').read_text())['models']
def read(p):
 b=p.read_bytes();n=struct.unpack_from('<I',b,12)[0];j=json.loads(b[20:20+n]);buf=b[28+n:];return b,j,buf
def accessor(j,buf,i):
 a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];off=v.get('byteOffset',0)+a.get('byteOffset',0);n={'MAT4':16,'VEC3':3}[a['type']]
 return np.ndarray((a['count'],n),dtype='<f4',buffer=buf,offset=off,strides=(v.get('byteStride',n*4),4))
def rig(p):
 b,j,buf=read(p);skin=j['skins'][0];parents={c:i for i,n in enumerate(j['nodes']) for c in n.get('children',[])}
 mats=accessor(j,buf,skin['inverseBindMatrices']);r={}
 for i,k in enumerate(skin['joints']):
  n=j['nodes'][k];r[n['name']]={'parent':j['nodes'][parents[k]]['name'] if k in parents else None,'translation':n.get('translation',[0,0,0]),'rotation':n.get('rotation',[0,0,0,1]),'scale':n.get('scale',[1,1,1]),'matrix':n.get('matrix',[]),'inv':mats[i]}
 return b,j,r
for bn in sys.argv[1:]:
 payload=P/f'batch{bn}_payload.json';d=json.loads(payload.read_text());patches={};growth_patch={};proof={}
 for row in d['rows']:
  id=row['id'];old=bindings[id];gs=growth[id];p=P/d['files'][row['repository_path']];op=P.parent/'life_wild_juveniles'/id/p.name if id.startswith('JUV-FAU') else P.parent/'life_juveniles/delivery'/row['repository_path']
  ob,oj,oldrig=rig(op);nb,nj,newrig=rig(p)
  assert hashlib.sha256(ob).hexdigest()==old['sha256'];assert hashlib.sha256(nb).hexdigest()==row['sha256']
  assert set(oldrig)==set(newrig)==set(old['bones']);assert set(row['native_clips'])==set(old['native_clips']);assert row['mesh']==old['mesh'];assert set(row['lods'])==set(old['lods']);assert row['repository_path']==old['repository_path'];assert row['adult_id']==old['adult_species_id']==gs['adult_id']
  maxima={};parent_mismatches=[]
  for name,o in oldrig.items():
   r=newrig[name]
   if o['parent']!=r['parent']:parent_mismatches.append([name,o['parent'],r['parent']])
   for k in ['translation','rotation','scale','matrix','inv']:
    a=np.array(o[k]);b=np.array(r[k]);assert a.shape==b.shape,(id,name,k,a.shape,b.shape)
    err=float(np.max(np.abs(a-b))) if len(a) else 0
    if k=='rotation':err=min(err,float(np.max(np.abs(a+b))))
    maxima[k]=max(maxima.get(k,0),err)
  assert not parent_mismatches,(id,parent_mismatches)
  assert max(maxima.values())<1.e-5,(id,maxima)
  # Existing runtime res://animal_assets staging path, action mapping and overlay names stay unchanged.
  patches[id]={'sha256':row['sha256']}
  geo=json.loads(p.with_name('geometry_mobile.json').read_text());r0=next(x for x in geo['meshes'] if x['name']==old['mesh']);height=r0['bounds'][1][1]-r0['bounds'][1][0];adultheight=gs['adult_height_m']
  growth_patch[id]={'adult_id':gs['adult_id'],'adult_height_m':adultheight,'juvenile_height_m':height,'scale_to_adult_height':adultheight/height}
  proof[id]={'old_sha256':old['sha256'],'new_sha256':row['sha256'],'repository_path':old['repository_path'],'path_unchanged':old['path'],'mesh_unchanged':old['mesh'],'lods_unchanged':old['lods'],'bones_unchanged':old['bones'],'native_clips_unchanged':old['native_clips'],'clip_mapping_unchanged':old['clip_mapping'],'actions_unchanged':old['actions'],'rest_pose_max_abs_diff':maxima,'old_juvenile_height_m':gs['juvenile_height_m'],'new_juvenile_height_m':height,'previous_verified_adult_height_m':adultheight,'adult_height_note':'If adult visuals independently change R0 height, replace this adult_height_m with actual updated adult R0 Y extent and recompute ratio.'}
  print('BINDING_PATCH',id,maxima,'growth',gs['juvenile_height_m'],height)
 out={'schema':1,'variants':patches,'models':growth_patch,'proof':proof}
 f=P/f'batch{bn}_binding_patch.json';f.write_text(json.dumps(out,indent=2));print('BINDINGS_WRITTEN',f,len(patches))
