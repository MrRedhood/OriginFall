"""Independent adult FAU-000018 hippopotamus, adult hippo with barrel body, high-set eyes/nostrils and articulated wide jaw."""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000018';title='Hippopotamus';TAU=math.tau;scale=1.0
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(53018);N=1024;size=N//2
x,y=np.meshgrid(np.arange(size,dtype=np.float32)/size,np.arange(size,dtype=np.float32)/size)
rgb=np.ones((N,N,4),np.float32);norm=np.empty_like(rgb);norm[:]=(.5,.5,1,1)
# Natural dark primate hair, leathery skin and iris reference atlases.
for idx,c in enumerate([(.087,.080,.065),(.035,.027,.022),(.006,.005,.004),(.27,.14,.047)]):
 yy,xx=divmod(idx,2);length=133 if idx==1 else 170
 hair=rng.normal(0,.006,(size,size))+np.sin(x*TAU*161+np.sin(y*TAU*173))*.002

 broad=.015*np.sin(x*TAU*4+np.sin(y*TAU*5))+ .012*np.cos(y*TAU*8)
 data=np.clip(np.asarray(c)+hair[:,:,None]+broad[:,:,None]+rng.normal(0,.014,(size,size,1)),0,1)
 rgb[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=data
 dy,dx=np.gradient(hair);nn=np.stack([-dx*7,-dy*7,np.ones_like(dx)],axis=-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True);norm[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=nn*.5+.5
def img(name,ary,color='sRGB'):
 im=bpy.data.images.new(name,N,N,alpha=True);im.colorspace_settings.name=color;im.pixels.foreach_set(ary.reshape(-1));im.filepath_raw=str(out/(name+'.png'));im.file_format='PNG';im.save();im.pack();return im
albedo=img('hippopotamus_coat_atlas',rgb);normal=img('hippopotamus_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Hippopotamus natural coat atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.69
tex=nodes.new('ShaderNodeTexImage');tex.image=albedo;links.new(tex.outputs['Color'],p.inputs['Base Color']);texn=nodes.new('ShaderNodeTexImage');texn.image=normal;nm=nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.18;links.new(texn.outputs['Color'],nm.inputs['Color']);links.new(nm.outputs['Normal'],p.inputs['Normal'])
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
# Adult common hippopotamus: very broad low cylindrical torso and short muscular columnar limbs.
q,r=refine([(0,1.25,.88),(0,.99,.98),(0,.58,1.04),(0,.12,1.04),(0,-.34,1.04),(0,-.73,1.01),(0,-1.03,.94),(0,-1.20,.91)],[(.16,.18),(.49,.49),(.67,.61),(.71,.67),(.70,.63),(.56,.55),(.37,.38),(.19,.22)],7);flesh.append(tube('massive hippo barrel torso',q,r,84,.004))
# Short thick neck merging into enormous skull, neck folds naturally modeled.
q,r=refine([(0,-.74,1.04),(0,-.98,1.02),(0,-1.21,.99)],[(.48,.41),(.43,.38),(.34,.31)],7);flesh.append(tube('thick low hippo neck',q,r,64,.006))
flesh.append(ell('broad rounded hippo cranial vault',(0,-1.17,1.01),(.407,.338,.320),(.10,0,0),seg=68,rings=42))
# Prominent high brows and small eyes above wide cheek plane.
for sx in [-1,1]:
 flesh.append(ell('hippo raised orbital dome',(sx*.247,-1.30,1.235),(.091,.098,.077),(.10,0,sx*.07),seg=48,rings=30))
 flesh.append(ell('thick hippo cheek',(sx*.268,-1.25,.92),(.16,.24,.21),(-.04,0,sx*.04),seg=56,rings=34))
 # Small rounded ears high and slightly behind eyes.
 flesh.append(ell('small raised hippo pinna',(sx*.30,-.993,1.333),(.064,.045,.086),(0,-sx*.22,sx*.16),seg=44,rings=30))
# Giant blunt broad nasal muzzle, dorsal nostril mounds, squarish broad lip.
q,r=refine([(0,-1.33,1.04),(0,-1.56,.99),(0,-1.79,.955),(0,-1.97,.935)],[(.33,.24),(.377,.198),(.422,.165),(.390,.145)],7);flesh.append(tube('enormously broad hippo upper muzzle',q,r,68,.003))
flesh.append(ell('broad blunt hippo upper lip',(0,-2.00,.911),(.396,.165,.133),(.02,0,0),seg=64,rings=42))
for sx in [-1,1]:
 flesh.append(ell('raised hippo nostril mound',(sx*.226,-1.955,1.025),(.122,.106,.060),(.06,0,0),seg=44,rings=30))
 # Powerful short thick legs integral with torso. Four splayed toes with blunt nails.
 for label,yy in [('front',-.77),('hind',.88)]:
  cx=.43 if label=='front' else .445
  topz=1.13 if label=='front' else 1.11
  signy=-1 if label=='front' else 1
  pts=[(sx*.235,yy,topz),(sx*cx,yy,.79),(sx*(cx+.015),yy-.055,.56),(sx*(cx+.02),yy+.015*signy,.35),(sx*(cx+.02),yy-.02,.15),(sx*(cx+.02),yy-.075,.09)]
  rs=[(.184,.202),(.209,.219),(.159,.170),(.137,.149),(.132,.155),(.171,.192)]
  q,r=refine(pts,rs,6);flesh.append(tube('short hippo pillar limb',q,r,48,.003))
  flesh.append(ell('broad four-toe hippo foot',(sx*(cx+.02),yy-.07,.078),(.177,.222,.065),seg=48,rings=28))
  for j in range(4):
   xx=sx*(cx+.02)+(j-1.5)*.082;ytoe=yy-.210+.018*abs(j-1.5)
   flesh.append(ell('hippo splayed toe',(xx,ytoe,.060),(.044,.102,.055),seg=28,rings=18))
# Short flattened tail with small coarse tip.
q,r=refine([(0,1.20,.97),(0,1.37,.94),(0,1.49,.86),(0,1.56,.79)],[(.054,.052),(.045,.043),(.030,.027),(.015,.016)],6);flesh.append(tube('short flattened hippo tail',q,r,36,.005))
flesh.append(ell('short tail tip',(0,1.568,.785),(.036,.047,.034),(.14,0,0),seg=32,rings=20))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.014;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Smooth hippo anatomy','SMOOTH');mod.factor=.52;mod.iterations=7;bpy.ops.object.modifier_apply(modifier=mod.name)
body.data.update()
for v in body.data.vertices:
 x,y,z=v.co
 if -1.16<y<-.63 and .70<z<1.37:
  window=math.sin(math.pi*(y+1.16)/.53)**2*math.sin(math.pi*(z-.70)/.67)**2
  v.co+=v.normal*(.0045*window*math.sin(43*y+8*z))
body.data.update()
for v in body.data.vertices:
 if v.co.z<.012:v.co.z=.012
body.data.update();parts=[(body,0,'body')]
# Separate articulated lower jaw: visible exterior and minimal oral surfaces only.
jawparts=[]
q,r=refine([(0,-1.10,.82),(0,-1.32,.79),(0,-1.56,.74),(0,-1.78,.72),(0,-1.99,.735)],[(.246,.13),(.318,.15),(.362,.145),(.389,.128),(.345,.093)],7);jawparts.append(tube('hippo wide lower mandible',q,r,64,.003))
jawparts.append(ell('blunt rounded lower lip',(0,-2.015,.746),(.374,.165,.088),(.0,0,0),seg=56,rings=32))
for sx in [-1,1]:jawparts.append(ell('mandibular hinge muscle',(sx*.268,-1.23,.79),(.145,.20,.16),(-.06,0,sx*.05),seg=44,rings=28))
jaw=join(jawparts,'hippo articulated jaw');act(jaw);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);jaw.data.remesh_voxel_size=.012;bpy.ops.object.voxel_remesh();mod=jaw.modifiers.new('Smooth lower jaw','SMOOTH');mod.factor=.5;mod.iterations=5;bpy.ops.object.modifier_apply(modifier=mod.name);parts.append((jaw,0,'jaw'))
# Only visible mouth surfaces/teeth for an open territorial display; not internal organs.
parts.append((ell('dark upper oral palate',(0,-1.73,.785),(.32,.345,.025),(.02,0,0),seg=48,rings=24),2,'mouth_upper'))
parts.append((ell('lower oral tongue surface',(0,-1.70,.820),(.292,.28,.027),(.02,0,0),seg=48,rings=24),1,'mouth_lower'))
for sx in [-1,1]:
 # Thick curved but blunt prominent lower canine.
 q,r=refine([(sx*.245,-1.76,.818),(sx*.262,-1.80,.875),(sx*.273,-1.81,.965),(sx*.269,-1.78,1.016)],[(.050,.053),(.046,.046),(.031,.035),(.013,.015)],5);parts.append((tube('short exposed hippo lower canine',q,r,32,.004),3,'tooth_lower'))
 q,r=refine([(sx*.25,-1.61,.817),(sx*.263,-1.64,.761),(sx*.269,-1.65,.703)],[(.043,.044),(.037,.037),(.012,.014)],5);parts.append((tube('hippo upper canine',q,r,30,.003),3,'tooth_upper'))
 for j in range(2):
  xx=sx*(.070+j*.090)
  parts.append((ell('blunt lower incisor',(xx,-1.93,.843),(.04,.046,.055),(.09,0,0),seg=24,rings=18),3,'tooth_lower'))
  parts.append((ell('blunt upper incisor',(xx,-1.93,.793),(.037,.043,.05),(-.09,0,0),seg=24,rings=18),3,'tooth_upper'))
 parts.append((ell('hippo ear interior',(sx*.315,-1.040,1.343),(.044,.018,.058),(0,-sx*.15,sx*.12),32,22),1,'head'))
 v=Vector((sx*.300,-1.38,1.264));normal=Vector((sx*.70,-.67,.24)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.35,-normal,distance=.70);assert hit,sx
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('hippo dark orbital lid',loc+normal*.003,(.034,.009,.022),rot,36,24),2,'head'))
 parts.append((ell('hippo brown iris',loc+normal*.012,(.014,.005,.014),rot,28,18),3,'head'))
 parts.append((ell('hippo dark pupil',loc+normal*.017,(.009,.003,.009),rot,24,16),2,'head'))
 v=Vector((sx*.245,-2.035,1.06));nr=Vector((sx*.17,-.55,.82)).normalized();hit,loc,no,f=body.ray_cast(v+nr*.25,-nr,distance=.50);assert hit
 parts.append((ell('hippo high nostril slit',loc+nr*.002,(.050,.009,.025),Vector((0,1,0)).rotation_difference(nr).to_euler(),36,24),2,'head'))
# Closed gape: shift lower visible shell and attached oral detail together into natural contact.
for original,tile,region in parts:
 if region in ('jaw','mouth_lower','tooth_lower'):original.location.z+=.050
def uv_atlas(o,tile):
 act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.012);bpy.ops.object.mode_set(mode='OBJECT')
 col,row=tile%2,tile//2
 for loop in o.data.uv_layers.active.data:loop.uv.x=(col+.015+loop.uv.x*.97)/2;loop.uv.y=(row+.015+loop.uv.y*.97)/2
 o.data.materials.clear();o.data.materials.append(mat)
 for f in o.data.polygons:f.use_smooth=True
col=bpy.data.collections.new(aid+' original sculpt');scene.collection.children.link(col)
for lod,ratio in [('MASTER',1),('HQ',.0225),('R0',.0042),('R1',.00135)]:
 obs=[]
 for original,tile,region in parts:
  if lod=='R1' and region not in ('body','jaw'):continue # tiny face overlays are baked into distant mesh; avoid detached subpixel geometry
  claw=original.name.startswith('hippopotamus claw')
  if claw and lod in ('R0','R1'):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod!='MASTER':
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=.15 if claw else .15 if original.name.startswith('hippopotamus inner ear') and lod=='HQ' else .05 if original.name.startswith('hippopotamus inner ear') and lod=='R0' else .018 if original.name.startswith('hippopotamus inner ear') else max(.0008,ratio if region in ('body','jaw') else min(.85,ratio*3.2));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Hippopotamus_working.blend'),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)

