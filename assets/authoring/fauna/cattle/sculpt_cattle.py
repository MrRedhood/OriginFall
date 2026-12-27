"""Independent adult PAN-000026 cattle, adult domestic draft cattle bull with original muscular body, fused horn boss and sweeping horns."""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='PAN-000026';title='Cattle';TAU=math.tau;scale=1.0
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(53017);N=1024;size=N//2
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
albedo=img('cattle_coat_atlas',rgb);normal=img('cattle_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Cattle natural coat atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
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
# Mature domestic draft cattle: massive deep barrel, thick dorsal ridge/withers and rounded large croup.
q,r=refine([(0,1.17,1.17),(0,.92,1.23),(0,.56,1.29),(0,.13,1.34),(0,-.30,1.39),(0,-.60,1.42),(0,-.85,1.38),(0,-1.02,1.31)],[(.15,.16),(.32,.36),(.42,.44),(.47,.49),(.44,.48),(.40,.42),(.32,.34),(.16,.18)],7);flesh.append(tube('massive domestic draft cattle barrel',q,r,80,.005))
flesh.append(ell('broad muscular high withers',(0,-.46,1.67),(.26,.33,.105),(.10,0,0),seg=56,rings=36))
flesh.append(ell('heavy deep brisket',(0,-.75,1.07),(.30,.29,.26),(.15,0,0),seg=56,rings=34))
# Short deep bull neck and strong downward-held skull, not a wildebeest beard.
q,r=refine([(0,-.62,1.45),(0,-.88,1.40),(0,-1.08,1.42),(0,-1.28,1.44)],[(.29,.30),(.24,.28),(.21,.22),(.180,.165)],7);flesh.append(tube('short powerful domestic draft cattle neck',q,r,64,.005))
flesh.append(ell('wide robust front skull',(0,-1.275,1.43),(.203,.229,.208),(.10,0,0),seg=64,rings=40))
q,r=refine([(0,-1.28,1.43),(0,-1.43,1.31),(0,-1.57,1.23),(0,-1.69,1.20)],[(.193,.175),(.163,.145),(.135,.112),(.112,.09)],6);flesh.append(tube('broad cattle muzzle',q,r,56,.003))
flesh.append(ell('wide buffalo nasal muzzle',(0,-1.69,1.20),(.162,.125,.10),(-.04,0,0),seg=56,rings=34))
flesh.append(ell('deep jaw and chin',(0,-1.48,1.24),(.158,.211,.115),(-.24,0,0),seg=48,rings=30))
# Characteristic fused, broad flattened keratin boss across forehead (two lobes visually joined).
flesh.append(ell('bovine broad forehead',(0,-1.315,1.595),(.214,.140,.066),(.06,0,0),seg=64,rings=34))
# Visible loose dewlap gives the draft ox a different neck/chest silhouette.
flesh.append(ell('pendulous loose cattle dewlap',(0,-.89,1.05),(.115,.30,.265),(-.10,0,0),seg=44,rings=28))
for sx in [-1,1]:
 flesh.append(ell('massive frontal boss lobe',(sx*.165,-1.31,1.643),(.104,.104,.082),(.11,0,sx*.15),seg=56,rings=34))
 flesh.append(ell('buffalo broad cheek',(sx*.157,-1.33,1.33),(.111,.155,.154),(.10,0,sx*.08),seg=48,rings=32))
 flesh.append(ell('strong orbital rim',(sx*.205,-1.26,1.48),(.058,.081,.046),(0,sx*.22,0),seg=40,rings=26))
 # Wide drooping ears behind the horn bases, oval leaf-like lobes.
 q,r=refine([(sx*.190,-1.115,1.46),(sx*.31,-1.04,1.37),(sx*.43,-.98,1.31),(sx*.56,-.93,1.29)],[(.069,.055),(.106,.058),(.093,.052),(.023,.020)],6);flesh.append(tube('large sideways drooping buffalo ear',q,r,40,.004))
 # Distinct domestic draft cattle crescent: heavy boss base, thick horns curve down/out and curl upwards.
 pts=[(sx*.16,-1.29,1.63),(sx*.25,-1.27,1.70),(sx*.36,-1.23,1.78),(sx*.45,-1.20,1.86),(sx*.52,-1.17,1.95),(sx*.55,-1.14,2.04),(sx*.56,-1.11,2.13),(sx*.555,-1.09,2.21),(sx*.54,-1.08,2.27)]
 rs=[(.082,.076),(.074,.068),(.062,.055),(.051,.046),(.039,.033),(.030,.025),(.022,.02),(.013,.013),(.004,.004)]
 q,r=refine(pts,rs,7);flesh.append(tube('heavy curling domestic draft cattle horn',q,r,52,.025))
 flesh.append(ell('huge shoulder musculature',(sx*.31,-.60,1.32),(.22,.28,.31),(.08,0,sx*.09),seg=56,rings=36))
 # Stocky bovine legs, broad joints and split hooves.
 pts=[(sx*.25,-.60,1.44),(sx*.345,-.57,1.13),(sx*.36,-.61,.89),(sx*.36,-.65,.67),(sx*.36,-.63,.46),(sx*.36,-.65,.25),(sx*.36,-.66,.14),(sx*.36,-.70,.095)]
 rs=[(.176,.188),(.158,.174),(.111,.116),(.086,.096),(.067,.077),(.051,.060),(.065,.080),(.083,.104)]
 q,r=refine(pts,rs,6);flesh.append(tube('domestic draft cattle thick front limb',q,r,44,.003))
 flesh.append(ell('large rounded rump muscle',(sx*.27,.81,1.24),(.225,.255,.275),(-.12,0,sx*.06),seg=56,rings=34))
 pts=[(sx*.22,.86,1.37),(sx*.335,.73,1.07),(sx*.35,.62,.85),(sx*.36,.81,.67),(sx*.365,.92,.52),(sx*.365,.93,.28),(sx*.365,.91,.14),(sx*.365,.87,.095)]
 rs=[(.158,.178),(.159,.177),(.110,.122),(.087,.097),(.068,.077),(.052,.061),(.065,.079),(.083,.104)]
 q,r=refine(pts,rs,6);flesh.append(tube('domestic draft cattle heavy hind leg',q,r,44,.003))
 for yy,cx in [(-.71,.36),(.87,.365)]:
  for j in [-1,1]:
   flesh.append(ell('large cloven horn hoof',(sx*cx+j*.045,yy,.067),(.044,.105,.065),(.08,0,0),seg=40,rings=24))
# Heavy medium-length tail with black brush.
q,r=refine([(0,1.14,1.24),(0,1.26,1.08),(0,1.31,.87),(0,1.33,.66),(0,1.35,.45)],[(.064,.064),(.045,.048),(.034,.037),(.026,.031),(.016,.020)],6);flesh.append(tube('buffalo hanging tail',q,r,36,.003))
flesh.append(ell('coarse black tail brush',(0,1.36,.42),(.045,.06,.14),(.20,0,0),seg=42,rings=28))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.013;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Smooth domestic draft cattle anatomy','SMOOTH');mod.factor=.55;mod.iterations=7;bpy.ops.object.modifier_apply(modifier=mod.name)
for v in body.data.vertices:
 if v.co.z<.016:v.co.z=.016
body.data.update()
parts=[(body,0,'body')]
for sx in [-1,1]:
 parts.append((ell('buffalo inner ear',(sx*.385,-1.055,1.337),(.142,.017,.041),(0,sx*.16,sx*.32),36,24),1,'head'))
 v=Vector((sx*.226,-1.30,1.457));normal=Vector((sx*.87,-.49,.035)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.33,-normal,distance=.66);assert hit,sx
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('buffalo orbital eyelid',loc+normal*.003,(.039,.010,.026),rot,36,22),2,'head'))
 parts.append((ell('dark umber iris',loc+normal*.011,(.020,.006,.019),rot,28,18),3,'head'))
 parts.append((ell('horizontal dark pupil',loc+normal*.016,(.012,.003,.008),rot,24,16),2,'head'))
 v=Vector((sx*.100,-1.787,1.223));nr=Vector((sx*.52,-.85,.04)).normalized();hit,loc,no,f=body.ray_cast(v+nr*.23,-nr,distance=.46);assert hit
 parts.append((ell('buffalo nostril',loc+nr*.002,(.035,.010,.018),Vector((0,1,0)).rotation_difference(nr).to_euler(),34,22),2,'head'))
for sx in [-1,1]:
 path=[]
 for xx,yy,zz in [(0,-1.79,1.143),(.070,-1.77,1.14),(.110,-1.70,1.137),(.135,-1.63,1.14),(.150,-1.56,1.15)]:
  v=Vector((sx*xx,yy,zz));nr=Vector((sx*.76,-.56,-.12)).normalized();hit,loc,no,f=body.ray_cast(v+nr*.23,-nr,distance=.46)
  if hit:path.append(tuple(loc+no*.002))
 if len(path)>2:parts.append((tube('buffalo lip seam',path,[(.004,.004) for _ in path],12),2,'head'))
def uv_atlas(o,tile):
 act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.012);bpy.ops.object.mode_set(mode='OBJECT')
 col,row=tile%2,tile//2
 for loop in o.data.uv_layers.active.data:loop.uv.x=(col+.015+loop.uv.x*.97)/2;loop.uv.y=(row+.015+loop.uv.y*.97)/2
 o.data.materials.clear();o.data.materials.append(mat)
 for f in o.data.polygons:f.use_smooth=True
col=bpy.data.collections.new(aid+' original sculpt');scene.collection.children.link(col)
for lod,ratio in [('MASTER',1),('HQ',.026),('R0',.0048),('R1',.00140)]:
 obs=[]
 for original,tile,region in parts:
  if lod=='R1' and region!='body':continue # tiny face overlays are baked into distant mesh; avoid detached subpixel geometry
  claw=original.name.startswith('cattle claw')
  if claw and lod in ('R0','R1'):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod!='MASTER':
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=.15 if claw else .15 if original.name.startswith('cattle inner ear') and lod=='HQ' else .05 if original.name.startswith('cattle inner ear') and lod=='R0' else .018 if original.name.startswith('cattle inner ear') else max(.0008,ratio if region=='body' else min(.85,ratio*5));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Cattle_working.blend'),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)

