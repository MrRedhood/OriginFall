"""Independent adult FAU-000011 gorilla, robust silverback exterior. Original geometry from ape anatomy and knuckle walking stance."""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000011';title='Gorilla';TAU=math.tau;scale=1.0
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(53011);N=1024;size=N//2
x,y=np.meshgrid(np.arange(size,dtype=np.float32)/size,np.arange(size,dtype=np.float32)/size)
rgb=np.ones((N,N,4),np.float32);norm=np.empty_like(rgb);norm[:]=(.5,.5,1,1)
# Natural dark primate hair, leathery skin and iris reference atlases.
for idx,c in enumerate([(.087,.080,.065),(.035,.027,.022),(.006,.005,.004),(.27,.14,.047)]):
 yy,xx=divmod(idx,2);length=133 if idx==1 else 170
 hair=np.sin((x*length+.67*np.sin(y*TAU*7))*TAU)*(0.009 if idx!=1 else .025)+np.sin((x*length*1.41+.61*np.sin(y*TAU*11))*TAU)*.009
 broad=.015*np.sin(x*TAU*4+np.sin(y*TAU*5))+ .012*np.cos(y*TAU*8)
 data=np.clip(np.asarray(c)+hair[:,:,None]+broad[:,:,None]+rng.normal(0,.014,(size,size,1)),0,1)
 rgb[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=data
 dy,dx=np.gradient(hair);nn=np.stack([-dx*7,-dy*7,np.ones_like(dx)],axis=-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True);norm[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=nn*.5+.5
def img(name,ary,color='sRGB'):
 im=bpy.data.images.new(name,N,N,alpha=True);im.colorspace_settings.name=color;im.pixels.foreach_set(ary.reshape(-1));im.filepath_raw=str(out/(name+'.png'));im.file_format='PNG';im.save();im.pack();return im
albedo=img('gorilla_coat_atlas',rgb);normal=img('gorilla_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Gorilla natural coat atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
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
# Torso strongly inclines downward towards pelvis, long arms and high shoulder ridge.
q,r=refine([(0,.61,.86),(0,.44,.94),(0,.21,1.055),(0,-.04,1.17),(0,-.25,1.27),(0,-.43,1.29),(0,-.55,1.24)],[(.14,.17),(.27,.30),(.34,.39),(.385,.37),(.425,.34),(.34,.27),(.15,.18)],6);flesh.append(tube('gorilla inclined barrel trunk',q,r,72,.009))
# Pronounced arched shoulders and upper neck/trapezius.
flesh.append(ell('powerful trapezius',(0,-.33,1.395),(.40,.30,.17),(.17,0,0),seg=56,rings=36))
q,r=refine([(0,-.32,1.29),(0,-.52,1.37),(0,-.70,1.39)],[(.27,.22),(.213,.218),(.155,.155)],6);flesh.append(tube('short deep gorilla neck',q,r,48,.005))
# Head projects forward from high shoulder, distinct crest and sloping brow, wide flat midface.
flesh.append(ell('gorilla crest skull',(0,-.69,1.47),(.210,.218,.229),(.12,0,0),seg=64,rings=40))
flesh.append(ell('sagittal crest',(0,-.647,1.626),(.133,.152,.120),(.16,0,0),seg=48,rings=28))
flesh.append(ell('ape protruding muzzle',(0,-.844,1.354),(.151,.130,.106),(.08,0,0),seg=56,rings=34))
flesh.append(ell('robust lower jaw',(0,-.775,1.280),(.157,.164,.104),(-.12,0,0),seg=48,rings=32))
for sx in [-1,1]:
 flesh.append(ell('malar cheek',(sx*.12,-.778,1.40),(.087,.101,.121),(-.12,0,sx*.1),seg=48,rings=30))
 flesh.append(ell('prominent brow ridge',(sx*.085,-.848,1.514),(.098,.050,.038),(0,sx*.11,sx*.1),seg=48,rings=28))
 flesh.append(ell('small high ear',(sx*.206,-.682,1.43),(.041,.039,.061),(0,0,sx*.18),seg=40,rings=28))
 # Rounded chest and muscular arms with low central elbow.
 flesh.append(ell('broad upper gorilla chest',(sx*.22,-.34,1.21),(.254,.292,.26),(.12,0,sx*.08),seg=56,rings=32))
 flesh.append(ell('massive deltoid',(sx*.395,-.315,1.26),(.212,.21,.237),(.13,0,sx*.13),seg=48,rings=32))
 pts=[(sx*.388,-.35,1.31),(sx*.485,-.27,1.12),(sx*.535,-.285,.84),(sx*.537,-.347,.65),(sx*.548,-.465,.43),(sx*.555,-.57,.26),(sx*.555,-.64,.145)]
 rs=[(.181,.18),(.175,.163),(.142,.145),(.13,.129),(.133,.139),(.101,.119),(.091,.105)]
 q,r=refine(pts,rs,6);flesh.append(tube('long knuckle walking arm',q,r,48,.007))
 # Folded hand: wrist tall, metacarpal dorsal arc, knuckle pads, curled fingers and opposed thumb.
 flesh.append(ell('broad curved forehand',(sx*.555,-.654,.139),(.116,.13,.122),(-.22,0,0),seg=48,rings=30))
 for k in range(4):
  xx=sx*.555+(k-1.5)*.050;yy=-.74+.011*abs(k-1.5)
  q,r=refine([(xx,yy,.154),(xx,yy-.018,.098),(xx,yy+.016,.048),(xx,yy+.05,.064)],[(.028,.033),(.03,.034),(.027,.031),(.02,.023)],4);flesh.append(tube('folded knuckle finger',q,r,24,.003))
 flesh.append(ell('opposed thumb',(sx*.442,-.642,.10),(.044,.071,.049),(.15,0,-sx*.23),seg=32,rings=22))
 flesh.append(ell('large gorilla glute',(sx*.208,.465,.85),(.21,.227,.245),(-.20,0,sx*.06),seg=56,rings=34))
 pts=[(sx*.205,.48,.99),(sx*.265,.36,.72),(sx*.292,.32,.48),(sx*.327,.55,.27),(sx*.339,.62,.11),(sx*.34,.545,.075)]
 rs=[(.208,.213),(.18,.188),(.139,.149),(.105,.119),(.091,.111),(.114,.141)]
 q,r=refine(pts,rs,6);flesh.append(tube('bent short rear leg',q,r,44,.006))
 flesh.append(ell('rear broad five toe foot',(sx*.34,.494,.069),(.123,.175,.068),seg=48,rings=28))
 for k in range(4):flesh.append(ell('rear toe',(sx*.34+(k-1.0)*.045,.35+.014*abs(k-1),.04),(.028,.064,.032),seg=24,rings=18))
 flesh.append(ell('inner opposed great toe',(sx*.233,.355,.052),(.044,.073,.042),(.03,0,sx*.31),seg=28,rings=20))
# Real broad and flat nose; no generic bear snout.
flesh.append(ell('gorilla flat broad nose bridge',(0,-.886,1.435),(.080,.042,.059),seg=48,rings=28))
flesh.append(ell('flattened ape nose base',(0,-.925,1.399),(.091,.045,.039),seg=48,rings=30))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.011;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Smooth gorilla anatomy','SMOOTH');mod.factor=.61;mod.iterations=9;bpy.ops.object.modifier_apply(modifier=mod.name)
parts=[(body,0,'body')]
for sx in [-1,1]:
 parts.append((ell('gorilla ear hollow',(sx*.22,-.71,1.43),(.026,.013,.042),(0,0,sx*.18),32,20),1,'head'))
 v=Vector((sx*.090,-.867,1.474));normal=Vector((sx*.28,-.955,.035)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.28,-normal,distance=.56);assert hit,sx
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('deep ape orbital lid',loc+normal*.002,(.023,.006,.012),rot,32,20),2,'head'))
 parts.append((ell('dark brown iris',loc+normal*.008,(.0085,.003,.008),rot,24,16),3,'head'))
 parts.append((ell('black pupil',loc+normal*.012,(.005,.0025,.005),rot,20,12),2,'head'))
 parts.append((ell('nostril recess',(sx*.062,-.970,1.388),(.029,.008,.017),(0,sx*.25,0),32,20),2,'head'))
# Straight broad lips under projecting muzzle, no smile.
path=[]
for xx,yy,zz in [(-.116,-.923,1.324),(-.079,-.948,1.318),(-.040,-.958,1.314),(0,-.961,1.314),(.040,-.958,1.314),(.079,-.948,1.318),(.116,-.923,1.324)]:
 v=Vector((xx,yy,zz));nr=Vector((xx*.85,-1,-.09)).normalized();hit,loc,no,f=body.ray_cast(v+nr*.23,-nr,distance=.46)
 if hit:path.append(tuple(loc+no*.0015))
if len(path)>2:parts.append((tube('gorilla lip crease',path,[(.0035,.003) for _ in path],12),2,'head'))
def uv_atlas(o,tile):
 act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.012);bpy.ops.object.mode_set(mode='OBJECT')
 col,row=tile%2,tile//2
 for loop in o.data.uv_layers.active.data:loop.uv.x=(col+.015+loop.uv.x*.97)/2;loop.uv.y=(row+.015+loop.uv.y*.97)/2
 o.data.materials.clear();o.data.materials.append(mat)
 for f in o.data.polygons:f.use_smooth=True
col=bpy.data.collections.new(aid+' original sculpt');scene.collection.children.link(col)
for lod,ratio in [('MASTER',1),('HQ',.027),('R0',.0059),('R1',.00130)]:
 obs=[]
 for original,tile,region in parts:
  claw=original.name.startswith('gorilla claw')
  if claw and lod in ('R0','R1'):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod!='MASTER':
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=.15 if claw else .15 if original.name.startswith('gorilla inner ear') and lod=='HQ' else .05 if original.name.startswith('gorilla inner ear') and lod=='R0' else .018 if original.name.startswith('gorilla inner ear') else max(.0008,ratio if region=='body' else min(.85,ratio*5));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Gorilla_working.blend'),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)

