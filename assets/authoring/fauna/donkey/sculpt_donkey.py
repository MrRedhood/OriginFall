"""Independent adult PAN-000024 donkey, adult plains donkey with original equid exterior, erect mane and single hooves."""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='PAN-000024';title='Donkey';TAU=math.tau;scale=.74
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(59024);N=1024;size=N//2
x,y=np.meshgrid(np.arange(size,dtype=np.float32)/size,np.arange(size,dtype=np.float32)/size)
rgb=np.ones((N,N,4),np.float32);norm=np.empty_like(rgb);norm[:]=(.5,.5,1,1)
# Natural dark primate hair, leathery skin and iris reference atlases.
for idx,c in enumerate([(.087,.080,.065),(.035,.027,.022),(.006,.005,.004),(.27,.14,.047)]):
 yy,xx=divmod(idx,2);length=133 if idx==1 else 170
 hair=np.sin((x*length+.67*np.sin(y*TAU*7)+.48*np.sin(y*TAU*31+x*TAU*8))*TAU)*(0.005 if idx!=1 else .010)+np.sin((x*length*1.41+.61*np.sin(y*TAU*11))*TAU)*.004+rng.normal(0,.003,(size,size))
 broad=.015*np.sin(x*TAU*4+np.sin(y*TAU*5))+ .012*np.cos(y*TAU*8)
 data=np.clip(np.asarray(c)+hair[:,:,None]+broad[:,:,None]+rng.normal(0,.009,(size,size,1)),0,1)
 rgb[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=data
 dy,dx=np.gradient(hair);nn=np.stack([-dx*7,-dy*7,np.ones_like(dx)],axis=-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True);norm[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=nn*.5+.5
def img(name,ary,color='sRGB'):
 im=bpy.data.images.new(name,N,N,alpha=True);im.colorspace_settings.name=color;im.pixels.foreach_set(ary.reshape(-1));im.filepath_raw=str(out/(name+'.png'));im.file_format='PNG';im.save();im.pack();return im
albedo=img('donkey_coat_atlas',rgb);normal=img('donkey_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Donkey natural coat atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
tex=nodes.new('ShaderNodeTexImage');tex.image=albedo;links.new(tex.outputs['Color'],p.inputs['Base Color']);texn=nodes.new('ShaderNodeTexImage');texn.image=normal;nm=nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.24;links.new(texn.outputs['Color'],nm.inputs['Color']);links.new(nm.outputs['Normal'],p.inputs['Normal'])
def act(o):
 bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
def ell(name,c,s,rot=(0,0,0),seg=48,rings=28):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=seg,ring_count=rings,location=c);o=bpy.context.object;o.name=name;o.scale=s;o.rotation_euler=rot;bpy.ops.object.transform_apply(location=False,rotation=True,scale=True);return o
def tube(name,points,cross,sides=24,crease=0):
 P=[Vector(p) for p in points];verts=[];faces=[]
 for j,p in enumerate(P):
  axis=(P[min(j+1,len(P)-1)]-P[max(j-1,0)]).normalized();up=Vector((1,0,0));up=(up-axis*up.dot(axis)).normalized()
  if up.length<.01:up=Vector((0,1,0))
  v=axis.cross(up).normalized();rx,ry=cross[j]
  for k in range(sides):
   a=k*TAU/sides;wave=1+crease*math.sin(a*5+j*2.3)+(.021*math.sin(j*2.8+.35*math.sin(a*3)) if name=='trunk' else 0)
   verts.append(tuple(p+up*math.cos(a)*rx*wave+v*math.sin(a)*ry*wave))
 for j in range(len(P)-1):
  for i in range(sides):faces.append((j*sides+i,j*sides+(i+1)%sides,(j+1)*sides+(i+1)%sides,(j+1)*sides+i))
 faces.extend([tuple(reversed(range(sides))),tuple(range((len(P)-1)*sides,len(P)*sides))])
 me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update();o=bpy.data.objects.new(name,me);scene.collection.objects.link(o);return o
def refine(P,R,steps=3):
 pp=[];rr=[]
 for j in range(len(P)-1):
  a,b=Vector(P[j]),Vector(P[j+1]);pre=Vector(P[max(0,j-1)]);post=Vector(P[min(len(P)-1,j+2)])
  for i in range(steps):
   t=i/steps;t2=t*t;t3=t2*t;p=.5*((2*a)+(-pre+b)*t+(2*pre-5*a+4*b-post)*t2+(-pre+3*a-3*b+post)*t3);pp.append(tuple(p));rr.append(tuple((1-t)*np.array(R[j])+t*np.array(R[j+1])))
 pp.append(P[-1]);rr.append(R[-1]);return pp,rr
def join(obs,name):
 bpy.ops.object.select_all(action='DESELECT')
 for o in obs:o.select_set(True)
 bpy.context.view_layer.objects.active=obs[0];bpy.ops.object.join();o=bpy.context.object;o.name=name;return o
flesh=[]
# Domestic donkey — rigged adult: deep barrel, short back, strong rounded croup and high withers.
q,r=refine([(0,.94,1.10),(0,.72,1.13),(0,.42,1.14),(0,.03,1.13),(0,-.34,1.17),(0,-.61,1.23),(0,-.78,1.21)],[(.10,.16),(.23,.28),(.28,.32),(.31,.34),(.31,.32),(.23,.28),(.11,.15)],7);flesh.append(tube('deep barrel donkey body',q,r,72,.005))
# Short robust equid neck, upward-forward cant with distinct lower throat and nuchal crest.
q,r=refine([(0,-.47,1.25),(0,-.64,1.42),(0,-.80,1.57),(0,-.95,1.74),(0,-1.07,1.91)],[(.24,.30),(.208,.27),(.167,.23),(.139,.18),(.117,.13)],7);flesh.append(tube('strong donkey neck',q,r,64,.004))
# Equine skull and elongated wedge-shaped muzzle: large orbit, taper to rounded lips.
flesh.append(ell('donkey skull',(0,-1.087,1.93),(.150,.172,.164),(.08,0,0),seg=60,rings=38))
q,r=refine([(0,-1.11,1.91),(0,-1.25,1.83),(0,-1.38,1.72),(0,-1.52,1.64)],[(.119,.128),(.105,.115),(.091,.094),(.079,.071)],6);flesh.append(tube('elongated donkey facial wedge',q,r,48,.003))
flesh.append(ell('donkey soft muzzle',(0,-1.52,1.64),(.115,.121,.087),(-.18,0,0),seg=48,rings=32))
flesh.append(ell('donkey lower jaw',(0,-1.24,1.745),(.101,.214,.079),(-.33,0,0),seg=48,rings=30))
for sx in [-1,1]:
 flesh.append(ell('equine cheek masseter',(sx*.090,-1.145,1.805),(.081,.125,.118),(.16,0,sx*.07),seg=48,rings=30))
 flesh.append(ell('upper orbital rim',(sx*.126,-1.11,1.963),(.044,.068,.037),(0,sx*.24,0),seg=40,rings=24))
 # Elongated pointed upright equine ears, modest outward splay.
 q,r=refine([(sx*.095,-.985,2.018),(sx*.13,-.954,2.22),(sx*.175,-.918,2.43),(sx*.214,-.90,2.53)],[(.049,.045),(.075,.055),(.059,.043),(.010,.010)],6);flesh.append(tube('donkey pointed ear',q,r,36,.003))
 # Long slim forelimb. Shoulder lies deep in body; carpal joint and cannon transition.
 flesh.append(ell('scapular muscle',(sx*.234,-.48,1.14),(.17,.22,.25),(.10,0,sx*.13),seg=52,rings=34))
 pts=[(sx*.235,-.49,1.18),(sx*.245,-.46,.96),(sx*.245,-.51,.77),(sx*.248,-.56,.61),(sx*.25,-.545,.43),(sx*.25,-.55,.23),(sx*.25,-.565,.14),(sx*.25,-.59,.09)]
 rs=[(.142,.17),(.11,.12),(.073,.080),(.055,.063),(.043,.049),(.034,.041),(.045,.053),(.061,.078)]
 q,r=refine(pts,rs,6);flesh.append(tube('donkey slender front limb',q,r,40,.002))
 flesh.append(ell('rounded gluteal rump',(sx*.22,.70,1.10),(.20,.25,.27),(-.12,0,sx*.04),seg=56,rings=34))
 # Hind limb controlled natural hock and powerful thigh, distinctly bent unlike front.
 pts=[(sx*.23,.70,1.15),(sx*.245,.58,.92),(sx*.253,.48,.75),(sx*.258,.65,.58),(sx*.263,.77,.46),(sx*.263,.76,.24),(sx*.265,.74,.14),(sx*.265,.70,.09)]
 rs=[(.18,.20),(.137,.151),(.098,.11),(.071,.081),(.053,.061),(.036,.042),(.043,.052),(.062,.079)]
 q,r=refine(pts,rs,6);flesh.append(tube('donkey muscular rear leg',q,r,40,.003))
 for yy in [-.60,.70]:
  flesh.append(ell('single solid equine hoof',(sx*(.25 if yy<0 else .265),yy,.067),(.063,.092,.066),(.10,0,0),seg=44,rings=26))
# Thin tail from dock, dark coarse brush on lower portion.
q,r=refine([(0,.90,1.17),(0,1.02,1.04),(0,1.08,.83),(0,1.095,.63),(0,1.12,.46),(0,1.13,.37)],[(.046,.047),(.036,.039),(.027,.028),(.022,.024),(.022,.025),(.016,.018)],6);flesh.append(tube('donkey hanging tail',q,r,36,.003))
flesh.append(ell('tail brush tassel',(0,1.14,.35),(.040,.048,.115),(.20,0,0),seg=40,rings=26))
# Characteristic short stiff upright black/white mane, narrow wedge over nape rather than horse's hanging mane.
q,r=refine([(0,-.35,1.43),(0,-.48,1.61),(0,-.62,1.81),(0,-.76,1.98),(0,-.91,2.08)],[(.049,.07),(.039,.082),(.037,.078),(.029,.063),(.013,.026)],7);flesh.append(tube('upright donkey bristly mane',q,r,36,.025))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.011;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Smooth donkey anatomy','SMOOTH');mod.factor=.55;mod.iterations=7;bpy.ops.object.modifier_apply(modifier=mod.name)
for v in body.data.vertices:
 if v.co.z<.018:v.co.z=.018
body.data.update()
parts=[(body,0,'body')]
for sx in [-1,1]:
 parts.append((ell('donkey ear inner skin',(sx*.163,-.972,2.31),(.041,.017,.148),(0,-sx*.23,sx*.06),36,24),1,'head'))
 v=Vector((sx*.137,-1.155,1.945));normal=Vector((sx*.88,-.47,.07)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.30,-normal,distance=.60);assert hit,sx
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('donkey dark eyelid',loc+normal*.003,(.034,.009,.023),rot,36,22),2,'head'))
 parts.append((ell('brown equine iris',loc+normal*.010,(.017,.005,.016),rot,28,18),3,'head'))
 parts.append((ell('horizontal equine pupil',loc+normal*.014,(.011,.003,.007),rot,24,16),2,'head'))
 v=Vector((sx*.060,-1.615,1.665));nr=Vector((sx*.55,-.83,.08)).normalized();hit,loc,no,f=body.ray_cast(v+nr*.20,-nr,distance=.40);assert hit
 parts.append((ell('donkey nostril',loc+nr*.002,(.025,.009,.014),Vector((0,1,0)).rotation_difference(nr).to_euler(),32,20),2,'head'))
for sx in [-1,1]:
 path=[]
 for xx,yy,zz in [(0,-1.625,1.605),(.045,-1.601,1.600),(.071,-1.55,1.594),(.084,-1.48,1.60),(.094,-1.42,1.607)]:
  v=Vector((sx*xx,yy,zz));nr=Vector((sx*.76,-.57,-.12)).normalized();hit,loc,no,f=body.ray_cast(v+nr*.19,-nr,distance=.38)
  if hit:path.append(tuple(loc+no*.002))
 if len(path)>2:parts.append((tube('donkey lip seam',path,[(.003,.003) for _ in path],12),2,'head'))
def uv_atlas(o,tile):
 act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.012);bpy.ops.object.mode_set(mode='OBJECT')
 col,row=tile%2,tile//2
 for loop in o.data.uv_layers.active.data:loop.uv.x=(col+.015+loop.uv.x*.97)/2;loop.uv.y=(row+.015+loop.uv.y*.97)/2
 o.data.materials.clear();o.data.materials.append(mat)
 for f in o.data.polygons:f.use_smooth=True
col=bpy.data.collections.new(aid+' original sculpt');scene.collection.children.link(col)
for lod,ratio in [('MASTER',1),('HQ',.033),('R0',.0059),('R1',.00175)]:
 obs=[]
 for original,tile,region in parts:
  claw=original.name.startswith('donkey claw')
  if claw and lod in ('R0','R1'):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod!='MASTER':
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=.15 if claw else .15 if original.name.startswith('donkey inner ear') and lod=='HQ' else .05 if original.name.startswith('donkey inner ear') and lod=='R0' else .018 if original.name.startswith('donkey inner ear') else max(.0008,ratio if region=='body' else min(.85,ratio*5));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Donkey_working.blend'),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)

