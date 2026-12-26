"""Original anatomically keyed elephant Blender sculpt and Android LOD source.
Usage blender -b --factory-startup --python sculpt_elephant.py -- OUTPUT [african|asian]
No external copyrighted assets. Geometry is visual, not simulation.
"""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
species=sys.argv[sys.argv.index('--')+2] if len(sys.argv)>sys.argv.index('--')+2 else 'african'
asian=species=='asian';aid='FAU-000002' if asian else 'FAU-000001';title='Asian_Elephant' if asian else 'African_Elephant';scale=.87 if asian else 1.0;TAU=math.tau
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(8902 if asian else 8901);N=1024;size=N//2
x,y=np.meshgrid(np.arange(size,dtype=np.float32)/size,np.arange(size,dtype=np.float32)/size)
def voronoi(x,y,count):
 xx=x*count;yy=y*count;ix=np.floor(xx);iy=np.floor(yy);f1=np.full(xx.shape,1e3);f2=f1.copy()
 for dy in [-1,0,1]:
  for dx in [-1,0,1]:
   a=ix+dx;b=iy+dy;rx=(np.sin(a*127.1+b*311.7)*43758.5453)%1;ry=(np.sin(a*269.5+b*183.3)*43758.5453)%1
   q=(a+rx-xx)**2+(b+ry-yy)**2;f2=np.minimum(f2,np.maximum(f1,q));f1=np.minimum(f1,q)
 return np.sqrt(f2)-np.sqrt(f1)
dist=voronoi(x+.005*np.sin(y*TAU*13),y+.005*np.cos(x*TAU*11),76);crease=np.exp(-dist*20)
broad=.023*np.sin(x*TAU*3+.9*np.sin(y*TAU*4))+.016*np.cos(y*TAU*6)
c=(.144,.133,.121) if asian else (.18,.163,.145)
skin=np.stack([c[0]+broad,c[1]+broad,c[2]+broad],axis=2)-crease[:,:,None]*.044
skin-=.015*np.exp(-abs(np.sin((y+.014*np.sin(x*TAU*14))*TAU*53))*11)[:,:,None];skin+=rng.normal(0,.008,(size,size,1))
rgb=np.ones((N,N,4),np.float32);rgb[:size,:size,:3]=np.clip(skin,0,1)
height=.035*(1-crease)+.003*rng.normal(size=(size,size));dy,dx=np.gradient(height);nn=np.stack([-dx*6,-dy*6,np.ones_like(dx)],axis=-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True)
norm=np.empty_like(rgb);norm[:]=(.5,.5,1,1);norm[:size,:size,:3]=nn*.5+.5
for (row,col),c in [((0,1),(.83,.79,.62)),((1,0),(.09,.06,.045)),((1,1),(.40,.36,.31))]:
 rgb[row*size:(row+1)*size,col*size:(col+1)*size,:3]=np.clip(np.asarray(c)+rng.normal(0,.012,(size,size,1)),0,1)
def img(name,ary,color='sRGB'):
 im=bpy.data.images.new(name,N,N,alpha=True);im.colorspace_settings.name=color;im.pixels.foreach_set(ary.reshape(-1));im.filepath_raw=str(out/(name+'.png'));im.file_format='PNG';im.save();im.pack();return im
albedo=img('elephant_skin_atlas',rgb);normal=img('elephant_normal_atlas',norm,'Non-Color')
mat=bpy.data.materials.new(title+' skin ivory eye nail atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.80
tex=nodes.new('ShaderNodeTexImage');tex.image=albedo;links.new(tex.outputs['Color'],p.inputs['Base Color']);texn=nodes.new('ShaderNodeTexImage');texn.image=normal;nm=nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.72;links.new(texn.outputs['Color'],nm.inputs['Color']);links.new(nm.outputs['Normal'],p.inputs['Normal'])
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
torsoP=[(0,-1.85,2.51),(0,-1.53,2.51),(0,-1.04,2.43),(0,-.46,2.35),(0,.21,2.27),(0,.91,2.23),(0,1.49,2.18),(0,1.94,2.18),(0,2.18,2.22)]
torsoR=[(.39,.50),(.67,.83),(.94,1.14),(.96,1.08),(.99,1.01),(.91,.96),(.78,.90),(.55,.68),(.13,.20)]
if asian:
 torsoP=[(0,-1.85,2.52),(0,-1.53,2.53),(0,-1.04,2.45),(0,-.46,2.43),(0,.21,2.39),(0,.91,2.30),(0,1.49,2.14),(0,1.94,2.07),(0,2.18,2.12)]
 torsoR=[(.39,.50),(.64,.75),(.86,.96),(.90,1.13),(.94,1.11),(.86,.92),(.73,.84),(.50,.62),(.12,.18)]
flesh.append(tube('continuous torso',torsoP,torsoR,72,.008));flesh.append(ell('neck',(0,-1.62,2.63),(.71,.70,.80),(.14,0,0)));flesh.append(ell('cranium',(0,-2.04,2.84 if asian else 2.78),(.56 if asian else .59,.67,.66),(.07,0,0)));flesh.append(ell('lower jaw',(0,-2.31,2.23),(.43,.48,.34),(-.18,0,0)))
for sign in [-1,1]:
 flesh.append(ell('temporal brow',(sign*.45,-2.39,2.93),(.12,.23,.09),(0,sign*.12,0),32,20))
 if asian:flesh.append(ell('paired temporal dome',(sign*.25,-2.04,3.13),(.29,.42,.44),(.04,0,sign*.08),40,28))
for side,sgn in [('L',1),('R',-1)]:
 for key,yy,xx in [('front',-.94,.63),('hind',1.36,.56)]:
  x=sgn*xx
  if key=='front':
   points=[(x*.74,yy,2.43),(x,yy-.03,1.97),(x,yy+.06,1.51),(x,yy+.03,1.04),(x,yy-.03,.67),(x,yy-.08,.25),(x,yy-.10,.014)]
   rad=[(.27,.30),(.34,.38),(.28,.29),(.235,.255),(.225,.245),(.245,.28),(.26,.29)]
  else:
   points=[(x*.68,yy,2.36),(x,yy-.02,1.95),(x,yy-.20,1.49),(x,yy+.12,1.05),(x,yy+.22,.65),(x,yy+.18,.26),(x,yy+.16,.014)]
   rad=[(.30,.36),(.36,.40),(.29,.30),(.23,.24),(.21,.22),(.235,.26),(.26,.28)]
  flesh.append(tube(key+side,points,rad,32,.025))
trunkpts=[(0,-2.47,2.88),(0,-2.73,2.63),(0,-2.84,2.30),(0,-2.85,1.96),(0,-2.84,1.61),(0,-2.86,1.28),(0,-2.96,.95),(0,-3.11,.74),(0,-3.36,.70),(0,-3.48,.85)]
trunkrad=[(.31,.34),(.27,.29),(.23,.245),(.20,.205),(.175,.18),(.15,.15),(.133,.14),(.116,.122),(.10,.11),(.09,.10)]
tp,tr=refine(trunkpts,trunkrad,5);flesh.append(tube('trunk',tp,tr,40,.025));tailpts=[(0,1.99,2.62),(0,2.17,2.32),(.04,2.29,1.94),(.10,2.35,1.56),(.15,2.40,1.25)]
tt,rr=refine(tailpts,[(.13,.13),(.095,.09),(.065,.06),(.044,.045),(.055,.057)],4);flesh.append(tube('tail',tt,rr,20,.02))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.024;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Sculpt polish','SMOOTH');mod.factor=.78;mod.iterations=32 if asian else 24;bpy.ops.object.modifier_apply(modifier=mod.name)
body.data.update();normals=[v.normal.copy() for v in body.data.vertices]
for vertex,normalvec in zip(body.data.vertices,normals):
 x,y,z=vertex.co;ax=abs(x)
 trunk=max(0,min(1,(-y-2.37)/.32))*max(0,min(1,(2.62-z)/.42))
 shoulder=math.exp(-((y+1.04)/.47)**2)*max(0,min(1,(ax-.48)/.25))*max(0,min(1,(2.5-z)/.65));hip=math.exp(-((y-1.25)/.45)**2)*max(0,min(1,(ax-.42)/.30))*max(0,min(1,(2.4-z)/.50));ankle=math.exp(-((z-.82)/.32)**2)*max(0,min(1,(ax-.25)/.18));brow=math.exp(-((z-2.88)/.18)**2-((y+2.41)/.20)**2)
 thick=-.016*trunk*math.exp(-((math.sin(43*z+7*y+.45*math.sin(x*21)))/.29)**2)-.012*(shoulder+hip)*math.exp(-((math.sin(26*z+8*y+math.sin(y*12)))/.30)**2)-.009*ankle*math.exp(-((math.sin(36*z+2*y))/.28)**2)-.007*brow*math.exp(-((math.sin(41*z+8*y))/.25)**2)
 vertex.co+=normalvec*thick
body.data.update()
def ear(sgn):
 mid=Vector((sgn*.43,-1.93,2.68))
 base=[(.05,-.03,.57),(.36,.10,.81),(.73,.22,.72),(1.15,.25,.34),(1.47,.20,-.04),(1.29,.08,-.46),(.92,-.03,-.84),(.54,-.08,-1.02),(.22,-.12,-.72),(.035,-.12,-.30)]
 if asian:base=[(.03,-.03,.36),(.23,.10,.47),(.48,.17,.30),(.68,.17,.04),(.77,.09,-.22),(.59,.02,-.43),(.39,-.055,-.56),(.18,-.08,-.59),(.07,-.12,-.43),(.025,-.12,-.14)]
 base=[Vector((sgn*x,y,z))+mid for x,y,z in base];outer=[]
 for i in range(len(base)):
  a,b=base[i],base[(i+1)%len(base)];pre=base[(i-1)%len(base)];post=base[(i+2)%len(base)]
  for j in range(6):
   t=j/6;t2=t*t;t3=t2*t;outer.append(.5*(2*a+(-pre+b)*t+(2*pre-5*a+4*b-post)*t2+(-pre+3*a-3*b+post)*t3))
 n=len(outer);center=mid+Vector((sgn*(.27 if asian else .55),.015,-.12));V=[];F=[]
 for sign in [-1,1]:
  V.append(tuple(center+Vector((0,sign*.07,0))))
  for t in [.24,.48,.67,.83,.94,1]:
   for i,o in enumerate(outer):
    p=center.lerp(o,t);p.y+=sign*(.012+.056*(1-t*t))+.042*math.sin(i*TAU/n*3)*math.sin(t*math.pi)+sign*.008*math.sin(i*TAU/n*8+1.5*t)*math.sin(t*math.pi);V.append(tuple(p))
 stride=1+6*n
 for side in range(2):
  off=side*stride
  for i in range(n):F.append((off,off+1+i,off+1+(i+1)%n))
  for r in range(5):
   for i in range(n):
    a=off+1+r*n+i;b=off+1+r*n+(i+1)%n;F.append((a,b,b+n,a+n))
 for i in range(n):
  a=1+5*n+i;b=1+5*n+(i+1)%n;F.append((a,b,b+stride,a+stride))
 me=bpy.data.meshes.new('pinna');me.from_pydata(V,[],F);me.update();bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(me);bm.free()
 o=bpy.data.objects.new('ear',me);scene.collection.objects.link(o);act(o);sm=o.modifiers.new('Pinna smooth','SUBSURF');sm.levels=1;bpy.ops.object.modifier_apply(modifier=sm.name);return o
parts=[(body,0,'body'),(ell('tail tuft',(.15,2.40,1.22),(.069,.071,.15),(.34,0,.09),24,16),3,'tail1')]
for k in [-1,1]:parts.append((ell('trunk nostril',(k*.043,-3.493,.848),(.026,.018,.027),(.65,0,0),18,12),2,'trunk4'))
for sgn,s in [(1,'L'),(-1,'R')]:
 parts.append((ear(sgn),0,'ear'+s))
 ts=[(sgn*.36,-2.38,2.25),(sgn*.42,-2.72,2.15),(sgn*.46,-3.06,2.09),(sgn*.47,-3.40,2.13),(sgn*.45,-3.73,2.27),(sgn*.40,-4.00,2.46)]
 rs=[(.126,.14),(.115,.125),(.09,.10),(.07,.078),(.04,.045),(.006,.006)]
 if asian:
  ts=[(sgn*.33,-2.38,2.25),(sgn*.37,-2.61,2.16),(sgn*.40,-2.83,2.11),(sgn*.40,-3.02,2.12),(sgn*.38,-3.20,2.16),(sgn*.36,-3.34,2.23)];rs=[(.105,.115),(.092,.10),(.077,.083),(.058,.062),(.030,.034),(.005,.005)]
 pp,rr=refine(ts,rs,5);parts.append((tube('tusk'+s,pp,rr,28),1,'head'));parts.append((ell('eye'+s,(sgn*.555,-2.43,2.865),(.031,.066,.038),(0,sgn*.14,0),24,16),2,'head'))
 for key,yy in [('front',-.94),('hind',1.36)]:
  xx=sgn*(.63 if key=='front' else .56);toeY=yy+(-.31 if key=='front' else -.075)
  for k in [-1,0,1]:parts.append((ell('nail',(xx+k*.135,toeY,.082),(.051,.029,.059),(.15,0,0),16,12),3,key+s+'Lower'))
def uv_atlas(o,tile):
 act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.012);bpy.ops.object.mode_set(mode='OBJECT')
 col,row=tile%2,tile//2
 for loop in o.data.uv_layers.active.data:loop.uv.x=(col+.015+loop.uv.x*.97)/2;loop.uv.y=(row+.015+loop.uv.y*.97)/2
 o.data.materials.clear();o.data.materials.append(mat)
 for f in o.data.polygons:f.use_smooth=True
col=bpy.data.collections.new(aid+' original sculpt');scene.collection.children.link(col);all_lods=[]
for lod,ratio in [('MASTER',1),('HQ',.024),('R0',.0045),('R1',.00135)]:
 obs=[]
 for original,tile,region in parts:
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod!='MASTER':
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=max(.0008,ratio if region=='body' else min(.85,ratio*5));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);all_lods.append(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/(title+'_working.blend')),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)
