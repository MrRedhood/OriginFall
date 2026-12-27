"""Independent adult FAU-000013 baboon, adult olive baboon with long muzzle and raised curved tail. Original geometry from Old World monkey anatomy and a pronograde quadrupedal stance."""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000013';title='Baboon';TAU=math.tau;scale=1.0
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(53013);N=1024;size=N//2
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
albedo=img('baboon_coat_atlas',rgb);normal=img('baboon_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Baboon natural coat atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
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
# Adult olive baboon: narrow quadruped trunk, pronounced nape mantle, tall lanky forelimbs.
q,r=refine([(0,.43,.60),(0,.25,.63),(0,.02,.65),(0,-.22,.68),(0,-.39,.70)],[(.09,.10),(.154,.17),(.173,.19),(.184,.177),(.095,.12)],7);flesh.append(tube('narrow baboon trunk',q,r,64,.006))
q,r=refine([(0,-.22,.73),(0,-.40,.79),(0,-.53,.84)],[(.158,.14),(.14,.135),(.105,.11)],6);flesh.append(tube('baboon nape mantle',q,r,48,.009))
flesh.append(ell('baboon sagittal low crown',(0,-.52,.88),(.123,.135,.134),(.10,0,0),seg=64,rings=36))
# Pronounced elongated dog-like muzzle; robust tapered nasal bridge along the forward face.
q,r=refine([(0,-.56,.856),(0,-.66,.825),(0,-.77,.788),(0,-.855,.766),(0,-.887,.758)],[(.105,.105),(.100,.077),(.080,.056),(.065,.044),(.040,.022)],6);flesh.append(tube('elongated muzzle',q,r,48,.003))
flesh.append(ell('long lower mandible',(0,-.72,.734),(.084,.159,.055),(.20,0,0),seg=48,rings=32))
flesh.append(ell('dark nasal tip',(0,-.885,.761),(.063,.035,.031),(.12,0,0),seg=44,rings=28))
for sx in [-1,1]:
 flesh.append(ell('angular baboon cheek pouch',(sx*.092,-.59,.79),(.059,.102,.092),(.12,0,sx*.13),seg=48,rings=30))
 flesh.append(ell('brow ridge',(sx*.047,-.635,.905),(.052,.036,.020),(0,sx*.12,sx*.1),seg=40,rings=24))
 flesh.append(ell('small rounded ear',(sx*.124,-.49,.86),(.039,.026,.047),(0,0,sx*.34),seg=40,rings=28))
 flesh.append(ell('slender shoulder',(sx*.143,-.255,.66),(.085,.105,.128),(.12,0,sx*.07),seg=48,rings=30))
 pts=[(sx*.146,-.26,.69),(sx*.170,-.225,.52),(sx*.170,-.23,.40),(sx*.169,-.34,.24),(sx*.171,-.38,.112),(sx*.171,-.37,.067)]
 rs=[(.077,.088),(.069,.074),(.050,.058),(.044,.047),(.030,.042),(.043,.053)]
 q,r=refine(pts,rs,6);flesh.append(tube('straight baboon front leg',q,r,40,.005))
 flesh.append(ell('baboon hand palm',(sx*.171,-.39,.057),(.053,.075,.043),(-.12,0,0),seg=40,rings=24))
 for k in range(4):
  xx=sx*.171+(k-1.5)*.024;yy=-.445+.009*abs(k-1.5)
  q,r=refine([(xx,yy,.047),(xx,yy-.039,.029),(xx,yy-.045,.022)],[(.014,.015),(.012,.014),(.008,.008)],5);flesh.append(tube('baboon extended finger',q,r,20,.003))
 flesh.append(ell('baboon inner thumb',(sx*.116,-.40,.032),(.022,.036,.025),(.13,0,-sx*.3),seg=28,rings=20))
 flesh.append(ell('hind upper thigh',(sx*.113,.27,.57),(.095,.128,.151),(-.20,0,sx*.08),seg=48,rings=30))
 pts=[(sx*.116,.28,.65),(sx*.139,.14,.45),(sx*.154,.135,.35),(sx*.157,.34,.20),(sx*.156,.38,.08),(sx*.158,.30,.045)]
 rs=[(.10,.119),(.084,.093),(.056,.060),(.042,.051),(.032,.042),(.046,.071)]
 q,r=refine(pts,rs,6);flesh.append(tube('bent baboon rear leg',q,r,40,.006))
 flesh.append(ell('baboon rear foot',(sx*.157,.288,.038),(.053,.091,.034),seg=40,rings=24))
 for k in range(4):flesh.append(ell('baboon rear toe',(sx*.158+(k-1.0)*.022,.214+.009*abs(k-1),.022),(.013,.035,.017),seg=22,rings=16))
 flesh.append(ell('baboon grasping toe',(sx*.105,.226,.029),(.023,.048,.023),(.03,0,sx*.3),seg=28,rings=18))
 # Naturally discrete dark pink-brown bare ischial callosity, not exaggerated.
 flesh.append(ell('ischial callosity',(sx*.083,.43,.575),(.065,.05,.082),(-.10,0,0),seg=44,rings=28))
# Baboon tail carried in a characteristic angular raised arch curling down.
pts=[(0,.34,.65),(0,.48,.75),(0,.56,.89),(0,.63,.98),(0,.72,.91),(0,.78,.76),(0,.83,.59),(0,.88,.43),(0,.96,.32)]
rs=[(.059,.059),(.054,.054),(.045,.045),(.039,.039),(.034,.034),(.029,.029),(.025,.025),(.020,.020),(.011,.011)]
q,r=refine(pts,rs,6);flesh.append(tube('characteristic arched baboon tail',q,r,36,.005))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.0068;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Smooth baboon anatomy','SMOOTH');mod.factor=.56;mod.iterations=6;bpy.ops.object.modifier_apply(modifier=mod.name)
parts=[(body,0,'body')]
for sx in [-1,1]:
 parts.append((ell('baboon ear hollow',(sx*.139,-.512,.86),(.024,.012,.031),(0,0,sx*.33),32,20),1,'head'))
 v=Vector((sx*.052,-.644,.875));normal=Vector((sx*.3,-.95,.02)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.20,-normal,distance=.40);assert hit,sx
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('baboon orbital lid',loc+normal*.0015,(.020,.006,.011),rot,28,18),2,'head'))
 parts.append((ell('amber brown iris',loc+normal*.006,(.0078,.003,.0078),rot,24,16),3,'head'))
 parts.append((ell('black pupil',loc+normal*.009,(.0035,.002,.0035),rot,20,12),2,'head'))
 v=Vector((sx*.034,-.911,.759));nr=Vector((sx*.25,-.95,-.10)).normalized();hit,loc,no,f=body.ray_cast(v+nr*.14,-nr,distance=.28);assert hit
 parts.append((ell('baboon nostril',loc+nr*.001,(.014,.005,.008),Vector((0,1,0)).rotation_difference(nr).to_euler(),28,18),2,'head'))
# Bilateral long mouth line follows the muzzle and jaw surface, including lip corners.
for sx in [-1,1]:
 path=[]
 for xx,yy,zz in [(0,-.908,.728),(.030,-.895,.727),(.056,-.862,.723),(.076,-.812,.719),(.080,-.750,.719),(.086,-.702,.721)]:
  v=Vector((sx*xx,yy,zz));nr=Vector((sx*.73,-.60,-.11)).normalized();hit,loc,no,f=body.ray_cast(v+nr*.15,-nr,distance=.30)
  if hit:path.append(tuple(loc+no*.0014))
 if len(path)>2:parts.append((tube('baboon lip crease',path,[(.0025,.0024) for _ in path],12),2,'head'))
def uv_atlas(o,tile):
 act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.012);bpy.ops.object.mode_set(mode='OBJECT')
 col,row=tile%2,tile//2
 for loop in o.data.uv_layers.active.data:loop.uv.x=(col+.015+loop.uv.x*.97)/2;loop.uv.y=(row+.015+loop.uv.y*.97)/2
 o.data.materials.clear();o.data.materials.append(mat)
 for f in o.data.polygons:f.use_smooth=True
col=bpy.data.collections.new(aid+' original sculpt');scene.collection.children.link(col)
for lod,ratio in [('MASTER',1),('HQ',.028),('R0',.0059),('R1',.00145)]:
 obs=[]
 for original,tile,region in parts:
  claw=original.name.startswith('baboon claw')
  if claw and lod in ('R0','R1'):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod!='MASTER':
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=.15 if claw else .15 if original.name.startswith('baboon inner ear') and lod=='HQ' else .05 if original.name.startswith('baboon inner ear') and lod=='R0' else .018 if original.name.startswith('baboon inner ear') else max(.0008,ratio if region=='body' else min(.85,ratio*5));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Baboon_working.blend'),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)

