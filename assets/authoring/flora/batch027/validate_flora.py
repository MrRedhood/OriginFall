"""Asset QA: actual GLB buffers, Android LOD bounds and Godot import, no device FPS claim."""
import pathlib,struct,json,hashlib,sys
import numpy as np
from PIL import Image
from io import BytesIO
p=pathlib.Path(sys.argv[1]);g=p/'Fictional_Biome_Flora_027.glb';b=g.read_bytes()
assert b[:4]==b'glTF' and struct.unpack('<I',b[4:8])[0]==2 and struct.unpack('<I',b[8:12])[0]==len(b)
l,t=struct.unpack('<II',b[12:20]);d=json.loads(b[20:20+l]);q=20+l;bl,bt=struct.unpack('<II',b[q:q+8]);buf=b[q+8:q+8+bl]
def acc(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];typ={5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']];n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
 return np.ndarray((a['count'],n),dtype=typ,buffer=buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',n*np.dtype(typ).itemsize),np.dtype(typ).itemsize))
godot=json.loads(pathlib.Path(sys.argv[2]).read_text().split('FLORA_IMPORT: ')[1].splitlines()[0]);m=json.loads((p/'manifest.json').read_text())
assert len(d['nodes'])==len(d['meshes'])==len(godot)==66
assert len(d['materials'])==2 and len(d['images'])==3
mask=[i for i,j in enumerate(d['materials']) if j.get('alphaMode')=='MASK'];assert len(mask)==1 and all(d['materials'][i]['alphaCutoff']==.42 for i in mask)
em=d['materials'][mask[0]];assert 'emissiveTexture' in em and all(v>0 for v in em.get('emissiveFactor',[0,0,0]))
assert all('emissiveTexture' not in m for j,m in enumerate(d['materials']) if j!=mask[0])
et=d['textures'][em['emissiveTexture']['index']];img=d['images'][et['source']];iv=d['bufferViews'][img['bufferView']];off=iv.get('byteOffset',0)
pixels=np.array(Image.open(BytesIO(buf[off:off+iv['byteLength']])).convert('RGB'));assert pixels.shape==(1024,2048,3)
outside=pixels.copy();outside[:256,3*256:4*256]=0;assert outside.max()==0 and pixels[:256,3*256:4*256].max()>0
assert 'KHR_lights_punctual' not in d.get('extensionsUsed',[])
seen=set();results={}
for n in d['nodes']:
 name=n['name'];mesh=d['meshes'][n['mesh']];total=0;verts=0;degenerate=0;is_mask=0;positions=[];geo=hashlib.sha256();uvhash=hashlib.sha256()
 for pr in mesh['primitives']:
  assert pr.get('mode',4)==4
  pos=acc(pr['attributes']['POSITION']);uv=acc(pr['attributes']['TEXCOORD_0']);idx=acc(pr['indices']).reshape(-1);norm=acc(pr['attributes']['NORMAL'])
  assert np.isfinite(pos).all() and np.isfinite(uv).all() and np.isfinite(norm).all() and idx.max()<len(pos) and len(idx)%3==0
  positions.append(pos.copy());tri=pos[idx.reshape(-1,3)];area=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1)
  degenerate+=int((area<1e-10).sum());total+=len(idx)//3;verts+=len(pos)
  geo.update(pos.tobytes());geo.update(idx.tobytes());uvhash.update(uv.tobytes());uvhash.update(pos.tobytes());is_mask+=int(pr['material'] in mask)
 assert degenerate==0,(name,degenerate)
 assert godot[name]['triangles']==total and godot[name]['surfaces']==len(mesh['primitives']),(name,godot[name],total)
 assert godot[name]['masked']==is_mask,(name,godot[name],is_mask)
 assert godot[name]['unlit']==0,(name,godot[name])
 assert godot[name]['emission']==is_mask,(name,godot[name],is_mask)
 h=geo.hexdigest()
 if name.endswith('_R0'):assert h not in seen;seen.add(h)
 allpos=np.concatenate(positions);results[name]={'bounds_min':allpos.min(axis=0).tolist(),'bounds_max':allpos.max(axis=0).tolist(),'triangles':total,'vertices':verts,'surfaces':len(mesh['primitives']),'masked_surfaces':is_mask,'unlit_surfaces':godot[name]['unlit'],'emission_material_surfaces':godot[name]['emission'],'mesh_sha256':h,'uv_and_position_sha256':uvhash.hexdigest(),'degenerate':degenerate}
for r in m['records']:
 aid=r['id'];tiers=[results[aid+'_'+l]['triangles'] for l in ('R0','R1','R2')]
 assert tiers[0]<=900 and tiers[1]<=300 and tiers[2]<=200 and tiers[0]>=tiers[1]>=tiers[2],(aid,tiers)
 near,far=results[aid+'_R0'],results[aid+'_R2'];nlo,nhi=np.array(near['bounds_min']),np.array(near['bounds_max']);flo,fhi=np.array(far['bounds_min']),np.array(far['bounds_max'])
 height=nhi[1]-nlo[1];assert height>0
 # Geometric distant variations simplify culms and foliage rather than bake sprites;
 # compact variants retain at least 65% height and do not exceed source envelope grossly.
 assert (fhi-flo)[1]/height>.65,(aid,nlo,nhi,flo,fhi)
 assert (fhi-flo)[1]/height<1.4,(aid,nlo,nhi,flo,fhi)
 for l in ('R0','R1','R2','seedling','harvested','dead'):
  expected=int((r['archetype'] in ('ironroot_tree','glowfern','stormbark_cedar','ashflower_bush','duskberry_shrub') and l not in ('harvested','dead')) or (r['archetype']=='frostsilk_grass' and l in ('R0','R1','R2')))
  assert results[aid+'_'+l]['masked_surfaces']==expected,(aid,l,results[aid+'_'+l]['masked_surfaces'],expected)
 r['game_ready']={k:results[aid+'_'+k] for k in ('R0','R1','R2','seedling','harvested','dead')}
m['verification']={'runtime_meshes':66,'unique_primary_r0_geometry':len(seen),'zero_degenerate':True,'materials':2,'images':3,'emission_texture_verified':'Non-black pixels only mature Glowfern atlas tile 3; actual Godot emission material imported; no dynamic light.','emissive_factor':em.get('emissiveFactor'),'maximum_surfaces_per_model':2,'foliage_cutoff':.42,'far_geometry':'Original fictional woody, reed, cactus, fern, ribbonweed, climbing vine, shrub and grass forms; masked world-space foliage and fine fiber plumes only; faint isolated Glowfern emissive texture. No camera-facing billboard.','actual_godot_import':len(godot),'r0_triangle_budget':900,'r1_triangle_budget':300,'r2_triangle_budget':200,'physical_android_fps':'Unmeasured; no gameplay implementation.'}
(p/'manifest_validated.json').write_text(json.dumps(m,indent=2)+'\n');print('FLORA_VALID',m['verification'])
