"""Independent adult FAU-000016 wildebeest, adult blue wildebeest with original heavy forequarters, curved horns, beard and cloven hooves."""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000016';title='Wildebeest';TAU=math.tau;scale=1.0
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(53016);N=1024;size=N//2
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
albedo=img('wildebeest_coat_atlas',rgb);normal=img('wildebeest_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Wildebeest natural coat atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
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
# Blue wildebeest: massive elevated forequarters and deep chest, narrowed strongly sloping hindquarter.
q,r=refine([(0,.95,1.04),(0,.73,1.09),(0,.45,1.16),(0,.13,1.25),(0,-.19,1.35),(0,-.47,1.41),(0,-.71,1.36),(0,-.86,1.25)],[(.10,.12),(.24,.26),(.28,.31),(.34,.35),(.39,.40),(.40,.39),(.30,.30),(.12,.15)],7);flesh.append(tube('high sloping wildebeest trunk',q,r,72,.005))
flesh.append(ell('pronounced muscular withers',(0,-.46,1.57),(.30,.32,.18),(.12,0,0),seg=56,rings=34))
flesh.append(ell('deep descending brisket',(0,-.65,1.14),(.24,.22,.22),(.14,0,0),seg=56,rings=32))
# Short heavy neck descends from steep withers; broad lengthened cattle-like skull, wide upper nose.
q,r=refine([(0,-.57,1.47),(0,-.79,1.43),(0,-.99,1.43),(0,-1.16,1.46)],[(.275,.28),(.23,.234),(.18,.19),(.133,.13)],7);flesh.append(tube('short muscular gnu neck',q,r,56,.006))
flesh.append(ell('wildebeest broad frontal skull',(0,-1.16,1.46),(.181,.205,.181),(.15,0,0),seg=60,rings=38))
q,r=refine([(0,-1.17,1.44),(0,-1.31,1.33),(0,-1.45,1.22),(0,-1.57,1.17)],[(.151,.148),(.132,.119),(.109,.089),(.087,.072)],6);flesh.append(tube('elongated broad cattle muzzle',q,r,48,.003))
flesh.append(ell('wide dark soft muzzle',(0,-1.56,1.17),(.126,.108,.089),(-.09,0,0),seg=48,rings=32))
flesh.append(ell('powerful long lower mandible',(0,-1.36,1.245),(.119,.198,.102),(-.33,0,0),seg=48,rings=32))
for sx in [-1,1]:
 flesh.append(ell('bovine cheek and masseter',(sx*.115,-1.23,1.31),(.107,.133,.126),(.10,0,sx*.08),seg=48,rings=32))
 flesh.append(ell('orbital ridge',(sx*.150,-1.18,1.49),(.047,.071,.042),(0,sx*.23,0),seg=40,rings=24))
 # Large pointed ears project lateral and rearward under the horn span.
 q,r=refine([(sx*.135,-1.03,1.47),(sx*.245,-.97,1.51),(sx*.36,-.90,1.55),(sx*.43,-.85,1.58)],[(.047,.039),(.067,.041),(.056,.034),(.008,.008)],6);flesh.append(tube('gnu pointed lateral ear',q,r,36,.004))
 # Species-defining heavy broad horns curving laterally/down, then up and slightly back.
 pts=[(sx*.10,-1.14,1.60),(sx*.19,-1.12,1.61),(sx*.29,-1.09,1.57),(sx*.40,-1.055,1.515),(sx*.50,-1.00,1.525),(sx*.56,-.96,1.59),(sx*.585,-.93,1.68),(sx*.60,-.91,1.79)]
 rs=[(.104,.098),(.093,.087),(.079,.074),(.062,.061),(.047,.045),(.034,.032),(.020,.020),(.006,.007)]
 q,r=refine(pts,rs,7);flesh.append(tube('sweeping curved wildebeest horn',q,r,48,.018))
 flesh.append(ell('powerful shoulder muscle',(sx*.258,-.47,1.33),(.20,.25,.31),(.12,0,sx*.09),seg=56,rings=36))
 # Heavy upper foreleg, tapered metacarpal and cloven hoof.
 pts=[(sx*.26,-.48,1.36),(sx*.28,-.45,1.08),(sx*.282,-.51,.85),(sx*.285,-.55,.67),(sx*.285,-.53,.46),(sx*.285,-.55,.25),(sx*.286,-.56,.14),(sx*.286,-.60,.092)]
 rs=[(.177,.185),(.123,.142),(.080,.089),(.060,.073),(.048,.052),(.035,.043),(.046,.061),(.062,.082)]
 q,r=refine(pts,rs,6);flesh.append(tube('wildebeest strong front limb',q,r,40,.004))
 flesh.append(ell('narrow rump muscle',(sx*.186,.68,1.07),(.15,.20,.227),(-.13,0,sx*.06),seg=48,rings=30))
 pts=[(sx*.205,.70,1.12),(sx*.225,.52,.90),(sx*.236,.45,.72),(sx*.245,.64,.56),(sx*.25,.73,.44),(sx*.25,.72,.25),(sx*.25,.70,.14),(sx*.25,.67,.09)]
 rs=[(.138,.17),(.108,.123),(.078,.093),(.059,.073),(.044,.057),(.034,.043),(.046,.057),(.062,.082)]
 q,r=refine(pts,rs,6);flesh.append(tube('wildebeest lighter hind limb',q,r,40,.004))
 for yy,cx in [(-.61,.286),(.67,.25)]:
  for j in [-1,1]:
   flesh.append(ell('split cloven hoof',(sx*cx+j*.034,yy,.067),(.034,.087,.065),(.08,0,0),seg=36,rings=24))
# Broad dark falling mane ridge and naturally tapered coarse jaw beard.
q,r=refine([(0,-.38,1.71),(0,-.64,1.72),(0,-.82,1.71),(0,-.98,1.70),(0,-1.07,1.68)],[(.106,.12),(.089,.105),(.069,.092),(.053,.070),(.028,.040)],7);flesh.append(tube('gnu dark dorsal mane',q,r,44,.033))
# A short textured dark beard hanging beneath the throat, formed from layered narrow tapering tufts.
for j in range(7):
 xx=(j-3)*.035
 q,r=refine([(xx,-1.19,1.19),(xx*1.12,-1.17,1.09),(xx*1.2,-1.145,1.00+.020*abs(j-3)),(xx*1.05,-1.13,.90+.025*abs(j-3))],[(.038,.043),(.033,.038),(.024,.028),(.006,.009)],5);flesh.append(tube('wildebeest hanging beard tuft',q,r,24,.012))
# Long black tail brush reaches near hock; natural dock taper.
q,r=refine([(0,.93,1.07),(0,1.05,.92),(0,1.09,.74),(0,1.11,.56),(0,1.12,.41)],[(.050,.052),(.038,.040),(.030,.035),(.024,.029),(.014,.016)],6);flesh.append(tube('long dark wildebeest tail',q,r,36,.005))
flesh.append(ell('black tail brush',(0,1.13,.40),(.046,.055,.15),(.22,0,0),seg=42,rings=28))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.0108;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Smooth wildebeest anatomy','SMOOTH');mod.factor=.54;mod.iterations=6;bpy.ops.object.modifier_apply(modifier=mod.name)
for v in body.data.vertices:
 if v.co.z<.016:v.co.z=.016
body.data.update()
parts=[(body,0,'body')]
for sx in [-1,1]:
 parts.append((ell('gnu inner ear',(sx*.29,-1.00,1.535),(.105,.014,.030),(0,-sx*.22,sx*.35),36,24),1,'head'))
 v=Vector((sx*.171,-1.22,1.463));normal=Vector((sx*.87,-.49,.035)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.27,-normal,distance=.54);assert hit,sx
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('dark wildebeest orbital lid',loc+normal*.003,(.036,.009,.023),rot,36,22),2,'head'))
 parts.append((ell('dark brown iris',loc+normal*.010,(.019,.005,.017),rot,28,18),3,'head'))
 parts.append((ell('horizontal pupil',loc+normal*.014,(.012,.003,.007),rot,24,16),2,'head'))
 v=Vector((sx*.083,-1.64,1.192));nr=Vector((sx*.52,-.85,.04)).normalized();hit,loc,no,f=body.ray_cast(v+nr*.20,-nr,distance=.40);assert hit
 parts.append((ell('gnu nostril',loc+nr*.002,(.029,.009,.015),Vector((0,1,0)).rotation_difference(nr).to_euler(),32,20),2,'head'))
for sx in [-1,1]:
 path=[]
 for xx,yy,zz in [(0,-1.66,1.115),(.052,-1.64,1.113),(.087,-1.58,1.108),(.113,-1.52,1.11),(.120,-1.44,1.125)]:
  v=Vector((sx*xx,yy,zz));nr=Vector((sx*.76,-.56,-.12)).normalized();hit,loc,no,f=body.ray_cast(v+nr*.19,-nr,distance=.38)
  if hit:path.append(tuple(loc+no*.002))
 if len(path)>2:parts.append((tube('gnu lip seam',path,[(.004,.004) for _ in path],12),2,'head'))
def uv_atlas(o,tile):
 act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.012);bpy.ops.object.mode_set(mode='OBJECT')
 col,row=tile%2,tile//2
 for loop in o.data.uv_layers.active.data:loop.uv.x=(col+.015+loop.uv.x*.97)/2;loop.uv.y=(row+.015+loop.uv.y*.97)/2
 o.data.materials.clear();o.data.materials.append(mat)
 for f in o.data.polygons:f.use_smooth=True
col=bpy.data.collections.new(aid+' original sculpt');scene.collection.children.link(col)
for lod,ratio in [('MASTER',1),('HQ',.027),('R0',.0052),('R1',.00150)]:
 obs=[]
 for original,tile,region in parts:
  claw=original.name.startswith('wildebeest claw')
  if claw and lod in ('R0','R1'):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod!='MASTER':
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=.15 if claw else .15 if original.name.startswith('wildebeest inner ear') and lod=='HQ' else .05 if original.name.startswith('wildebeest inner ear') and lod=='R0' else .018 if original.name.startswith('wildebeest inner ear') else max(.0008,ratio if region=='body' else min(.85,ratio*5));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Wildebeest_working.blend'),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)
