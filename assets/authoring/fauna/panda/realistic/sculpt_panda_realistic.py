"""Original FAU-000010 adult giant panda. Geometry authored for broad, compact mountain bamboo-forest species. Blender exterior-only art."""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000010';title='Giant_Panda';TAU=math.tau;scale=.85
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(53010);N=1024;size=N//2
x,y=np.meshgrid(np.arange(size,dtype=np.float32)/size,np.arange(size,dtype=np.float32)/size)
rgb=np.ones((N,N,4),np.float32);norm=np.empty_like(rgb);norm[:]=(.5,.5,1,1)
# Brown bear dark brown guard hairs, warm facial highlights and nose pigment.
for idx,c in enumerate([(.76,.71,.60),(.046,.039,.032),(.014,.012,.011),(.32,.18,.055)]):
 yy,xx=divmod(idx,2);length=133 if idx==1 else 170
 hair=np.sin((x*length+.67*np.sin(y*TAU*7))*TAU)*(0.009 if idx!=1 else .025)+np.sin((x*length*1.41+.61*np.sin(y*TAU*11))*TAU)*.009
 broad=.015*np.sin(x*TAU*4+np.sin(y*TAU*5))+ .012*np.cos(y*TAU*8)
 data=np.clip(np.asarray(c)+hair[:,:,None]+broad[:,:,None]+rng.normal(0,.014,(size,size,1)),0,1)
 rgb[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=data
 dy,dx=np.gradient(hair);nn=np.stack([-dx*7,-dy*7,np.ones_like(dx)],axis=-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True);norm[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=nn*.5+.5
def img(name,ary,color='sRGB'):
 im=bpy.data.images.new(name,N,N,alpha=True);im.colorspace_settings.name=color;im.pixels.foreach_set(ary.reshape(-1));im.filepath_raw=str(out/(name+'.png'));im.file_format='PNG';im.save();im.pack();return im
albedo=img('panda_coat_atlas',rgb);normal=img('panda_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Panda natural coat atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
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
# Broad drooping rump, round chest, compact deep neck and round broad cheek skull.
q,r=refine([(0,-.67,.82),(0,-.50,.89),(0,-.25,.92),(0,.03,.91),(0,.27,.89),(0,.49,.85),(0,.72,.80),(0,.86,.76)],[(.14,.17),(.31,.33),(.40,.385),(.425,.40),(.435,.405),(.41,.395),(.29,.30),(.08,.115)],6);flesh.append(tube('panda deep bellied compact torso',q,r,64,.004))
q,r=refine([(0,-.41,.90),(0,-.63,.90),(0,-.79,.93)],[(.32,.34),(.285,.30),(.23,.235)],6);flesh.append(tube('panda short thick neck',q,r,56,.003))
# Genuine spherical skull, cheek bulges and short blunt muzzle not a bear elongation.
flesh.append(ell('panda round wide cranium',(0,-.79,.975),(.283,.253,.245),seg=64,rings=40))
for sx in [-1,1]:
 flesh.append(ell('panda broad cheek',(sx*.165,-.856,.913),(.108,.113,.129),seg=48,rings=28))
flesh.append(ell('panda blunt upper muzzle',(0,-1.026,.879),(.119,.126,.087),seg=48,rings=28))
flesh.append(ell('panda rounded jaw',(0,-1.004,.819),(.110,.119,.061),seg=40,rings=26))
for sx in [-1,1]:
 flesh.append(ell('panda shoulder mantle',(sx*.25,-.37,.76),(.225,.29,.33),(.08,0,sx*.02)))
 flesh.append(ell('panda bulky hind thigh',(sx*.245,.45,.72),(.226,.30,.28),(-.15,0,sx*.03)))
 for typ,Y in [('front',-.42),('hind',.50)]:
  if typ=='front':
   X=sx*.283;pts=[(sx*.246,Y,.91),(X,Y+.04,.64),(sx*.304,Y+.065,.38),(sx*.307,Y+.02,.20),(sx*.307,Y-.045,.09),(sx*.307,Y-.085,.06)]
   rs=[(.202,.218),(.183,.18),(.155,.154),(.123,.141),(.12,.141),(.135,.145)]
  else:
   X=sx*.320;pts=[(sx*.261,Y,.82),(sx*.304,Y-.10,.58),(X,Y-.13,.36),(X,Y+.055,.20),(X,Y+.045,.10),(X,Y-.035,.06)]
   rs=[(.218,.245),(.205,.205),(.161,.165),(.122,.134),(.136,.154),(.14,.157)]
  q,r=refine(pts,rs,5);flesh.append(tube('panda '+typ+str(sx),q,r,40,.003))
  paw=(sx*.307 if typ=='front' else sx*.32,Y-.10 if typ=='front' else Y-.035,.073)
  flesh.append(ell('panda broad planted paw',paw,(.147,.155,.075),seg=40,rings=26))
  for k in range(5):flesh.append(ell('panda digit',(paw[0]+(k-2)*.050,paw[1]-.112+.014*abs(k-2),.049),(.031,.044,.033),seg=24,rings=16))
q,r=refine([(0,.774,.81),(0,.858,.78),(0,.93,.73),(0,.948,.70)],[(.097,.096),(.078,.071),(.026,.029),(.005,.005)],5);flesh.append(tube('panda tiny tail',q,r,28,.002))
for sx in [-1,1]:
 flesh.append(ell('panda black rounded pinna',(sx*.239,-.742,1.215),(.083,.053,.087),(.11,0,sx*.18),48,32))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.0095;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Smooth panda anatomy','SMOOTH');mod.factor=.68;mod.iterations=6;bpy.ops.object.modifier_apply(modifier=mod.name)
parts=[(body,0,'body')]
for sx in [-1,1]:
 inner=ell('panda inner ear',(sx*.239,-.799,1.215),(.049,.010,.053),(.11,0,sx*.18),32,20);parts.append((inner,1,'head'))
 v=Vector((sx*.143,-.99,1.01));normal=Vector((sx*.46,-.886,.04)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.30,-normal,distance=.60);assert hit,sx
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('panda dark orbital lid',loc+normal*.0016,(.023,.005,.014),rot,34,20),2,'head'))
 parts.append((ell('panda dark amber iris',loc+normal*.006,(.0085,.003,.008),rot,24,16),3,'head'))
 parts.append((ell('panda pupil',loc+normal*.0065,(.005,.003,.005),rot,20,12),2,'head'))
parts.append((ell('panda broad triangular leather nose',(0,-1.125,.907),(.063,.026,.031),(0,0,0),44,26),2,'head'))
for sx in [-1,1]:
 path=[]
 for xx,yy,zz in [(.012,-1.083,.843),(.036,-1.077,.826),(.065,-1.064,.820),(.092,-1.057,.829),(.109,-1.033,.833)]:
  v=Vector((sx*xx,yy,zz));nr=Vector((sx*.55,-.84,-.06)).normalized();hit,loc,no,f=body.ray_cast(v+nr*.24,-nr,distance=.48)
  if hit:path.append(tuple(loc+no*.0015))
 if len(path)>2:parts.append((tube('panda mouth crease',path,[(.003,.003) for _ in path],12),2,'head'))
 for Y in [-.42,.50]:
  pawx=sx*(.307 if Y<0 else .32);pawy=Y-(.10 if Y<0 else .035)
  for k in range(5):
   q=(pawx+(k-2)*.05,pawy-.148+.014*abs(k-2),.043);z=(q[0],q[1]-.027,.021)
   pp,rr=refine([q,(q[0],q[1]-.017,.034),z],[(.008,.009),(.006,.007),(.002,.002)],3)
   parts.append((tube('panda claw',pp,rr,10),1,'claw'))
def uv_atlas(o,tile):
 act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.012);bpy.ops.object.mode_set(mode='OBJECT')
 col,row=tile%2,tile//2
 for loop in o.data.uv_layers.active.data:loop.uv.x=(col+.015+loop.uv.x*.97)/2;loop.uv.y=(row+.015+loop.uv.y*.97)/2
 o.data.materials.clear();o.data.materials.append(mat)
 for f in o.data.polygons:f.use_smooth=True
col=bpy.data.collections.new(aid+' original sculpt');scene.collection.children.link(col)
for lod,ratio in [('MASTER',1),('HQ',.022),('R0',.0043),('R1',.00115)]:
 obs=[]
 for original,tile,region in parts:
  claw=original.name.startswith('panda claw')
  if claw and lod in ('R0','R1'):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod!='MASTER':
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=.15 if claw else .15 if original.name.startswith('panda inner ear') and lod=='HQ' else .05 if original.name.startswith('panda inner ear') and lod=='R0' else .018 if original.name.startswith('panda inner ear') else max(.0008,ratio if region=='body' else min(.85,ratio*5));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Giant_Panda_working.blend'),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)

