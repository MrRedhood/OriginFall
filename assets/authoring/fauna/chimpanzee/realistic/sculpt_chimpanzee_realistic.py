"""Independent adult FAU-000012 chimpanzee, slender adult chimpanzee exterior. Original geometry from ape anatomy and knuckle walking stance."""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000012';title='Chimpanzee';TAU=math.tau;scale=1.0
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(53012);N=1024;size=N//2
x,y=np.meshgrid(np.arange(size,dtype=np.float32)/size,np.arange(size,dtype=np.float32)/size)
rgb=np.ones((N,N,4),np.float32);norm=np.empty_like(rgb);norm[:]=(.5,.5,1,1)
# Natural dark primate hair, leathery skin and iris reference atlases.
for idx,c in enumerate([(.087,.080,.065),(.035,.027,.022),(.006,.005,.004),(.27,.14,.047)]):
 yy,xx=divmod(idx,2);length=133 if idx==1 else 170
 hair=np.sin((x*length+.67*np.sin(y*TAU*7))*TAU)*(0.009 if idx!=1 else .025)+np.sin((x*length*1.41+.61*np.sin(y*TAU*11))*TAU)*.009
 broad=.015*np.sin(x*TAU*4+np.sin(y*TAU*5))+ .012*np.cos(y*TAU*8)
 data=np.clip(np.asarray(c)+hair[:,:,None]+broad[:,:,None]+rng.normal(0,.014,(size,size,1)),0,1)
 rgb[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=data
 dy,dx=np.gradient(hair);nn=np.stack([-dx*7,-dy*7,np.ones_like(dx)],axis=-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True);norm[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=nn*.5+.5
def img(name,ary,color='sRGB'):
 im=bpy.data.images.new(name,N,N,alpha=True);im.colorspace_settings.name=color;im.pixels.foreach_set(ary.reshape(-1));im.filepath_raw=str(out/(name+'.png'));im.file_format='PNG';im.save();im.pack();return im
albedo=img('chimpanzee_coat_atlas',rgb);normal=img('chimpanzee_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Chimpanzee natural coat atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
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
# Chimpanzee morphology: gracile short trunk, narrow shoulders above long mobile arms, tapering waist.
q,r=refine([(0,.50,.70),(0,.29,.79),(0,.10,.87),(0,-.13,.96),(0,-.33,1.04),(0,-.48,1.06)],[(.10,.11),(.19,.23),(.195,.25),(.245,.245),(.244,.19),(.12,.13)],7);flesh.append(tube('chimpanzee narrow sloping trunk',q,r,64,.005))
q,r=refine([(0,-.30,1.04),(0,-.46,1.12),(0,-.59,1.19)],[(.17,.17),(.145,.15),(.115,.12)],6);flesh.append(tube('mobile chimp neck',q,r,40,.004))
# Rounded cranial vault, low forehead, projecting prognathic muzzle, less sagittal crest than gorilla.
flesh.append(ell('rounded chimp vault',(0,-.61,1.23),(.169,.174,.178),(.09,0,0),seg=64,rings=40))
flesh.append(ell('projecting pale chimp muzzle',(0,-.755,1.135),(.116,.145,.085),(.08,0,0),seg=56,rings=34))
flesh.append(ell('lower chimp jaw',(0,-.706,1.085),(.119,.129,.065),(-.14,0,0),seg=48,rings=30))
for sx in [-1,1]:
 flesh.append(ell('malar cheek',(sx*.099,-.70,1.175),(.069,.088,.090),(-.12,0,sx*.1),seg=48,rings=30))
 flesh.append(ell('slender continuous brow',(sx*.066,-.752,1.275),(.068,.033,.019),(0,sx*.10,sx*.05),seg=48,rings=28))
 flesh.append(ell('large protruding chimp ear',(sx*.169,-.609,1.216),(.061,.039,.072),(0,0,sx*.34),seg=44,rings=30))
 flesh.append(ell('slender shoulder',(sx*.248,-.265,1.04),(.125,.14,.15),(.13,0,sx*.12),seg=48,rings=32))
 pts=[(sx*.25,-.29,1.05),(sx*.325,-.15,.87),(sx*.363,-.17,.67),(sx*.388,-.27,.52),(sx*.405,-.38,.33),(sx*.408,-.46,.18),(sx*.409,-.52,.105)]
 rs=[(.116,.114),(.110,.1),(.082,.086),(.082,.083),(.08,.082),(.064,.077),(.06,.067)]
 q,r=refine(pts,rs,6);flesh.append(tube('long gracile chimp arm',q,r,44,.006))
 flesh.append(ell('curved chimp metacarpals',(sx*.410,-.532,.104),(.079,.095,.088),(-.21,0,0),seg=44,rings=28))
 for k in range(4):
  xx=sx*.410+(k-1.5)*.034;yy=-.595+.009*abs(k-1.5)
  q,r=refine([(xx,yy,.126),(xx,yy-.025,.072),(xx,yy+.009,.033),(xx,yy+.034,.049)],[(.018,.025),(.020,.025),(.018,.025),(.014,.019)],5);flesh.append(tube('long folded chimp finger',q,r,22,.003))
 flesh.append(ell('opposable chimp thumb',(sx*.33,-.52,.075),(.032,.052,.034),(.22,0,-sx*.27),seg=32,rings=22))
 flesh.append(ell('small chimp glute',(sx*.135,.345,.72),(.118,.150,.157),(-.22,0,sx*.08),seg=48,rings=30))
 pts=[(sx*.13,.36,.80),(sx*.18,.26,.57),(sx*.222,.21,.39),(sx*.252,.42,.21),(sx*.255,.44,.08),(sx*.25,.355,.048)]
 rs=[(.125,.145),(.112,.135),(.087,.093),(.066,.076),(.055,.074),(.076,.11)]
 q,r=refine(pts,rs,6);flesh.append(tube('bent chimp hind leg',q,r,40,.006))
 flesh.append(ell('long chimp foot',(sx*.255,.350,.047),(.079,.131,.043),seg=44,rings=26))
 for k in range(4):flesh.append(ell('separate lesser toe',(sx*.25+(k-1.0)*.03,.252+.012*abs(k-1),.028),(.018,.047,.023),seg=24,rings=18))
 flesh.append(ell('opposed grasping great toe',(sx*.170,.255,.038),(.027,.063,.029),(.03,0,sx*.59),seg=28,rings=20))
flesh.append(ell('chimp depressed nose bridge',(0,-.796,1.205),(.045,.040,.05),seg=48,rings=28))
flesh.append(ell('chimp small broad nasal base',(0,-.851,1.178),(.066,.036,.033),seg=48,rings=30))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.0085;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Smooth chimp anatomy','SMOOTH');mod.factor=.57;mod.iterations=7;bpy.ops.object.modifier_apply(modifier=mod.name)
parts=[(body,0,'body')]
for sx in [-1,1]:
 parts.append((ell('chimpanzee ear hollow',(sx*.19,-.645,1.217),(.031,.017,.043),(0,0,sx*.3),32,20),1,'head'))
 v=Vector((sx*.061,-.755,1.247));normal=Vector((sx*.19,-.978,.03)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.25,-normal,distance=.50);assert hit,sx
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('deep orbital lid',loc+normal*.002,(.023,.006,.012),rot,32,20),2,'head'))
 parts.append((ell('amber brown iris',loc+normal*.008,(.008,.003,.008),rot,24,16),3,'head'))
 parts.append((ell('black pupil',loc+normal*.012,(.004,.0025,.004),rot,20,12),2,'head'))
 v=Vector((sx*.035,-.86,1.165));nr=Vector((sx*.26,-.95,-.12)).normalized();hit,loc,no,f=body.ray_cast(v+nr*.16,-nr,distance=.32);assert hit
 parts.append((ell('chimp nostril',loc+nr*.002,(.015,.006,.009),Vector((0,1,0)).rotation_difference(nr).to_euler(),32,20),2,'head'))
path=[]
for xx,yy,zz in [(-.093,-.847,1.119),(-.066,-.862,1.117),(-.032,-.873,1.115),(0,-.877,1.115),(.032,-.873,1.115),(.066,-.862,1.117),(.093,-.847,1.119)]:
 v=Vector((xx,yy,zz));nr=Vector((xx*.85,-1,-.09)).normalized();hit,loc,no,f=body.ray_cast(v+nr*.18,-nr,distance=.36)
 if hit:path.append(tuple(loc+no*.0015))
if len(path)>2:parts.append((tube('chimpanzee lip crease',path,[(.0026,.003) for _ in path],12),2,'head'))
def uv_atlas(o,tile):
 act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.012);bpy.ops.object.mode_set(mode='OBJECT')
 col,row=tile%2,tile//2
 for loop in o.data.uv_layers.active.data:loop.uv.x=(col+.015+loop.uv.x*.97)/2;loop.uv.y=(row+.015+loop.uv.y*.97)/2
 o.data.materials.clear();o.data.materials.append(mat)
 for f in o.data.polygons:f.use_smooth=True
col=bpy.data.collections.new(aid+' original sculpt');scene.collection.children.link(col)
for lod,ratio in [('MASTER',1),('HQ',.030),('R0',.0060),('R1',.00140)]:
 obs=[]
 for original,tile,region in parts:
  claw=original.name.startswith('chimpanzee claw')
  if claw and lod in ('R0','R1'):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod!='MASTER':
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=.15 if claw else .15 if original.name.startswith('chimpanzee inner ear') and lod=='HQ' else .05 if original.name.startswith('chimpanzee inner ear') and lod=='R0' else .018 if original.name.startswith('chimpanzee inner ear') else max(.0008,ratio if region=='body' else min(.85,ratio*5));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Chimpanzee_working.blend'),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)

