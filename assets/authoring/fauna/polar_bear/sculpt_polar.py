"""OriginFall FAU-000009: original adult polar bear, realistic exterior sculpt and mobile LOD.
No gameplay or real-world animal harm instructions. Blender 4.3.2.
"""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000009';title='Polar_Bear';TAU=math.tau;scale=1.0
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(53009);N=1024;size=N//2
x,y=np.meshgrid(np.arange(size,dtype=np.float32)/size,np.arange(size,dtype=np.float32)/size)
rgb=np.ones((N,N,4),np.float32);norm=np.empty_like(rgb);norm[:]=(.5,.5,1,1)
# Brown bear dark brown guard hairs, warm facial highlights and nose pigment.
for idx,c in enumerate([(.66,.62,.48),(.34,.29,.23),(.025,.022,.018),(.55,.38,.19)]):
 yy,xx=divmod(idx,2);length=133 if idx==1 else 170
 hair=np.sin((x*length+.67*np.sin(y*TAU*7))*TAU)*(0.009 if idx!=1 else .025)+np.sin((x*length*1.41+.61*np.sin(y*TAU*11))*TAU)*.009
 broad=.015*np.sin(x*TAU*4+np.sin(y*TAU*5))+ .012*np.cos(y*TAU*8)
 data=np.clip(np.asarray(c)+hair[:,:,None]+broad[:,:,None]+rng.normal(0,.009,(size,size,1)),0,1)
 rgb[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=data
 dy,dx=np.gradient(hair);nn=np.stack([-dx*7,-dy*7,np.ones_like(dx)],axis=-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True);norm[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=nn*.5+.5
def img(name,ary,color='sRGB'):
 im=bpy.data.images.new(name,N,N,alpha=True);im.colorspace_settings.name=color;im.pixels.foreach_set(ary.reshape(-1));im.filepath_raw=str(out/(name+'.png'));im.file_format='PNG';im.save();im.pack();return im
albedo=img('polar_coat_atlas',rgb);normal=img('polar_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Polar natural ivory guard-hair atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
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
# Ursus maritimus: long streamlined body with no prominent grizzly hump,
# extended muscular neck, low narrow elongated skull, small rounded ears,
# very broad flattened feet and minute short tail. Adult visual at scale.
torsoP=[(0,-.98,.98),(0,-.80,1.00),(0,-.46,1.015),(0,-.12,1.04),(0,.25,1.03),(0,.58,1.00),(0,.88,.97),(0,1.08,.94)]
torsoR=[(.145,.175),(.26,.32),(.35,.36),(.38,.39),(.39,.38),(.38,.35),(.29,.28),(.12,.15)]
q,r=refine(torsoP,torsoR,6);flesh.append(tube('polar bear elongated trunk',q,r,64,.005))
q,r=refine([(0,-.68,1.02),(0,-.96,1.04),(0,-1.20,1.04),(0,-1.43,1.01),(0,-1.55,1.01)],[(.27,.34),(.252,.30),(.220,.25),(.177,.20),(.14,.16)],6);flesh.append(tube('polar bear extended low neck',q,r,56,.003))
headP=[(0,-1.43,1.015),(0,-1.55,1.045),(0,-1.67,1.045),(0,-1.79,1.010),(0,-1.91,.977),(0,-2.02,.974),(0,-2.07,.976)]
headR=[(.145,.16),(.180,.184),(.181,.167),(.149,.128),(.108,.091),(.081,.068),(.068,.062)]
q,r=refine(headP,headR,6);flesh.append(tube('polar bear long low skull',q,r,56,.003))
flesh.append(ell('narrow mandible',(0,-1.93,.938),(.083,.145,.049),(-.025,0,0),40,28))
for x in [-1,1]:
 flesh.append(ell('sloped polar shoulder',(x*.205,-.62,.91),(.173,.29,.31),(.12,0,x*.04),48,30))
 flesh.append(ell('broad polar hindquarter',(x*.235,.65,.83),(.195,.28,.31),(-.12,0,x*.04),48,30))
 for typ,Y in [('front',-.63),('hind',.68)]:
  if typ=='front':
   pts=[(x*.215,Y,1.06),(x*.258,Y+.03,.79),(x*.274,Y+.04,.53),(x*.28,Y-.02,.27),(x*.28,Y-.045,.12),(x*.28,Y-.105,.07)]
   rs=[(.164,.20),(.14,.171),(.115,.133),(.095,.111),(.112,.132),(.13,.16)]
  else:
   pts=[(x*.23,Y,1.03),(x*.267,Y-.065,.73),(x*.282,Y-.13,.50),(x*.292,Y+.065,.29),(x*.295,Y+.075,.13),(x*.295,Y-.005,.07)]
   rs=[(.18,.222),(.162,.184),(.125,.144),(.101,.108),(.11,.137),(.13,.163)]
  q,r=refine(pts,rs,5);flesh.append(tube(typ+str(x),q,r,40,.006))
  paw=(x*.28 if typ=='front' else x*.295,Y-.115 if typ=='front' else Y-.015,.065)
  flesh.append(ell(typ+' polar wide flat paw',paw,(.143,.187,.07),seg=40,rings=26))
  for k in range(5):flesh.append(ell('toe',(paw[0]+(k-2)*.051,paw[1]-.125+.015*abs(k-2),.047),(.028,.055,.033),seg=24,rings=16))
q,r=refine([(0,.99,.96),(0,1.09,.93),(0,1.16,.89),(0,1.18,.87)],[(.099,.101),(.076,.073),(.037,.040),(.006,.006)],5);flesh.append(tube('polar bear tiny tail',q,r,28,.005))
for x in [-1,1]:
 flesh.append(ell('narrow cheek',(x*.118,-1.66,.99),(.067,.13,.109),(0,0,x*.1),36,24))
 flesh.append(ell('polar brow',(x*.116,-1.786,1.083),(.043,.071,.029),(0,x*.14,x*.15),36,24))
 flesh.append(ell('small rounded polar pinna',(x*.135,-1.54,1.196),(.060,.047,.066),(.07,0,x*.14),36,24))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.0115;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Smooth polar anatomy','SMOOTH');mod.factor=.72;mod.iterations=13;bpy.ops.object.modifier_apply(modifier=mod.name)
parts=[(body,0,'body')]
for x in [-1,1]:
 inner=ell('inner ear',(x*.135,-1.579,1.198),(.036,.013,.040),(.07,0,x*.14),28,18);parts.append((inner,1,'head'))
 v=Vector((x*.126,-1.78,1.075));normal=Vector((x*.64,-.76,.04)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.36,-normal,distance=.72);assert hit,x
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('dark orbital lid',loc+normal*.0018,(.026,.007,.015),rot,34,20),2,'head'))
 parts.append((ell('dark amber iris',loc+normal*.008,(.0105,.004,.009),rot,24,16),3,'head'))
 parts.append((ell('round pupil',loc+normal*.012,(.005,.0028,.005),rot,20,12),2,'head'))
parts.append((ell('broad leather nose',(0,-2.073,.985),(.074,.041,.050),(0,0,0),44,26),2,'head'))
for x in [-1,1]:
 path=[]
 for xx,yy,zz in [(.014,-2.067,.931),(.045,-2.024,.920),(.074,-1.972,.918),(.095,-1.909,.927),(.111,-1.86,.944)]:
  v=Vector((x*xx,yy,zz));n=Vector((x*.73,-.66,-.05)).normalized();hit,loc,no,f=body.ray_cast(v+n*.29,-n,distance=.58)
  if hit:path.append(tuple(loc+no*.002))
 if len(path)>2:parts.append((tube('polar mouth crease',path,[(.0038,.003) for _ in path],12),2,'head'))
 for Y in [-.63,.68]:
  pawx=x*(.28 if Y<0 else .295);pawy=Y-(.115 if Y<0 else .015)
  for k in range(5):
   q=(pawx+(k-2)*.051,pawy-.175+.015*abs(k-2),.046);z=(q[0],q[1]-.028,.022)
   pp,rr=refine([q,(q[0],q[1]-.017,.034),z],[(.009,.010),(.006,.007),(.002,.002)],3)
   parts.append((tube('bear claw',pp,rr,10),1,'claw'))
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
 for v in mesh.data.vertices:
  if v.co.y<-.95:v.co.y=-.95+(v.co.y+.95)*.86
  v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);all_lods.append(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/(title+'_working.blend')),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)
