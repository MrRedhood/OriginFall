"""OriginFall FAU-000006: original adult male wolf, realistic exterior sculpt and mobile LOD.
No gameplay or real-world animal harm instructions. Blender 4.3.2.
"""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000006';title='Grey_Wolf';TAU=math.tau;scale=.70
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(53006);N=1024;size=N//2
x,y=np.meshgrid(np.arange(size,dtype=np.float32)/size,np.arange(size,dtype=np.float32)/size)
rgb=np.ones((N,N,4),np.float32);norm=np.empty_like(rgb);norm[:]=(.5,.5,1,1)
# Wolf gray guard hairs, dark saddle, nose pigment and cream undercoat.
for idx,c in enumerate([(.35,.32,.28),(.15,.12,.11),(.035,.027,.022),(.78,.73,.62)]):
 yy,xx=divmod(idx,2);length=133 if idx==1 else 170
 hair=np.sin((x*length+.67*np.sin(y*TAU*7))*TAU)*(0.009 if idx!=1 else .025)+np.sin((x*length*1.41+.61*np.sin(y*TAU*11))*TAU)*.009
 broad=.015*np.sin(x*TAU*4+np.sin(y*TAU*5))+ .012*np.cos(y*TAU*8)
 data=np.clip(np.asarray(c)+hair[:,:,None]+broad[:,:,None]+rng.normal(0,.009,(size,size,1)),0,1)
 rgb[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=data
 dy,dx=np.gradient(hair);nn=np.stack([-dx*7,-dy*7,np.ones_like(dx)],axis=-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True);norm[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=nn*.5+.5
def img(name,ary,color='sRGB'):
 im=bpy.data.images.new(name,N,N,alpha=True);im.colorspace_settings.name=color;im.pixels.foreach_set(ary.reshape(-1));im.filepath_raw=str(out/(name+'.png'));im.file_format='PNG';im.save();im.pack();return im
albedo=img('wolf_coat_atlas',rgb);normal=img('wolf_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Wolf natural coat mane muzzle atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
tex=nodes.new('ShaderNodeTexImage');tex.image=albedo;links.new(tex.outputs['Color'],p.inputs['Base Color']);texn=nodes.new('ShaderNodeTexImage');texn.image=normal;nm=nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.42;links.new(texn.outputs['Color'],nm.inputs['Color']);links.new(nm.outputs['Normal'],p.inputs['Normal'])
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
# Canid proportions: long distal limbs, narrow waist, deep thorax, sloping
# shoulder, long tapered muzzle and a shorter pendant brush tail, not feline anatomy.
torsoP=[(0,-.92,.91),(0,-.74,.98),(0,-.48,.99),(0,-.17,.97),(0,.20,.96),(0,.48,.96),(0,.70,.94),(0,.88,.91)]
torsoR=[(.118,.17),(.220,.32),(.238,.34),(.202,.29),(.171,.235),(.219,.263),(.174,.214),(.079,.105)]
pp,rr=refine(torsoP,torsoR,6);flesh.append(tube('wolf ribcage narrow tuck and loins',pp,rr,64,.006))
q,r=refine([(0,-.51,1.01),(0,-.72,1.09),(0,-.91,1.20),(0,-1.05,1.28)],[(.206,.28),(.202,.254),(.183,.206),(.125,.141)],6);flesh.append(tube('sloping neck ruff',q,r,56,.008))
headP=[(0,-.94,1.27),(0,-1.05,1.31),(0,-1.17,1.30),(0,-1.29,1.245),(0,-1.395,1.205),(0,-1.49,1.18),(0,-1.565,1.17)]
headR=[(.106,.13),(.174,.174),(.173,.161),(.140,.121),(.108,.083),(.086,.070),(.064,.052)]
q,r=refine(headP,headR,6);flesh.append(tube('canid skull long muzzle',q,r,56,.0))
flesh.append(ell('lower mandible',(0,-1.425,1.12),(.083,.153,.050),(.05,0,0)))
for x in [-1,1]:
 flesh.append(ell('scapula',(x*.154,-.59,.92),(.107,.202,.277),(.13,0,x*.05),40,24))
 flesh.append(ell('hind thigh',(x*.151,.56,.86),(.102,.192,.261),(-.25,0,x*.05),40,24))
 for typ,Y in [('front',-.58),('hind',.58)]:
  if typ=='front':
   pts=[(x*.14,Y,1.00),(x*.169,Y+.035,.70),(x*.177,Y+.005,.49),(x*.18,Y-.03,.23),(x*.18,Y-.01,.10),(x*.18,Y-.08,.05)];rs=[(.109,.14),(.073,.097),(.053,.063),(.032,.043),(.039,.048),(.062,.083)]
  else:
   pts=[(x*.134,Y,.95),(x*.17,Y-.08,.71),(x*.185,Y-.15,.52),(x*.18,Y+.08,.33),(x*.18,Y+.10,.17),(x*.18,Y+.01,.055)];rs=[(.127,.151),(.109,.131),(.064,.083),(.035,.051),(.035,.043),(.062,.080)]
  q,r=refine(pts,rs,4);flesh.append(tube(typ+str(x),q,r,30,.01))
  paw=(x*.18,Y-.09 if typ=='front' else Y+.01,.054);flesh.append(ell(typ+' paw',paw,(.065,.102,.049),seg=32,rings=20))
  for k in range(4):flesh.append(ell('toe',(paw[0]+(k-1.5)*.029,paw[1]-.061,.035),(.020,.041,.031),seg=20,rings=12))
# Downward thick tapered tail, natural irregular fur texture and subtle bends.
tailP=[(0,.84,.94),(0,.98,.80),(.015,1.15,.61),(.04,1.28,.44),(.080,1.36,.34),(.135,1.44,.29),(.18,1.49,.30)]
tailR=[(.071,.069),(.086,.084),(.092,.086),(.101,.090),(.080,.073),(.048,.041),(.015,.015)]
q,r=refine(tailP,tailR,5);flesh.append(tube('pendent brush tail',q,r,40,.023))
# Fur silhouette follows body: directional compact neck and cheek tufts, not woolly spheres.
for x in [-1,1]:
 for k in range(6):
  f=k/5;y=-.90+.39*f;z=1.29-.34*f
  q,r=refine([(x*(.105+.025*f),y,z),(x*(.20+.026*f),y+.065,z-.05),(x*(.203+.013*f),y+.12,z-.12)],[(.045,.048),(.023,.026),(.002,.002)],3)
  flesh.append(tube('directional neck guard fur',q,r,12,.015))
 for k in range(2):
  z=1.29-.067*k;y=-1.09+.03*k
  q,r=refine([(x*.11,y,z),(x*.15,y+.075,z-.02),(x*.16,y+.13,z-.06)],[(.033,.031),(.019,.020),(.003,.003)],3)
  flesh.append(tube('cheek guard fur',q,r,12,.015))
 flesh.append(ell('brow',(x*.124,-1.245,1.314),(.046,.059,.025),(.0,x*.10,x*.23),32,20))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.0075;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Anatomical coat polish','SMOOTH');mod.factor=.81;mod.iterations=13;bpy.ops.object.modifier_apply(modifier=mod.name)
parts=[(body,0,'body')]
def triang_ear(s):
 # Rounded canine pinna with real thickness and curved taper, avoids flat triangular plates.
 points=[(s*.130,-1.08,1.37),(s*.135,-1.08,1.445),(s*.151,-1.068,1.52),(s*.168,-1.058,1.596),(s*.174,-1.054,1.63)]
 radii=[(.082,.039),(.070,.034),(.047,.022),(.023,.012),(.005,.004)]
 q,r=refine(points,radii,3)
 return tube('upright triangular ear',q,r,14,.012)
for x in [-1,1]:
 parts.append((triang_ear(x),0,'head'))
 # Curved recessed inner pinna panel, dark edge shading mapped separately.
 q=[(x*.091,-1.112,1.410),(x*.168,-1.110,1.414),(x*.196,-1.101,1.444),(x*.170,-1.086,1.578),(x*.143,-1.094,1.53),(x*.105,-1.11,1.457)]
 center=tuple(sum(v[i] for v in q)/len(q) for i in range(3));center=(center[0],center[1]-.009,center[2])
 me=bpy.data.meshes.new('inner ear');me.from_pydata(q+[center],[],[(i,(i+1)%len(q),len(q)) for i in range(len(q))]);ob=bpy.data.objects.new('inner ear',me);scene.collection.objects.link(ob);parts.append((ob,1,'head'))

 v=Vector((x*.124,-1.273,1.287));normal=Vector((x*.64,-.76,.03)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.32,-normal,distance=.64);assert hit,x
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('orbital eyelid',loc+normal*.002,(.035,.008,.015),rot,32,20),2,'head'))
 parts.append((ell('gold amber iris',loc+normal*.009,(.012,.004,.010),rot,24,16),3,'head'))
 parts.append((ell('round pupil',loc+normal*.013,(.0055,.002,.0066),rot,20,12),2,'head'))
 # Nose black broad leathery surface blended into the muzzle tip.
parts.append((ell('nose',(0,-1.58,1.175),(.066,.032,.045),(0,0,0),40,24),2,'head'))
for x in [-1,1]:
 path=[]
 for xx,yy,zz in [(.009,-1.59,1.13),(.043,-1.55,1.127),(.071,-1.477,1.12),(.076,-1.386,1.110),(.096,-1.301,1.125)]:
  v=Vector((x*xx,yy,zz));n=Vector((x*.72,-.68,-.10)).normalized();hit,loc,no,f=body.ray_cast(v+n*.23,-n,distance=.46)
  if hit:path.append(tuple(loc+no*.002))
 if len(path)>2:parts.append((tube('canid lip',path,[(.0035,.0032) for _ in path],9),2,'head'))
 # A few short distinct guard whiskers only in HQ/master.
 for j in range(4):
  v=Vector((x*.054,-1.545+j*.025,1.15-j*.007));n=Vector((x*.75,-.65,0)).normalized();hit,loc,no,f=body.ray_cast(v+n*.20,-n,distance=.40)
  if hit:
   p=loc+no*.002;u=Vector((x*.055,-.035,-.006-j*.005));q,r=refine([tuple(p),tuple(p+u*.52),tuple(p+u)],[(.0012,.0012),(.00065,.00065),(.0002,.0002)],3);parts.append((tube('whisker filament',q,r,5),3,'head'))

def uv_atlas(o,tile):
 act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.012);bpy.ops.object.mode_set(mode='OBJECT')
 col,row=tile%2,tile//2
 for loop in o.data.uv_layers.active.data:loop.uv.x=(col+.015+loop.uv.x*.97)/2;loop.uv.y=(row+.015+loop.uv.y*.97)/2
 o.data.materials.clear();o.data.materials.append(mat)
 for f in o.data.polygons:f.use_smooth=True
col=bpy.data.collections.new(aid+' original sculpt');scene.collection.children.link(col);all_lods=[]
for lod,ratio in [('MASTER',1),('HQ',.019),('R0',.0034),('R1',.0009)]:
 obs=[]
 for original,tile,region in parts:
  filament=original.name.startswith('whisker filament')
  if filament and lod in ('R0','R1'):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod in ('R0','R1','HQ') and original.name.startswith('upright triangular ear'):
   mod=o.modifiers.new('Distance ear shape','DECIMATE');mod.ratio=.32 if lod=='HQ' else .13 if lod=='R0' else .052;bpy.ops.object.modifier_apply(modifier=mod.name)
  elif lod!='MASTER' and not filament and 'ear' not in original.name:
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=max(.0008,ratio if region in ('body','mane') else min(.85,ratio*5));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);all_lods.append(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/(title+'_working.blend')),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)
