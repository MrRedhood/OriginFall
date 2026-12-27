"""High-detail wild juvenile refinement from existing authorized adult HQ geometry and juvenile rig/action state."""
import bpy,os,sys,math,json,hashlib,numpy as np
from pathlib import Path
from mathutils import Vector
sys.path.insert(0,str(Path(__file__).resolve().parent))
from wild_helpers import specs,strip_mature_features,coat_variant,smooth,islands
from repair_domestic import render,duplicate_lod,getbounds,sha
ROOT=Path(os.environ.get('ORIGINFALL_WILD_REPAIR_OUTPUT',str(Path(__file__).resolve().parent/'wild')));OLD=Path(os.environ.get('ORIGINFALL_WILD_JUV_ORIGINAL',str(Path(__file__).resolve().parent.parent/'life_wild_juveniles')));ADULT=Path(os.environ.get('ORIGINFALL_ADULT_HQ',str(Path(__file__).resolve().parent/'adult_hq')))
def ss(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def natural_coat(o,kind,adult,sh,head):
 # Original baked texture carries small anatomical detail. Paint a new natural coat
 # only on continuous body triangles, protect separate eyes, whiskers, innermost ear skins.
 mat=o.data.materials[0];node=next(n for n in mat.node_tree.nodes if n.type=='TEX_IMAGE' and n.image.colorspace_settings.name!='Non-Color')
 im=node.image;w,h=im.size[:];px=np.empty(w*h*4,np.float32);im.pixels.foreach_get(px);px=px.reshape(h,w,4)
 uv=o.data.uv_layers.active.data;o.data.calc_loop_triangles();main=set(islands(o)[0][0]);occupied=np.zeros((h,w),dtype=bool);painted=np.zeros((h,w),dtype=bool);rng=np.random.default_rng(26+int(adult.split('-')[1]))
 noise=rng.normal(0,1,(h,w)).astype(np.float32);span=max(v.co.y for v in o.data.vertices)-min(v.co.y for v in o.data.vertices)
 for tri in o.data.loop_triangles:
  main_face=all(i in main for i in tri.vertices)
  tx=np.array([[uv[i].uv.x*(w-1),uv[i].uv.y*(h-1)] for i in tri.loops]);points=np.array([o.data.vertices[i].co[:] for i in tri.vertices]);lo=np.maximum(0,np.floor(tx.min(axis=0)).astype(int));hi=np.minimum([w-1,h-1],np.ceil(tx.max(axis=0)).astype(int))
  if (hi<lo).any():continue
  xx,yy=np.meshgrid(np.arange(lo[0],hi[0]+1),np.arange(lo[1],hi[1]+1));p=tx[0];u=tx[1]-p;v=tx[2]-p;den=u[0]*v[1]-u[1]*v[0]
  if abs(den)<1e-6:continue
  t=((xx-p[0])*v[1]-(yy-p[1])*v[0])/den;r=(u[0]*(yy-p[1])-u[1]*(xx-p[0]))/den;mask=(t>=-.006)&(r>=-.006)&(t+r<=1.006)
  if not mask.any():continue
  xyz=points[0]+t[mask,None]*(points[1]-points[0])+r[mask,None]*(points[2]-points[0]);x,y,z=xyz.T;rr=yy[mask];cc=xx[mask];occupied[rr,cc]=True
  if not main_face:continue
  clr=px[rr,cc,:3];lum=clr.mean(axis=1)
  f=.50*np.sin(y/span*29+x/span*13+np.sin(z/sh*12))+.30*np.cos(z/sh*23+y/span*17)+.20*np.sin(x/span*61-z/sh*29)
  grain=noise[rr,cc]*.009+f*.023+.010*np.sin(y/span*640+z/sh*400+np.sin(x/span*290))
  protect=ss(.045,.16,lum);hoof=(1-ss(sh*.025,sh*.12,z)) if kind in ('foal','deer','giraffe') else 0
  if kind=='lion':
   # Tawny baby coat, pale muzzle under eyes, subtle irregular retained cub spotting rather than mane seam.
   natural=np.array([.38,.25,.13])+grain[:,None];belly=1-ss(sh*.53,sh*.85,z);natural=natural*(1-belly[:,None]*.24)+np.array([.55,.40,.24])*belly[:,None]*.24
   dot=(np.sin(y/span*111+f*1.8)*np.cos(z/sh*38+x/span*43)>.63)&(z>sh*.50)&(y>head.y*.65)&(y<.86*span)
   natural[dot]*=.59 + .08*f[dot,None]
   shade=natural*.88+clr*.12;mix=np.full(len(x),.90)
  elif adult=='FAU-000030':
   # Red deer fawn: warm russet dorsal coat and off-white asymmetrical rows of soft spots.
   natural=np.array([.38,.20,.105])+grain[:,None];belly=1-ss(sh*.55,sh*.97,z);natural=natural*(1-belly[:,None]*.35)+np.array([.53,.38,.25])*belly[:,None]*.35
   spot=np.zeros(len(x));stride=span*.088
   for row,h0 in enumerate((sh*.88,sh*1.02,sh*1.13)):
    for j in range(7):
     cy=head.y*.35+j*stride+.035*span*math.sin(j*9+row*7);zz=h0+.027*sh*math.cos(j*17+row*13)
     radius=span*(.020+.006*((j+row)%3));dist=np.sqrt(((y-cy)/radius)**2+((z-zz)/(radius*.7))**2)
     spot=np.maximum(spot,1-ss(.74,1.16,dist))
   spot*=ss(sh*.07,sh*.15,abs(x))*ss(head.y*.65,head.y*.22,y)
   natural=natural*(1-spot[:,None]*.86)+np.array([.66,.53,.33])*spot[:,None]*.86
   shade=natural*.82+clr*.18;mix=np.full(len(x),.86)*(1-hoof)
  elif kind=='elephant':
   # Natural dark grey/brown hide, subtle original wrinkle map retained, no high-gloss plastic.
   natural=np.array([.25,.23,.205])+grain[:,None]*.55
   shade=clr*.18+natural*.82;mix=np.full(len(x),.88)
  elif kind=='dog':
   # Preserve distinctive fox ginger/dark legs and wolf grey guard hairs, enhance subtle coat variation.
   natural=np.array([.26,.25,.22]) if adult=='FAU-000006' else np.array([.43,.25,.12]);natural=natural+grain[:,None]
   shade=clr*.74+natural*.26;mix=protect*.45
  elif kind=='bear':
   natural=np.array([.22,.13,.075])+grain[:,None]*.8;shade=clr*.74+natural*.26;mix=protect*.47
  else:
   shade=np.clip(clr*.91+grain[:,None]*.45+[.025,.014,.006],0,1);mix=protect*.36*(1-hoof)
  if kind in ('lion','deer'):
   # Preserve original muzzle dark patches near facial tip and all fine black nose pixels.
   face=ss(abs(head.y)*.80,abs(head.y)*1.20,-y)
   mix*=1-.78*face*(1-protect)
  px[rr,cc,:3]=np.clip(clr*(1-mix[:,None])+shade*mix[:,None],0,1);painted[rr,cc]|=mix>.15
 fill=painted.copy()
 for _ in range(5):
  prev=fill.copy();nextpx=px.copy()
  for axis,step in ((0,1),(0,-1),(1,1),(1,-1)):
   srcmask=np.roll(prev,step,axis=axis);take=srcmask&~fill&~occupied
   if axis==0:take[0 if step==1 else -1,:]=False
   else:take[:,0 if step==1 else -1]=False
   rolled=np.roll(px,step,axis=axis);nextpx[take]=rolled[take];fill[take]=True
  px=nextpx
 im.pixels.foreach_set(px.reshape(-1));im.update();im.pack()
 for n in mat.node_tree.nodes:
  if n.type=='NORMAL_MAP':n.inputs['Strength'].default_value=.22 if kind in ('lion','cat','dog','bear') else .35

def process(spec):
 stem,adult,name,kind,s,bs,ys,zs,hs=spec;id='JUV-'+adult;out=ROOT/id;out.mkdir(parents=True,exist_ok=True)
 oldpath=OLD/id/(stem+'_juvenile.blend');adultpath=ADULT/(stem+'_HQ.glb')
 bpy.ops.wm.open_mainfile(filepath=str(oldpath));rig=bpy.data.objects[id+'_RIG'];before=bpy.data.objects[id+'_R0'];district=bpy.data.objects[id+'_R1']
 for tr in rig.animation_data.nla_tracks:tr.mute=True
 rig.animation_data.action=None
 for b in rig.pose.bones:b.matrix_basis.identity()
 bpy.context.scene.frame_set(1);bpy.context.view_layer.update()
 adult_old_bounds=getbounds(before);render(before,[before,district],out/'before.png')
 old_objs=set(bpy.data.objects);old_acts=set(bpy.data.actions);bpy.ops.import_scene.gltf(filepath=str(adultpath))
 added=set(bpy.data.objects)-old_objs;arm=next(o for o in added if o.type=='ARMATURE');hq=next(o for o in added if o.type=='MESH' and o.parent==arm and 'HQ' in o.name)
 for o in added:
  if o!=arm and o!=hq:bpy.data.objects.remove(o,do_unlink=True)
 # Original source rest coordinates from HQ adult rig; same actual bones as existing juvenile.
 old={b.name:(b.head_local.copy(),b.tail_local.copy(),b.matrix_local.to_3x3().copy()) for b in arm.data.bones};assert set(old)==set(b.name for b in rig.data.bones)
 head=old['head'][0];pelv=old['pelvis'][0];sh=old['frontLUpper'][0].z;abshead=abs(head.y)
 removed=strip_mature_features(hq,kind,head,sh);coat_variant(hq,kind,adult,sh,head);natural_coat(hq,kind,adult,sh,head)
 def warp(co):
  x,y,z=co;front=smooth(abshead*.57,abshead*.99,-y);high=smooth(sh*.68,sh*.99,z);hm=front*high;foot=1-smooth(sh*.08,sh*.34,z)
  if kind in ('foal','deer','giraffe'):
   nz=z*zs if z<=sh else sh*zs+(z-sh)*(.72 if kind=='giraffe' else .82);nx=x*(bs+hm*(hs-bs)+foot*.06)
  else:nz=z*zs;nx=x*(bs+hm*(hs-bs)+foot*.12)
  ny=y*ys
  if kind in ('lion','cat','dog','bear'):nx*=1+hm*.12;nz+=sh*.09*hm;ny-=max(0,y-pelv.y)*.12
  ny+=max(0,-(y-head.y))*(.19 if kind in ('cat','lion','dog','bear','deer','foal') else .08)*hm
  nz+=(z-head.z)*hm*(hs-1)*.64
  if kind=='elephant':
   hh=smooth(abshead*1.30,abshead*2.0,-y);ny+=max(0,-(y-head.y))*.13*hh;trunk=hh*(1-smooth(sh*.25,sh*.92,z))*max(0,1-abs(x)/(sh*.55));nz+=sh*.13*trunk
  if kind=='giraffe':tip=smooth(head.z+.16,head.z+.36,z);nz-=max(0,z-head.z-.14)*.5*tip
  # Newly refined anatomy: slightly fuller juvenile forehead and smaller lips, taper healthy limbs.
  # Keep remainder aligned to existing age rig; not another global scale.
  if kind=='deer':
   # Remove residual antler pedicle lumps from actual main skull surface, retaining ear geometry.
   knob=smooth(head.z+.04,head.z+.18,z)*(1-smooth(sh*.085,sh*.16,abs(x)))*smooth(abshead*.71,abshead*.99,-y)
   nz-=max(0,z-head.z-.045)*.55*knob
  if kind in ('lion','cat'):
   # Shorter jaw projection and broader young cranium.
   cranial=hm*smooth(head.z*.83,head.z*1.03,z);nx*=1+.075*cranial;nz+=sh*.045*cranial
  if kind=='lion':
   ruff=smooth(abshead*.40,abshead*.74,-y)*(1-smooth(abshead*.78,abshead*.98,-y))*smooth(sh*.48,sh*.88,z);nx*=1-.10*ruff
  if kind in ('lion','cat','dog','bear'):
   ny+=max(0,head.y-y)*hm*.04
   nz+=sh*.035*hm*smooth(head.z*.9,head.z*1.18,z)
   nx*=1+.04*hm
  return Vector((nx*s,ny*s,nz*s))
 parts_before=islands(hq)
 for v in hq.data.vertices:v.co=warp(v.co)
 if kind in ('lion','cat','bear'):
  for ids,lo,hi in parts_before[1:]:
   # Attached external ears remain genuine separate authored geometry, not synthetic spheres.
   if lo[2]>head.z*.99 and hi[2]>head.z*1.12 and hi[2]-lo[2]>.035*sh and (hi[0]<0 or lo[0]>0):
    coords=[hq.data.vertices[i].co.copy() for i in ids];center=Vector(tuple(sum(v[k] for v in coords)/len(coords) for k in range(3)))
    for j in ids:
     q=hq.data.vertices[j].co;delta=q-center;q.x=center.x+delta.x*1.16;q.z=center.z+delta.z*1.19;q.y=center.y+delta.y*1.05
 ground=min(v.co.z for v in hq.data.vertices);shift=adult_old_bounds[2][0]-ground
 for v in hq.data.vertices:v.co.z+=shift
 # Retain actual juvenile rest rig and existing motion; move copied HQ mesh to same parent, armature weights by bone name.
 hq.parent=rig
 for md in hq.modifiers:
  if md.type=='ARMATURE':md.object=rig
 bpy.data.objects.remove(arm,do_unlink=True)
 for a in list(bpy.data.actions):
  if a not in old_acts:bpy.data.actions.remove(a)
 hq.name=id+'_HQ';hq.data.name=hq.name+'_Mesh'
 for p in hq.data.polygons:p.use_smooth=True
 # Correct residual hard shiny texture contrast with physical roughness, preserve baked original normal details.
 for m in hq.data.materials:
  bsdf=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
  if not bsdf.inputs['Roughness'].is_linked:bsdf.inputs['Roughness'].default_value=.8 if kind!='elephant' else .72
  if 'Specular IOR Level' in bsdf.inputs:bsdf.inputs['Specular IOR Level'].default_value=.23
  tex=next(n for n in m.node_tree.nodes if n.type=='TEX_IMAGE' and n.image.colorspace_settings.name!='Non-Color');m.node_tree.nodes.active=tex
 # New mobile R0 from detailed original HQ silhouette, keeping R1 actual prior checks and skin.
 bpy.data.objects.remove(before,do_unlink=True);r0=duplicate_lod(hq,rig,id,'R0',3000 if kind in ('elephant','giraffe','foal','deer') else 2850)
 r0.data.materials.clear();mat=hq.data.materials[0].copy();mat.name=id+'_R0_detail';r0.data.materials.append(mat)
 for n in mat.node_tree.nodes:
  if n.type=='TEX_IMAGE':
   im=n.image.copy();im.name=id+'_R0_'+n.name;im.scale(768,768);im.pack();n.image=im
 for o in (r0,district,hq):
  o['adult_asset_id']=adult;o['age_stage']='juvenile';o['asset_id']=id
  o.data.calc_loop_triangles()
 render(r0,[r0,district,hq],out/'after_R0.png');render(hq,[r0,district,hq],out/'after_HQ.png');render(r0,[r0,district,hq],out/'front_R0.png',(1,-1.8,.40))
 for im in list(bpy.data.images):
  if im.users==0:bpy.data.images.remove(im)
 for m in list(bpy.data.materials):
  if m.users==0:bpy.data.materials.remove(m)
 for tr in rig.animation_data.nla_tracks:tr.mute=True
 rig.animation_data.action=None
 for b in rig.pose.bones:b.matrix_basis.identity()
 bpy.context.scene.frame_set(1)
 for o in (r0,district,hq):o.hide_set(o!=r0);o.hide_render=o!=r0
 bpy.ops.file.pack_all();blend=out/(stem+'_juvenile_REFINED.blend');bpy.ops.wm.save_as_mainfile(filepath=str(blend),compress=True)
 def export(meshes,p):
  bpy.ops.object.select_all(action='DESELECT')
  for o in (r0,hq,district):o.hide_set(o not in meshes);o.select_set(o in meshes)
  rig.hide_set(False);rig.select_set(True);bpy.context.view_layer.objects.active=rig
  for tr in rig.animation_data.nla_tracks:tr.mute=False
  bpy.ops.export_scene.gltf(filepath=str(p),export_format='GLB',use_selection=True,export_extras=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_force_sampling=True)
 mobile=out/(stem+'_juvenile.glb');close=out/(stem+'_juvenile_HQ.glb');export([r0,district],mobile);export([hq],close)
 d={'id':id,'adult_id':adult,'name':name,'mode':'Wild detailed adult source warped to original juvenile rest rig, age-specific maturity removal','original_juvenile_source_sha256':sha(oldpath),'adult_hq_source_sha256':sha(adultpath),'source_blend':blend.name,'runtime_glb':mobile.name,'hq_glb':close.name,'bones':len(rig.data.bones),'clips':sorted(a.name for a in bpy.data.actions),'triangle_counts':{o.name.split('_')[-1]:len(o.data.loop_triangles) for o in (r0,district,hq)},'adult_mapped_juvenile_height':getbounds(r0)[2][1],'before_bounds':adult_old_bounds,'after_bounds':getbounds(r0),'mature_features_removed':removed,'limitations':'Original authored HQ texture/normal with improved age anatomy and actual shape. Representative natural mobile game art, not photographic; optional HQ separately streamed; no physical Android validation.'}
 (out/'manifest.json').write_text(json.dumps(d,indent=2));print('REFINED',id,d['triangle_counts'],len(d['clips']),flush=True)
if __name__=='__main__':
 args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
 for spec in specs:
  if not args or spec[0] in args:process(spec)
