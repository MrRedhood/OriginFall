"""Independent adult FAU-000014 giraffe, adult savanna giraffe with original elongated neck, sloping torso and tall limbs."""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000014';title='Giraffe';TAU=math.tau;scale=1.0
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(53014);N=1024;size=N//2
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
albedo=img('giraffe_coat_atlas',rgb);normal=img('giraffe_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Giraffe natural coat atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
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
# Species-specific proportional adult body: steep elevated withers, deep ribcage, sloping rump.
q,r=refine([(0,1.16,2.12),(0,.89,2.19),(0,.53,2.28),(0,.08,2.43),(0,-.32,2.54),(0,-.63,2.58),(0,-.88,2.49)],[(.18,.20),(.37,.40),(.43,.46),(.48,.51),(.46,.52),(.36,.39),(.17,.28)],6);flesh.append(tube('sloped giraffe torso',q,r,72,.006))
# Neck is a continuously tapering, slightly S-shaped column, with natural ventral musculature.
q,r=refine([(0,-.57,2.52),(0,-.72,2.83),(0,-.79,3.13),(0,-.86,3.45),(0,-.87,3.80),(0,-.95,4.15),(0,-1.02,4.47),(0,-1.10,4.66)],[(.34,.40),(.268,.33),(.219,.29),(.188,.225),(.159,.195),(.145,.170),(.142,.155),(.128,.13)],7);flesh.append(tube('very long tapered giraffe neck',q,r,64,.004))
# Giraffe head, broad orbit, long square muzzle, lower jaw chewing contour.
flesh.append(ell('raised skull',(0,-1.13,4.68),(.185,.235,.18),(.10,0,0),seg=64,rings=38))
flesh.append(ell('long narrow upper muzzle',(0,-1.36,4.56),(.127,.242,.113),(-.20,0,0),seg=56,rings=34))
flesh.append(ell('square softly rounded nose',(0,-1.57,4.51),(.128,.097,.083),(.08,0,0),seg=48,rings=32))
flesh.append(ell('giraffe lower jaw',(0,-1.34,4.485),(.122,.226,.072),(-.18,0,0),seg=48,rings=28))
for sx in [-1,1]:
 flesh.append(ell('cheek and masseter',(sx*.107,-1.19,4.59),(.105,.157,.125),(.12,0,sx*.08),seg=48,rings=30))
 flesh.append(ell('giraffe orbital ridge',(sx*.143,-1.18,4.74),(.061,.088,.050),(0,sx*.3,0),seg=36,rings=24))
 # Leaf-shaped broad ears, swept laterally.
 q,r=refine([(sx*.13,-1.02,4.73),(sx*.25,-.97,4.79),(sx*.39,-.92,4.83),(sx*.52,-.88,4.87)],[(.061,.046),(.087,.054),(.073,.043),(.008,.008)],5);flesh.append(tube('lateral pointed giraffe ear',q,r,36,.002))
 # Paired ossicones with dark tufted tips, not deer antlers.
 q,r=refine([(sx*.100,-1.09,4.79),(sx*.109,-1.055,4.91),(sx*.126,-1.047,5.00),(sx*.136,-1.055,5.065)],[(.048,.050),(.043,.046),(.038,.039),(.037,.038)],6);flesh.append(tube('small giraffe ossicone',q,r,32,.003))
 flesh.append(ell('ossicone rounded tip',(sx*.136,-1.055,5.065),(.044,.046,.041),seg=36,rings=22))
 # Long straight front limbs with characteristic high shoulder and narrow distal cannon bone.
 flesh.append(ell('high shoulder musculature',(sx*.30,-.56,2.42),(.23,.29,.38),(.08,0,sx*.03),seg=48,rings=32))
 pts=[(sx*.30,-.56,2.47),(sx*.35,-.585,2.09),(sx*.354,-.62,1.62),(sx*.353,-.60,1.20),(sx*.357,-.57,.82),(sx*.357,-.59,.39),(sx*.36,-.60,.20),(sx*.36,-.65,.125)]
 rs=[(.20,.24),(.145,.155),(.095,.112),(.084,.092),(.057,.063),(.045,.052),(.049,.062),(.077,.101)]
 q,r=refine(pts,rs,6);flesh.append(tube('tall giraffe forelimb',q,r,40,.002))
 # Hind limb: high thigh, gently bent hock, vertical narrow metatarsal.
 flesh.append(ell('hindquarter musculature',(sx*.26,.81,2.14),(.23,.29,.33),(-.15,0,sx*.03),seg=52,rings=34))
 pts=[(sx*.28,.83,2.23),(sx*.32,.72,1.88),(sx*.34,.52,1.54),(sx*.35,.80,1.23),(sx*.358,.95,.98),(sx*.358,.93,.55),(sx*.36,.90,.21),(sx*.36,.85,.125)]
 rs=[(.21,.25),(.16,.19),(.105,.12),(.088,.104),(.065,.075),(.044,.051),(.05,.062),(.078,.101)]
 q,r=refine(pts,rs,6);flesh.append(tube('tall giraffe hindlimb',q,r,40,.002))
 # Cloven hooves integrated with source; individual outer shell contours.
 for yy in [-.66,.84]:
  for j in [-1,1]:
   flesh.append(ell('split cloven hoof',(sx*.36+j*.044,yy,.075),(.046,.118,.074),(.08,0,0),seg=32,rings=20))
# Tail hangs from low sloped rump, with tuft lower than hock level.
pts=[(0,1.13,2.18),(0,1.28,2.02),(0,1.34,1.70),(0,1.37,1.36),(0,1.38,1.03),(0,1.42,.80)]
rs=[(.068,.068),(.052,.052),(.037,.038),(.031,.031),(.027,.028),(.020,.020)]
q,r=refine(pts,rs,6);flesh.append(tube('long giraffe tail',q,r,32,.003))
flesh.append(ell('tail dark tassel',(0,1.43,.765),(.052,.056,.125),(.24,0,0),seg=38,rings=24))
# Short stiff ridge of hair running along dorsal neck; silhouette built as a smooth narrow wedge.
q,r=refine([(0,-.26,2.73),(0,-.46,3.06),(0,-.58,3.43),(0,-.67,3.82),(0,-.76,4.17),(0,-.84,4.48)],[(.057,.071),(.049,.061),(.044,.055),(.039,.049),(.032,.041),(.015,.026)],7);flesh.append(tube('short dorsal neck mane',q,r,36,.024))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.018;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Smooth giraffe anatomy','SMOOTH');mod.factor=.54;mod.iterations=7;bpy.ops.object.modifier_apply(modifier=mod.name)
parts=[(body,0,'body')]
for sx in [-1,1]:
 # Forward-inner ear subtly darker, sculpted leaf.
 parts.append((ell('giraffe ear interior',(sx*.33,-.994,4.818),(.156,.012,.035),(0,-sx*.18,sx*.30),32,20),1,'head'))
 v=Vector((sx*.166,-1.23,4.719));normal=Vector((sx*.86,-.49,.09)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.38,-normal,distance=.76);assert hit,sx
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('large giraffe eye lid',loc+normal*.003,(.047,.012,.029),rot,36,22),2,'head'))
 parts.append((ell('dark warm iris',loc+normal*.014,(.025,.007,.024),rot,28,18),3,'head'))
 parts.append((ell('giraffe dark pupil',loc+normal*.020,(.014,.003,.013),rot,22,14),2,'head'))
 v=Vector((sx*.077,-1.634,4.54));nr=Vector((sx*.50,-.86,.10)).normalized();hit,loc,no,f=body.ray_cast(v+nr*.22,-nr,distance=.44);assert hit
 parts.append((ell('giraffe nostril',loc+nr*.002,(.026,.008,.014),Vector((0,1,0)).rotation_difference(nr).to_euler(),32,20),2,'head'))
for sx in [-1,1]:
 path=[]
 for xx,yy,zz in [(0,-1.65,4.475),(.065,-1.60,4.465),(.105,-1.51,4.455),(.121,-1.40,4.453),(.123,-1.32,4.46)]:
  v=Vector((sx*xx,yy,zz));nr=Vector((sx*.76,-.55,-.12)).normalized();hit,loc,no,f=body.ray_cast(v+nr*.25,-nr,distance=.5)
  if hit:path.append(tuple(loc+no*.002))
 if len(path)>2:parts.append((tube('giraffe lip crease',path,[(.004,.004) for _ in path],12),2,'head'))
def uv_atlas(o,tile):
 act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.012);bpy.ops.object.mode_set(mode='OBJECT')
 col,row=tile%2,tile//2
 for loop in o.data.uv_layers.active.data:loop.uv.x=(col+.015+loop.uv.x*.97)/2;loop.uv.y=(row+.015+loop.uv.y*.97)/2
 o.data.materials.clear();o.data.materials.append(mat)
 for f in o.data.polygons:f.use_smooth=True
col=bpy.data.collections.new(aid+' original sculpt');scene.collection.children.link(col)
for lod,ratio in [('MASTER',1),('HQ',.030),('R0',.0062),('R1',.00150)]:
 obs=[]
 for original,tile,region in parts:
  claw=original.name.startswith('giraffe claw')
  if claw and lod in ('R0','R1'):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod!='MASTER':
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=.15 if claw else .15 if original.name.startswith('giraffe inner ear') and lod=='HQ' else .05 if original.name.startswith('giraffe inner ear') and lod=='R0' else .018 if original.name.startswith('giraffe inner ear') else max(.0008,ratio if region=='body' else min(.85,ratio*5));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Giraffe_working.blend'),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)
