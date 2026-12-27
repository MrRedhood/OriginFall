"""Editable high-detail juvenile art refinement, derived solely from existing user-authorized source."""
import bpy,os,sys,math,json,bmesh,hashlib,collections,numpy as np
from pathlib import Path
from mathutils import Vector,Quaternion
from mathutils.kdtree import KDTree
sys.path.insert(0,str(Path(__file__).resolve().parent));from shape_repair import repair_morphed_surface
ROOT=Path(os.environ.get('ORIGINFALL_JUV_REPAIR_OUT',str(Path(__file__).resolve().parent/'domestic')));SRC=Path(os.environ.get('ORIGINFALL_JUV_ORIGINAL',str(Path(__file__).resolve().parent.parent/'life_juveniles/sources')))
SPECS=[('CattleCalf','PAN-000026','Domestic cattle calf','cattle'),('BuffaloCalf','PAN-000027','Domestic water buffalo calf','buffalo'),('Lamb','PAN-000051','Domestic sheep lamb','lamb'),('GoatKid','PAN-000052','Domestic goat kid','goat'),('Piglet','PAN-000053','Domestic piglet','pig'),('Foal','PAN-000023','Domestic horse foal','horse'),('DonkeyFoal','PAN-000024','Domestic donkey foal','donkey'),('Puppy','PAN-000049','Domestic dog puppy','dog'),('Kitten','PAN-000050','Domestic cat kitten','cat')]
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def ss(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def sm(a,b,x):t=max(0,min(1,(x-a)/(b-a)));return t*t*(3-2*t)
def getbounds(o):return [[min(v.co[i] for v in o.data.vertices),max(v.co[i] for v in o.data.vertices)] for i in range(3)]
def islands(o):
 v=o.data.vertices;seams=collections.defaultdict(list);edges=collections.defaultdict(set)
 for a in v:seams[tuple(round(x,4) for x in a.co)].append(a.index)
 for e in o.data.edges:
  a,b=e.vertices;edges[a].add(b);edges[b].add(a)
 for group in seams.values():
  for a in group[1:]:edges[group[0]].add(a);edges[a].add(group[0])
 seen=set();parts=[]
 for a in v:
  if a.index in seen:continue
  stack=[a.index];seen.add(a.index);part=[]
  while stack:
   k=stack.pop();part.append(k)
   for j in edges[k]-seen:seen.add(j);stack.append(j)
  coords=[v[k].co for k in part]
  parts.append((part,[min(c[i] for c in coords) for i in range(3)],[max(c[i] for c in coords) for i in range(3)]))
 return sorted(parts,key=lambda a:len(a[0]),reverse=True)

def strip(o,base,kind):
 h=base['frontLUpper'][0].z;sh=h;head=base['head'][0];neck=base.get('neckA',base.get('neck'))[0];tail=base.get('tailA',base.get('tail0'))[0]
 def warp(co):
  p=co.copy();x,y,z=p;reach=max(h*.15,abs(head.y-neck.y));f=sm(0,reach*.90,neck.y-y)*sm(h*.55,h*.93,z)
  # Small realistic corrections after the already age-specific transform. Small enough for existing rest rig.
  if kind in ('cat','dog'):
   # A gently fuller cranium, short infant muzzle, less exaggerated pointy pinnae. 
   p.x*=1+f*(.075 if kind=='cat' else .045)
   p.z+=(z-head.z)*f*.07
   p.y+=max(0,head.y-y)*f*(.10 if kind=='cat' else .045)
   e=sm(head.z+h*.08,head.z+h*.28,z)*f
   if kind=='cat':p.z-=max(0,z-head.z-h*.08)*.18*e
   # Slightly broaden the chest and paw pads without a toy-sized foot.
   body=(1-f)*sm(h*.38,h*.77,z);p.x*=1+.06*body
  elif kind=='pig':
   body=(1-f)*sm(h*.45,h*1.12,z);p.x*=1-.08*body;p.z-=max(0,z-h)*.075*body
   p.y+=max(0,head.y-y)*.025*f
  else:
   # Light young stock: narrow chest and barrel with long but credible limbs.
   body=(1-f)*sm(h*.55,h*.92,z)
   p.x*=1-(.045 if kind in ('cattle','buffalo','horse','donkey') else .025)*body
   p.y+=max(0,head.y-y)*.025*f
  # Slight softening of lower leg edges and dorsal seam by shape only. No anatomy inversion.
  return p
 for v in o.data.vertices:v.co=warp(v.co)
 if kind in ('cat','dog','pig'):
  parts=islands(o)
  # Preserve continuous body, refine pinnae and facial landmarks independently where they are authored islands.
  if kind=='cat':
   for ids,lo,hi in parts[1:]:
    if lo[2]>head.z+.015 and hi[2]>head.z+.05 and hi[2]-lo[2]>.025:
     cx=(lo[0]+hi[0])*.5;cy=(lo[1]+hi[1])*.5
     for i in ids:
      q=o.data.vertices[i].co;q.z=lo[2]+(q.z-lo[2])*.61;q.x=cx+(q.x-cx)*1.13;q.y=cy+(q.y-cy)*1.08
    elif .005<hi[2]-lo[2]<.020 and lo[2]>head.z and hi[1]<head.y-.02:
     c=Vector([(a+b)*.5 for a,b in zip(lo,hi)])
     for i in ids:o.data.vertices[i].co=c+(o.data.vertices[i].co-c)*1.14
  # Smooth deep facial folds/oversized cheek ruff and round exaggerated baby head gently.
  main=set(parts[0][0])
  if kind=='cat':
   for j in main:
    q=o.data.vertices[j].co
    neckmask=sm(head.y-.015,neck.y+.006,q.y)*sm(sh*.50,sh*.90,q.z)*(1-sm(sh*1.02,sh*1.4,q.z))
    q.x*=1-.12*neckmask
    # Widen compact muzzle bridge, shorten elongated neck/chin to a small realistic muzzle.
    chin=sm(neck.y,head.y-.015,q.y) if neck.y<head.y-.015 else sm(abs(neck.y),abs(head.y),-q.y)
    if q.z<head.z*.90:q.z+=sh*.035*chin
  elif kind=='pig':
   # Slim shoulder/full chest; shorten exaggerated lower hoof knobs, retain cloven toe separation.
   for j in main:
    q=o.data.vertices[j].co
    shoulder=sm(neck.y-.05,neck.y+.055,q.y)*(1-sm(neck.y+.055,neck.y+.13,q.y))*sm(sh*.35,sh*.75,q.z)
    q.x*=1-.07*shoulder
    if q.z<sh*.17:
     side='L' if q.x>=0 else 'R';leg=('front' if q.y<0 else 'hind')+side
     paw=base.get(leg+'Paw')
     if paw:
      c=paw[0];f=1-sm(sh*.04,sh*.17,q.z);q.x=c.x+(q.x-c.x)*(1-.16*f);q.y=c.y+(q.y-c.y)*(1-.10*f)
 o.data.update()
 return warp
def coat(o,kind,base):
 mat=o.data.materials[0];mat.use_nodes=True;node=next(n for n in mat.node_tree.nodes if n.type=='TEX_IMAGE' and n.image.colorspace_settings.name!='Non-Color');im=node.image
 # New independent packed juvenile atlas. Original adult/juvenile files untouched.
 new=im.copy();new.name=o.name+'_natural_coat';node.image=new;w,h=new.size[:];px=np.empty(w*h*4,np.float32);new.pixels.foreach_get(px);px=px.reshape((h,w,4))
 uv=o.data.uv_layers.active.data;o.data.calc_loop_triangles();parts=islands(o);main=set(parts[0][0]);occupied=np.zeros((h,w),dtype=bool);painted=np.zeros((h,w),dtype=bool)
 if kind=='cat':
  for ids,lo,hi in parts[1:]:
   # Only larger outer pinna geometry; preserve dark ear interiors and facial details.
   if lo[2]>.13 and hi[2]-lo[2]>.022 and len(ids)>=26:main.update(ids)
 bone=base['frontLUpper'][0];head=base['head'][0];neck=base.get('neckA',base.get('neck'))[0];sh=max(.04,bone.z);height=max(v.co.z for v in o.data.vertices);span=max(v.co.y for v in o.data.vertices)-min(v.co.y for v in o.data.vertices)
 rng=np.random.default_rng(731+sum(ord(c) for c in kind));noise=rng.normal(0,1,(h,w)).astype(np.float32)
 # Preserve underlying baked detail and normal texture, enrich species coat with natural tonal fields.
 for tri in o.data.loop_triangles:
  tx=np.array([[uv[i].uv.x*(w-1),uv[i].uv.y*(h-1)] for i in tri.loops]);points=np.array([o.data.vertices[i].co[:] for i in tri.vertices]);lo=np.maximum(0,np.floor(tx.min(axis=0)).astype(int));hi=np.minimum([w-1,h-1],np.ceil(tx.max(axis=0)).astype(int))
  if (hi<lo).any():continue
  xx,yy=np.meshgrid(np.arange(lo[0],hi[0]+1),np.arange(lo[1],hi[1]+1));p=tx[0];u=tx[1]-p;v=tx[2]-p;den=u[0]*v[1]-u[1]*v[0]
  if abs(den)<1e-6:continue
  t=((xx-p[0])*v[1]-(yy-p[1])*v[0])/den;r=(u[0]*(yy-p[1])-u[1]*(xx-p[0]))/den;mask=(t>=-.004)&(r>=-.004)&(t+r<=1.004)
  if not mask.any():continue
  pos=points[0]+t[mask,None]*(points[1]-points[0])+r[mask,None]*(points[2]-points[0]);x,y,z=pos.T;rr=yy[mask];cc=xx[mask];occupied[rr,cc]=True;clr=px[rr,cc,:3];lum=clr.mean(axis=1)
  body=ss(sh*.12,sh*.43,z); main_face=all(i in main for i in tri.vertices)
  # Avoid changing black nose/eye/hoof pixels. High-frequency natural grain pattern soft and physically plausible.
  preserve=ss(.075,.19,lum)
  field=.5*np.sin(y/span*31+x/span*15+np.sin(z/sh*9))+.3*np.cos(z/sh*24+y/span*13)+.20*np.sin(x/span*63-z/sh*25)
  grit=noise[rr,cc]*.011+field*.018+.012*np.sin(y/span*650+z/sh*420+np.sin(x/span*350))
  if kind=='cat':
   # Soft natural brown-gray mackerel tabby, fading on underside and muzzle. Real irregular patches, no repetitive baked grooves.
   raw=(.50+.5*np.sin(y/span*71+1.2*np.sin(z/sh*10)+x/span*23+np.sin(y/span*19)));stripe=ss(.72,.97,raw)
   warm=np.array([.34,.28,.21]);dark=np.array([.15,.12,.085]);natural=warm+(dark-warm)*stripe[:,None]
   cream=(1-ss(sh*.46,sh*.67,z))*ss(sh*.07,sh*.26,z);natural=natural*(1-cream[:,None]*.34)+np.array([.60,.48,.32])*cream[:,None]*.34
   face=ss(abs(neck.y),abs(head.y)*1.16,-y)*(1-ss(head.z*.90,head.z*1.30,z));natural=natural*(1-face[:,None]*.45)+np.array([.45,.36,.25])*face[:,None]*.45
   natural+=grit[:,None]*.55
   shade=np.clip(lum[:,None]*.10+natural*.90,0,1);mix=np.full(len(x),.92 if main_face else .0)
  elif kind in ('cattle','buffalo'):
   # Realistic coat depth and mottling rather than uniform porcelain.
   natural=np.array([.31,.20,.11]) if kind=='cattle' else np.array([.20,.17,.13])
   natural=natural+field[:,None]*np.array([.060,.045,.029])+grit[:,None]
   shade=np.clip(clr*.66+natural*.35,0,1);mix=body*preserve*.65
  elif kind=='pig':
   natural=np.array([.61,.36,.26])+field[:,None]*np.array([.050,.035,.029])+grit[:,None]
   shade=np.clip(clr*.25+natural*.75,0,1);mix=np.full(len(x),.82 if main_face else .0);mix*=ss(sh*.025,sh*.17,z)
  elif kind=='dog':
   natural=np.array([.43,.27,.14])+field[:,None]*np.array([.09,.06,.033])+grit[:,None]
   shade=np.clip(clr*.61+natural*.39,0,1);mix=body*preserve*.65
  elif kind in ('horse','donkey'):
   natural=(np.array([.43,.25,.125]) if kind=='horse' else np.array([.29,.25,.20]))+field[:,None]*np.array([.055,.045,.037])+grit[:,None]
   shade=np.clip(clr*.68+natural*.32,0,1);mix=body*preserve*.48
  else:
   # Cream and tan fleece/short kid coat: retain original texture and dark points.
   natural=np.array([.48,.39,.29])+field[:,None]*.035+grit[:,None]
   shade=np.clip(clr*.81+natural*.19,0,1);mix=body*preserve*.34
  px[rr,cc,:3]=clr*(1-mix[:,None])+shade*mix[:,None];painted[rr,cc]|=mix>.15
 # Fill UV gutters around new painted islands, eliminate visible white atlas seams.
 fill=painted.copy()
 for _ in range(5):
  prev=fill.copy();nextpx=px.copy()
  for axis,step in ((0,1),(0,-1),(1,1),(1,-1)):
   srcmask=np.roll(prev,step,axis=axis);take=srcmask&~fill&~occupied
   if axis==0:take[0 if step==1 else -1,:]=False
   else:take[:,0 if step==1 else -1]=False
   rolled=np.roll(px,step,axis=axis);nextpx[take]=rolled[take];fill[take]=True
  px=nextpx
 new.pixels.foreach_set(px.reshape(-1));new.update();new.pack();mat.node_tree.nodes.active=node;node.select=True
 bsdf=next(n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
 if not bsdf.inputs['Roughness'].is_linked:bsdf.inputs['Roughness'].default_value=.78 if kind!='pig' else .63
 if 'Specular IOR Level' in bsdf.inputs:bsdf.inputs['Specular IOR Level'].default_value=.24
 for n in mat.node_tree.nodes:
  if n.type=='NORMAL_MAP' and kind in ('cat','pig'):n.inputs['Strength'].default_value=.12 if kind=='cat' else .24
def render(mesh,others,path,angle=(1,-.7,.35)):
 scene=bpy.context.scene
 for o in others:o.hide_render=o!=mesh;o.hide_set(o!=mesh)
 scene.world=scene.world or bpy.data.worlds.new('QA world')
 scene.world.use_nodes=True;bg=scene.world.node_tree.nodes.get('Background');bg.inputs[0].default_value=(.37,.43,.5,1);bg.inputs[1].default_value=.37
 coords=[v.co for v in mesh.data.vertices];lo=Vector([min(v[i] for v in coords) for i in range(3)]);hi=Vector([max(v[i] for v in coords) for i in range(3)]);center=(lo+hi)/2;size=max(hi-lo)
 bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam;cam.location=center+Vector(angle)*size*3;cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=size*1.23
 lamps=[]
 for vec,pow,sz in [((1,-1,2),220,1.8),((-1,.35,1.4),90,1.6),((.1,1.25,1.6),70,1.3)]:
  bpy.ops.object.light_add(type='AREA',location=center+Vector(vec)*size);l=bpy.context.object;l.data.energy=pow*size*size;l.data.size=sz*size;l.rotation_euler=(center-l.location).to_track_quat('-Z','Y').to_euler();lamps.append(l)
 scene.render.engine='CYCLES';scene.cycles.samples=24;scene.cycles.use_denoising=False;scene.render.film_transparent=True;scene.render.resolution_percentage=100;scene.render.resolution_x=480;scene.render.resolution_y=480;scene.render.image_settings.file_format='PNG';scene.view_settings.view_transform='AgX';scene.render.filepath=str(path)
 bpy.ops.render.render(write_still=True)
 for o in [cam]+lamps:bpy.data.objects.remove(o,do_unlink=True)
 for o in others:o.hide_set(False);o.hide_render=False
def duplicate_lod(hq,rig,id,tier,target):
 ob=hq.copy();ob.data=hq.data.copy();bpy.context.collection.objects.link(ob);ob.name=id+'_'+tier;ob.data.name=ob.name+'_mesh';ob.parent=rig;ob.hide_set(False);ob.hide_render=False
 bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);bpy.context.view_layer.objects.active=ob
 ob.data.calc_loop_triangles();count=len(ob.data.loop_triangles)
 # Decimate smooth HQ source mesh without topology-breaking subdivision. Preserve active UV and deform weights.
 mod=ob.modifiers.new('Mobile silhouette optimization','DECIMATE');mod.ratio=min(1,target/count);mod.use_collapse_triangulate=True
 # Apply ahead of inherited skin modifier, never bake a pose.
 bpy.ops.object.modifier_move_up(modifier=mod.name);bpy.ops.object.modifier_apply(modifier=mod.name)
 bm=bmesh.new();bm.from_mesh(ob.data);bmesh.ops.dissolve_degenerate(bm,dist=1e-8,edges=list(bm.edges));bm.to_mesh(ob.data);bm.free()
 for poly in ob.data.polygons:poly.use_smooth=True
 ob.data.validate(verbose=False,clean_customdata=False);ob.data.update();assert not ob.data.validate(verbose=False,clean_customdata=False)
 # Decimation interpolates weights. Renormalize retained weights and cap to four for native GPU skinning.
 for v in ob.data.vertices:
  weights=sorted([(x.group,x.weight) for x in v.groups if x.weight>1e-7],key=lambda a:a[1],reverse=True);chosen=weights[:4]
  total=sum(q for _,q in chosen)
  if total<1e-7:
   ob.vertex_groups.get('root').add([v.index],1,'REPLACE')
  else:
   for j,_ in weights[4:]:ob.vertex_groups[j].remove([v.index])
   for j,q in chosen:ob.vertex_groups[j].add([v.index],q/total,'REPLACE')
 return ob
def run(spec):
 stem,adult,name,kind=spec;id='JUV-'+adult;out=ROOT/id;out.mkdir(parents=True,exist_ok=True);path=SRC/(stem+'_RIGGED.blend');bpy.ops.wm.open_mainfile(filepath=str(path))
 rig=bpy.data.objects[id+'_RIG'];old=bpy.data.objects[id+'_R0'];district=bpy.data.objects[id+'_R1'];hq=bpy.data.objects[id+'_HQ'];master=bpy.data.objects[id+'_MASTER'];objs=[old,district,hq,master]
 for tr in rig.animation_data.nla_tracks:tr.mute=True
 rig.animation_data.action=None
 for b in rig.pose.bones:b.matrix_basis.identity()
 bpy.context.scene.frame_set(1);bpy.context.view_layer.update()
 base={b.name:(b.head_local.copy(),b.tail_local.copy()) for b in rig.data.bones};old_extent=getbounds(old);render(old,objs,out/'before.png')
 # Change visible geometry with same underlying skeleton, preserving current rest bindings and action names.
 strip(hq,base,kind);strip(district,base,kind);rest_repair={o.name.split('_')[-1]:repair_morphed_surface(o,kind,base,Path(__file__).resolve().parent.parent/'priority_animals') for o in (hq,district)};coat(hq,kind,base);coat(district,kind,base)
 for o in (old,master):bpy.data.objects.remove(o,do_unlink=True)
 hq.name=id+'_HQ';r0=duplicate_lod(hq,rig,id,'R0',3000 if kind in ('cat','dog','horse','donkey') else 2800)
 # Use the same painted HQ atlas for R0 and separate existing district atlas. 768px near and district texture cost bounded.
 r0.data.materials.clear();r0mat=hq.data.materials[0].copy();r0mat.name=id+'_R0_natural';r0.data.materials.append(r0mat)
 for n in r0mat.node_tree.nodes:
  if n.type=='TEX_IMAGE':
   im=n.image.copy();im.name=id+'_R0_'+n.name;im.scale(768,768);im.pack();n.image=im
 # Ground alignment only based on actual mesh feet and original R0; small localized corrections preserve bind continuity.
 shift=.004-min(v.co.z for v in r0.data.vertices)
 for o in (r0,hq,district):
  for v in o.data.vertices:v.co.z+=shift
  o['adult_asset_id']=adult;o['age_stage']='juvenile';o['asset_id']=id
  o.data.calc_loop_triangles()
 # Existing juvenile source atlas and actual native clips remain compatible.
 render(r0,[r0,hq,district],out/'after_R0.png');render(hq,[r0,hq,district],out/'after_HQ.png');render(r0,[r0,hq,district],out/'front_R0.png',(1,-1.8,.40))
 # Keep only editable three skinned meshes and original armature; remove unused images/materials to bound source.
 for o in list(bpy.data.objects):
  if o.type=='MESH' and o not in (r0,hq,district):bpy.data.objects.remove(o,do_unlink=True)
 for im in list(bpy.data.images):
  if im.users==0:bpy.data.images.remove(im)
 for m in list(bpy.data.materials):
  if m.users==0:bpy.data.materials.remove(m)
 for tr in rig.animation_data.nla_tracks:tr.mute=True
 rig.animation_data.action=None
 for b in rig.pose.bones:b.matrix_basis.identity()
 bpy.context.scene.frame_set(1)
 for o in (r0,hq,district):o.hide_set(o!=r0);o.hide_render=o!=r0
 bpy.ops.file.pack_all();blend=out/(stem+'_REFINED.blend');bpy.ops.wm.save_as_mainfile(filepath=str(blend),compress=True)
 def export(meshes,p):
  bpy.ops.object.select_all(action='DESELECT')
  for o in (r0,hq,district):o.hide_set(o not in meshes);o.select_set(o in meshes)
  rig.hide_set(False);rig.select_set(True);bpy.context.view_layer.objects.active=rig
  for tr in rig.animation_data.nla_tracks:tr.mute=False
  bpy.ops.export_scene.gltf(filepath=str(p),export_format='GLB',use_selection=True,export_extras=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_force_sampling=True)
 mobile=out/(stem+'_mobile.glb');close=out/(stem+'_HQ.glb');export([r0,district],mobile);export([hq],close)
 d={'id':id,'adult_id':adult,'name':name,'mode':'domestic original HQ juvenile refinement','source_sha256':sha(path),'source_blend':blend.name,'runtime_glb':mobile.name,'hq_glb':close.name,'bones':len(rig.data.bones),'clips':sorted(a.name for a in bpy.data.actions),'triangle_counts':{o.name.split('_')[-1]:len(o.data.loop_triangles) for o in (r0,district,hq)},'adult_mapped_juvenile_height':getbounds(r0)[2][1],'before_bounds':old_extent,'after_bounds':getbounds(r0),'rest_surface_repair':rest_repair,'limitations':'High-detail original juvenile HQ geometry refined, new bounded R0, existing corrected district R1. Textured realistic game art; source-based representative species, not photoreal or physically Android-verified.'}
 (out/'manifest.json').write_text(json.dumps(d,indent=2));print('REFINED',id,d['triangle_counts'],len(d['clips']),flush=True)
if __name__=='__main__':
 args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
 for a in SPECS:
  if not args or a[0] in args:run(a)
