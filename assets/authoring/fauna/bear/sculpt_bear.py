"""OriginFall FAU-000008: original adult brown bear, realistic exterior sculpt and mobile LOD.
No gameplay or real-world animal harm instructions. Blender 4.3.2.
"""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000008';title='Brown_Bear';TAU=math.tau;scale=.92
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(53008);N=1024;size=N//2
x,y=np.meshgrid(np.arange(size,dtype=np.float32)/size,np.arange(size,dtype=np.float32)/size)
rgb=np.ones((N,N,4),np.float32);norm=np.empty_like(rgb);norm[:]=(.5,.5,1,1)
# Brown bear dark brown guard hairs, warm facial highlights and nose pigment.
for idx,c in enumerate([(.26,.15,.075),(.13,.078,.045),(.025,.022,.018),(.42,.28,.16)]):
 yy,xx=divmod(idx,2);length=133 if idx==1 else 170
 hair=np.sin((x*length+.67*np.sin(y*TAU*7))*TAU)*(0.009 if idx!=1 else .025)+np.sin((x*length*1.41+.61*np.sin(y*TAU*11))*TAU)*.009
 broad=.015*np.sin(x*TAU*4+np.sin(y*TAU*5))+ .012*np.cos(y*TAU*8)
 data=np.clip(np.asarray(c)+hair[:,:,None]+broad[:,:,None]+rng.normal(0,.009,(size,size,1)),0,1)
 rgb[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=data
 dy,dx=np.gradient(hair);nn=np.stack([-dx*7,-dy*7,np.ones_like(dx)],axis=-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True);norm[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=nn*.5+.5
def img(name,ary,color='sRGB'):
 im=bpy.data.images.new(name,N,N,alpha=True);im.colorspace_settings.name=color;im.pixels.foreach_set(ary.reshape(-1));im.filepath_raw=str(out/(name+'.png'));im.file_format='PNG';im.save();im.pack();return im
albedo=img('bear_coat_atlas',rgb);normal=img('bear_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Bear natural tawny guard-hair atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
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
# Broad Ursus arctos body: prominent muscular shoulder hump rising above
# hips, rounded belly, short neck, wide feet, and short unobtrusive tail.
torsoP=[(0,-.93,.84),(0,-.77,.92),(0,-.53,.99),(0,-.25,.99),(0,.03,.91),(0,.28,.88),(0,.55,.89),(0,.79,.86),(0,.94,.82)]
torsoR=[(.18,.22),(.28,.37),(.34,.44),(.36,.43),(.37,.38),(.38,.37),(.37,.37),(.29,.31),(.12,.15)]
q,r=refine(torsoP,torsoR,6);flesh.append(tube('bear massive barrel trunk',q,r,64,.007))
flesh.append(ell('raised muscular shoulder hump',(0,-.49,1.195),(.285,.37,.267),(.14,0,0),56,36))
q,r=refine([(0,-.63,.98),(0,-.85,1.005),(0,-1.02,.98),(0,-1.13,.94)],[(.28,.32),(.25,.28),(.22,.24),(.18,.19)],6);flesh.append(tube('bear thick short neck',q,r,56,.005))
# Broad forehead, slightly dished face and blunt tapering muzzle rather than a canid point.
headP=[(0,-.95,1.02),(0,-1.09,1.045),(0,-1.22,1.045),(0,-1.32,1.015),(0,-1.42,.953),(0,-1.49,.945),(0,-1.55,.947)]
headR=[(.16,.19),(.207,.201),(.215,.183),(.18,.14),(.126,.10),(.122,.093),(.102,.080)]
q,r=refine(headP,headR,6);flesh.append(tube('bear wide rounded skull',q,r,60,.004))
flesh.append(ell('bear lower muzzle',(0,-1.444,.894),(.114,.135,.066),(-.03,0,0),48,30))
for x in [-1,1]:
 flesh.append(ell('bear shoulder musculature',(x*.218,-.56,.83),(.177,.245,.322),(.12,0,x*.035),48,32))
 flesh.append(ell('bear broad hindquarter',(x*.242,.57,.76),(.179,.240,.30),(-.20,0,x*.05),48,32))
 for typ,Y in [('front',-.57),('hind',.57)]:
  if typ=='front':
   pts=[(x*.228,Y,.98),(x*.26,Y+.013,.73),(x*.27,Y+.05,.48),(x*.27,Y+.008,.24),(x*.27,Y-.028,.113),(x*.27,Y-.095,.073)]
   rs=[(.17,.20),(.145,.18),(.112,.13),(.091,.104),(.103,.124),(.110,.133)]
  else:
   pts=[(x*.22,Y,.95),(x*.265,Y-.05,.68),(x*.275,Y-.11,.45),(x*.275,Y+.085,.27),(x*.28,Y+.065,.13),(x*.28,Y-.015,.070)]
   rs=[(.18,.23),(.166,.19),(.133,.133),(.095,.116),(.105,.129),(.111,.139)]
  q,r=refine(pts,rs,5);flesh.append(tube(typ+str(x),q,r,40,.008))
  paw=(x*.27 if typ=='front' else x*.28,Y-.097 if typ=='front' else Y-.025,.065)
  flesh.append(ell(typ+' wide plantigrade paw',paw,(.119,.160,.070),seg=40,rings=26))
  for k in range(5):flesh.append(ell('toe',(paw[0]+(k-2)*.047,paw[1]-.111+.015*abs(k-2),.045),(.027,.053,.034),seg=24,rings=16))
# Short low tail. No long canid brush.
q,r=refine([(0,.84,.88),(0,.96,.85),(0,1.015,.80),(0,1.045,.78)],[(.11,.112),(.09,.085),(.044,.043),(.009,.010)],6);flesh.append(tube('bear short tail',q,r,32,.006))
for x in [-1,1]:
 flesh.append(ell('masseter cheek',(x*.143,-1.19,.965),(.100,.145,.127),(0,0,x*.11),40,28))
 flesh.append(ell('heavy brow',(x*.15,-1.31,1.093),(.070,.085,.049),(0,x*.20,x*.15),40,26))
for x in [-1,1]:
 flesh.append(ell('integrated rounded pinna',(x*.177,-1.085,1.217),(.074,.055,.083),(.06,0,x*.18),40,26))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.0105;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Smooth continuous bear anatomy','SMOOTH');mod.factor=.72;mod.iterations=14;bpy.ops.object.modifier_apply(modifier=mod.name)
parts=[(body,0,'body')]
for x in [-1,1]:
 # Small rounded bear ears, inner concave impression and distinct fur edge.
 inner=ell('inner ear',(x*.177,-1.130,1.228),(.047,.015,.049),(.06,0,x*.18),28,18);parts.append((inner,1,'head'))
 v=Vector((x*.156,-1.31,1.075));normal=Vector((x*.64,-.76,.04)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.36,-normal,distance=.72);assert hit,x
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('dark orbital lid',loc+normal*.0018,(.032,.008,.017),rot,36,22),2,'head'))
 parts.append((ell('brown amber iris',loc+normal*.009,(.012,.004,.010),rot,24,16),3,'head'))
 parts.append((ell('round dark pupil',loc+normal*.014,(.006,.0028,.006),rot,20,12),2,'head'))
parts.append((ell('broad dark bear nose',(0,-1.551,.954),(.105,.040,.053),(0,0,0),48,28),2,'head'))
for x in [-1,1]:
 path=[]
 for xx,yy,zz in [(.019,-1.549,.895),(.063,-1.519,.886),(.101,-1.475,.885),(.122,-1.431,.891),(.143,-1.379,.902)]:
  v=Vector((x*xx,yy,zz));n=Vector((x*.73,-.66,-.05)).normalized();hit,loc,no,f=body.ray_cast(v+n*.29,-n,distance=.58)
  if hit:path.append(tuple(loc+no*.002))
 if len(path)>2:parts.append((tube('bear mouth crease',path,[(.005,.004) for _ in path],12),2,'head'))
 # Small dark claw tip silhouettes; integrated into visual body regions for rigging.
 for Y in [-.57,.57]:
  pawx=x*(.27 if Y<0 else .28);pawy=Y-(.097 if Y<0 else .025)
  for k in range(5):
   q=(pawx+(k-2)*.047,pawy-.164+.015*abs(k-2),.046)
   z=(q[0],q[1]-.032,.022)
   pp,rr=refine([q,(q[0],q[1]-.021,.037),z],[(.010,.011),(.007,.008),(.002,.002)],3)
   parts.append((tube('bear claw',pp,rr,10),1,'body'))
def uv_atlas(o,tile):
 act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.012);bpy.ops.object.mode_set(mode='OBJECT')
 col,row=tile%2,tile//2
 for loop in o.data.uv_layers.active.data:loop.uv.x=(col+.015+loop.uv.x*.97)/2;loop.uv.y=(row+.015+loop.uv.y*.97)/2
 o.data.materials.clear();o.data.materials.append(mat)
 for f in o.data.polygons:f.use_smooth=True
col=bpy.data.collections.new(aid+' original sculpt');scene.collection.children.link(col);all_lods=[]
for lod,ratio in [('MASTER',1),('HQ',.023),('R0',.0045),('R1',.00115)]:
 obs=[]
 for original,tile,region in parts:
  filament=original.name.startswith('bear claw')
  if filament and lod in ('R0','R1'):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod in ('R0','R1','HQ') and original.name.startswith('rounded bear ear'):
   mod=o.modifiers.new('Distance ear shape','DECIMATE');mod.ratio=.32 if lod=='HQ' else .13 if lod=='R0' else .052;bpy.ops.object.modifier_apply(modifier=mod.name)
  elif lod!='MASTER':
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=.15 if filament else .15 if original.name.startswith('inner ear') and lod=='HQ' else .05 if original.name.startswith('inner ear') and lod=='R0' else .018 if original.name.startswith('inner ear') else max(.0008,ratio if region in ('body','mane') else min(.85,ratio*5));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);all_lods.append(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/(title+'_working.blend')),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)
