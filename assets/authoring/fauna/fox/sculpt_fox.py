"""OriginFall FAU-000007: original adult male fox, realistic exterior sculpt and mobile LOD.
No gameplay or real-world animal harm instructions. Blender 4.3.2.
"""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000007';title='Red_Fox';TAU=math.tau;scale=.44
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(53007);N=1024;size=N//2
x,y=np.meshgrid(np.arange(size,dtype=np.float32)/size,np.arange(size,dtype=np.float32)/size)
rgb=np.ones((N,N,4),np.float32);norm=np.empty_like(rgb);norm[:]=(.5,.5,1,1)
# Fox gray guard hairs, dark saddle, nose pigment and cream undercoat.
for idx,c in enumerate([(.53,.20,.058),(.10,.075,.061),(.029,.023,.020),(.78,.73,.62)]):
 yy,xx=divmod(idx,2);length=133 if idx==1 else 170
 hair=np.sin((x*length+.67*np.sin(y*TAU*7))*TAU)*(0.009 if idx!=1 else .025)+np.sin((x*length*1.41+.61*np.sin(y*TAU*11))*TAU)*.009
 broad=.015*np.sin(x*TAU*4+np.sin(y*TAU*5))+ .012*np.cos(y*TAU*8)
 data=np.clip(np.asarray(c)+hair[:,:,None]+broad[:,:,None]+rng.normal(0,.009,(size,size,1)),0,1)
 rgb[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=data
 dy,dx=np.gradient(hair);nn=np.stack([-dx*7,-dy*7,np.ones_like(dx)],axis=-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True);norm[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=nn*.5+.5
def img(name,ary,color='sRGB'):
 im=bpy.data.images.new(name,N,N,alpha=True);im.colorspace_settings.name=color;im.pixels.foreach_set(ary.reshape(-1));im.filepath_raw=str(out/(name+'.png'));im.file_format='PNG';im.save();im.pack();return im
albedo=img('fox_coat_atlas',rgb);normal=img('fox_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Fox natural coat mane muzzle atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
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
# Original adult red fox: slight thorax, long narrow pointed head, large ears,
# slim springy legs and extraordinarily full tapered brush tail.
torsoP=[(0,-.82,.75),(0,-.66,.78),(0,-.44,.79),(0,-.12,.77),(0,.17,.77),(0,.42,.79),(0,.62,.77),(0,.80,.74)]
torsoR=[(.082,.11),(.156,.226),(.180,.25),(.154,.209),(.124,.166),(.167,.202),(.139,.18),(.068,.081)]
q,r=refine(torsoP,torsoR,6);flesh.append(tube('fox lean ribcage and tucked waist',q,r,56,.004))
q,r=refine([(0,-.45,.81),(0,-.65,.87),(0,-.84,.98),(0,-.96,1.04)],[(.159,.211),(.154,.195),(.133,.152),(.091,.105)],6);flesh.append(tube('narrow fox neck',q,r,48,.008))
headP=[(0,-.86,1.03),(0,-.98,1.075),(0,-1.08,1.080),(0,-1.18,1.038),(0,-1.28,1.013),(0,-1.38,.997),(0,-1.445,.998)]
headR=[(.086,.105),(.143,.125),(.137,.116),(.111,.095),(.076,.062),(.053,.043),(.038,.033)]
q,r=refine(headP,headR,6);flesh.append(tube('fox tapered pointed skull',q,r,48,.003))
flesh.append(ell('slender mandible',(0,-1.32,.958),(.055,.125,.036),(.04,0,0)))
for x in [-1,1]:
 flesh.append(ell('small scapula',(x*.112,-.52,.73),(.084,.155,.211),(.15,0,x*.05),40,24))
 flesh.append(ell('compact hind thigh',(x*.117,.51,.70),(.082,.154,.160),(-.23,0,x*.05),40,24))
 for typ,Y in [('front',-.51),('hind',.51)]:
  if typ=='front':
   pts=[(x*.108,Y,.82),(x*.135,Y+.018,.57),(x*.137,Y+.012,.40),(x*.138,Y-.015,.19),(x*.138,Y-.012,.080),(x*.138,Y-.068,.038)]
   rs=[(.080,.107),(.058,.072),(.038,.046),(.023,.030),(.027,.031),(.048,.060)]
  else:
   pts=[(x*.108,Y,.78),(x*.136,Y-.078,.56),(x*.146,Y-.12,.415),(x*.14,Y+.079,.25),(x*.14,Y+.090,.12),(x*.14,Y+.008,.042)]
   rs=[(.092,.112),(.080,.095),(.044,.058),(.025,.034),(.024,.030),(.046,.059)]
  q,r=refine(pts,rs,4);flesh.append(tube(typ+str(x),q,r,28,.01))
  paw=(x*.138,Y-.071 if typ=='front' else Y+.008,.044);flesh.append(ell(typ+' paw',paw,(.048,.073,.039),seg=30,rings=18))
  for k in range(4):flesh.append(ell('toe',(paw[0]+(k-1.5)*.021,paw[1]-.043,.030),(.015,.030,.024),seg=18,rings=10))
# Long full fox brush, not wolf's taper-only tail. Downward arc and raised tip.
tailP=[(0,.75,.75),(0,.91,.68),(.015,1.11,.58),(.04,1.31,.44),(.092,1.51,.35),(.18,1.69,.36),(.29,1.86,.44),(.38,1.98,.48)]
tailR=[(.074,.075),(.113,.108),(.149,.143),(.166,.157),(.160,.139),(.133,.112),(.066,.060),(.014,.015)]
q,r=refine(tailP,tailR,6);flesh.append(tube('full fox brush tail',q,r,48,.021))
# Directional cheek fur tufts incorporated in the same remeshed exterior shell.
for x in [-1,1]:
 for k in range(4):
  f=k/3;z=1.09-.041*k;y=-.99+.07*f
  q,r=refine([(x*.085,y,z),(x*.155,y+.042,z-.035),(x*.173,y+.12,z-.08)],[(.035,.039),(.025,.026),(.003,.003)],4);flesh.append(tube('fox cheek ruff',q,r,12,.013))
 flesh.append(ell('brow',(x*.109,-1.133,1.104),(.037,.054,.022),(.0,x*.10,x*.21),32,20))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.0068;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Smooth continuous fox anatomy','SMOOTH');mod.factor=.77;mod.iterations=10;bpy.ops.object.modifier_apply(modifier=mod.name)
parts=[(body,0,'body')]
def triang_ear(x):
 # Tall wide fox pinnae taper inward with rounded organic edge.
 points=[(x*.113,-1.001,1.12),(x*.129,-.997,1.20),(x*.157,-.985,1.29),(x*.182,-.976,1.39),(x*.186,-.975,1.425)]
 rs=[(.090,.037),(.075,.030),(.053,.022),(.025,.012),(.004,.004)]
 q,r=refine(points,rs,3);return tube('upright triangular ear',q,r,16,.011)
for x in [-1,1]:
 parts.append((triang_ear(x),0,'head'))
 q=[(x*.077,-1.035,1.167),(x*.163,-1.031,1.166),(x*.199,-1.005,1.217),(x*.180,-.993,1.388),(x*.144,-1.008,1.315),(x*.103,-1.029,1.235)]
 c=(sum(v[0] for v in q)/len(q),sum(v[1] for v in q)/len(q)-.007,sum(v[2] for v in q)/len(q))
 me=bpy.data.meshes.new('inner ear');me.from_pydata(q+[c],[],[(j,(j+1)%len(q),len(q)) for j in range(len(q))]);o=bpy.data.objects.new('inner ear',me);scene.collection.objects.link(o);parts.append((o,1,'head'))
 v=Vector((x*.106,-1.146,1.074));normal=Vector((x*.63,-.76,.03)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.29,-normal,distance=.58);assert hit,x
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('dark orbital lid',loc+normal*.0018,(.028,.007,.013),rot,32,20),2,'head'))
 parts.append((ell('amber iris',loc+normal*.008,(.010,.0035,.011),rot,24,16),3,'head'))
 parts.append((ell('vertical fox pupil',loc+normal*.012,(.003,.002,.008),rot,20,12),2,'head'))
parts.append((ell('dark leather nose',(0,-1.453,1.005),(.041,.027,.030),(0,0,0),36,22),2,'head'))
for x in [-1,1]:
 path=[]
 for xx,yy,zz in [(.008,-1.445,.969),(.030,-1.409,.961),(.052,-1.349,.953),(.069,-1.280,.956),(.085,-1.211,.976)]:
  v=Vector((x*xx,yy,zz));n=Vector((x*.70,-.70,-.05)).normalized();hit,loc,no,f=body.ray_cast(v+n*.20,-n,distance=.40)
  if hit:path.append(tuple(loc+no*.0018))
 if len(path)>2:parts.append((tube('fox lip',path,[(.003,.0028) for _ in path],9),2,'head'))
 for j in range(4):
  v=Vector((x*.044,-1.39+j*.023,.992-j*.006));n=Vector((x*.74,-.67,0)).normalized();hit,loc,no,f=body.ray_cast(v+n*.19,-n,distance=.38)
  if hit:
   p=loc+no*.002;u=Vector((x*.048,-.030,-.006-j*.005));q,r=refine([tuple(p),tuple(p+u*.50),tuple(p+u)],[(.0011,.0011),(.00055,.00055),(.00019,.00019)],3);parts.append((tube('whisker filament',q,r,5),3,'head'))

def uv_atlas(o,tile):
 act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.012);bpy.ops.object.mode_set(mode='OBJECT')
 col,row=tile%2,tile//2
 for loop in o.data.uv_layers.active.data:loop.uv.x=(col+.015+loop.uv.x*.97)/2;loop.uv.y=(row+.015+loop.uv.y*.97)/2
 o.data.materials.clear();o.data.materials.append(mat)
 for f in o.data.polygons:f.use_smooth=True
col=bpy.data.collections.new(aid+' original sculpt');scene.collection.children.link(col);all_lods=[]
for lod,ratio in [('MASTER',1),('HQ',.018),('R0',.0033),('R1',.00085)]:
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
