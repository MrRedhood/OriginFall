"""Independent adult FAU-000021 dromedary, adult Arabian dromedary with one hump, arched neck, padded toes and long eyelashes."""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000021';title='Dromedary';TAU=math.tau;scale=1.0
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(53021);N=1024;size=N//2
x,y=np.meshgrid(np.arange(size,dtype=np.float32)/size,np.arange(size,dtype=np.float32)/size)
rgb=np.ones((N,N,4),np.float32);norm=np.empty_like(rgb);norm[:]=(.5,.5,1,1)
# Short sand-colored guard hair, leathery skin and iris reference atlases.
for idx,c in enumerate([(.087,.080,.065),(.035,.027,.022),(.006,.005,.004),(.27,.14,.047)]):
 yy,xx=divmod(idx,2);length=133 if idx==1 else 170
 # Irregular fine short guard hair, anisotropic texture without wide repeated stripes.
 raw=rng.normal(0,1,(size,size));smoothraw=(raw+np.roll(raw,1,0)+np.roll(raw,-1,0)+np.roll(raw,2,0)+np.roll(raw,-2,0))/5
 strand=.012*np.sin(x*TAU*171+.61*np.sin(y*TAU*13)+.35*np.cos(y*TAU*29+x*TAU*11))
 hair=.013*smoothraw+strand
 broad=.016*np.sin(x*TAU*11+np.sin(y*TAU*7))+.011*np.cos(y*TAU*17+x*TAU*13)
 modulation=np.clip((.87 if idx==0 else .97)+hair*1.9+broad*(1 if idx==0 else .3),.72,1)
 data=np.repeat(modulation[:,:,None],3,axis=2)
 rgb[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=data
 dy,dx=np.gradient(hair);nn=np.stack([-dx*13,-dy*13,np.ones_like(dx)],axis=-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True);norm[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=nn*.5+.5
def img(name,ary,color='sRGB'):
 im=bpy.data.images.new(name,N,N,alpha=True);im.colorspace_settings.name=color;im.pixels.foreach_set(ary.reshape(-1));im.filepath_raw=str(out/(name+'.png'));im.file_format='PNG';im.save();im.pack();return im
albedo=img('dromedary_coat_atlas',rgb);normal=img('dromedary_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Dromedary natural coat atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.86
tex=nodes.new('ShaderNodeTexImage');tex.image=albedo;links.new(tex.outputs['Color'],p.inputs['Base Color']);texn=nodes.new('ShaderNodeTexImage');texn.image=normal;nm=nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.42;links.new(texn.outputs['Color'],nm.inputs['Color']);links.new(nm.outputs['Normal'],p.inputs['Normal'])
def smooth01(t):
 t=max(0,min(1,t));return t*t*(3-2*t)
def morph(v):
 # Lengthen upright neck independently of Bactrian; head rises and draws back under the skull.
 x,y,z=v; t=smooth01((-y-1.05)/.60)*smooth01((z-1.55)/.60)
 return Vector((x,y+.025*t,z+.265*t))
def act(o):
 bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
def ell(name,c,s,rot=(0,0,0),seg=48,rings=28):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=seg,ring_count=rings,location=c);o=bpy.context.object;o.name=name;o.scale=s;o.rotation_euler=rot;bpy.ops.object.transform_apply(location=False,rotation=True,scale=True);return o
def square_lip(name,c,scale):
 o=ell(name,c,scale,seg=60,rings=38)
 for v in o.data.vertices:
  for j,a in enumerate(scale):
   q=v.co[j]/a
   v.co[j]=a*math.copysign(abs(q)**(.64 if j!=2 else .83),q)
 o.data.update();return o
def ear_cup(name,sx):
 # Closed thin pinna, broad leaf-like shape with concave forward-facing shell and subtle rolled rim.
 verts=[];faces=[];rows=21;cols=25
 for side in (0,1):
  for j in range(rows):
   t=j/(rows-1);w=.065*(1-t)+.012*t+.078*math.sin(math.pi*t)
   px=sx*(.18+.113*t);py=-1.49+.105*t;pz=1.40+.33*t
   for k in range(cols):
    u=-1+2*k/(cols-1);rim=(1-u*u)*math.sin(math.pi*t)
    # Front center curves inward (toward back), while edges roll outward.
    yy=py+(.022 if side else -.024)+(.022*rim if side==0 else .006*rim)-.012*u*sx*math.sin(math.pi*t)
    verts.append((px+u*w,yy,pz+.026*rim))
 n=rows*cols
 for side in (0,1):
  off=side*n
  for j in range(rows-1):
   for k in range(cols-1):
    q=(off+j*cols+k,off+j*cols+k+1,off+(j+1)*cols+k+1,off+(j+1)*cols+k)
    faces.append(q if side==0 else tuple(reversed(q)))
 boundary=list(range(cols))+[j*cols+cols-1 for j in range(1,rows)]+list(range((rows-1)*cols+cols-2,(rows-1)*cols-1,-1))+[j*cols for j in range(rows-2,0,-1)]
 for j,a in enumerate(boundary):
  b=boundary[(j+1)%len(boundary)];faces.append((a,b,b+n,a+n))
 m=bpy.data.meshes.new(name);m.from_pydata(verts,[],faces);m.update();o=bpy.data.objects.new(name,m);scene.collection.objects.link(o);return o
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
# Adult Arabian dromedary: slim elongated barrel, pronounced single dorsal hump,
# with the shoulder slope steeper than the long croup-facing slope.
q,r=refine([(0,1.25,1.55),(0,1.05,1.59),(0,.67,1.64),(0,.22,1.67),(0,-.25,1.69),(0,-.73,1.70),(0,-1.03,1.65)],[(.13,.16),(.26,.26),(.35,.33),(.38,.36),(.37,.35),(.30,.28),(.13,.16)],18)
torso=tube('one-hump Arabian dromedary ribcage',q,r,104,.005)
for v in torso.data.vertices:
 x,y,z=v.co
 center=1.67+.025*math.cos(y*3)
 f=max(0,min(1,(z-center)/.285));f=f*f*(3-2*f)
 width=.37 if y<-.14 else .58
 bump=.52*math.exp(-((y+.14)/width)**2)
 v.co.z+=bump*f
 v.co.x+=.025*math.exp(-((y+.14)/.52)**2)*f*f
torso.data.update();flesh.append(torso)
# Long elegant S-shaped neck extends forward, then rises before the elongated small head.
q,r=refine([(0,-.83,1.69),(0,-1.00,1.76),(0,-1.20,1.87),(0,-1.42,2.04),(0,-1.53,2.28),(0,-1.60,2.46)],[(.25,.27),(.218,.222),(.168,.188),(.137,.151),(.119,.133),(.110,.115)],7);flesh.append(tube('dromedary elongated curved neck',q,r,64,.004))
# Fine hard head profile: small elongate skull, pronounced but not bulbous cheek, cleft upper lip.
flesh.append(ell('dromedary cranial skull',(0,-1.66,2.47),(.139,.172,.168),(.10,0,0),seg=60,rings=36))
q,r=refine([(0,-1.68,2.46),(0,-1.84,2.40),(0,-2.00,2.31),(0,-2.105,2.282)],[(.116,.127),(.103,.105),(.090,.089),(.075,.071)],7);flesh.append(tube('dromedary sloped narrow muzzle',q,r,52,.003))
# Split upper lip visible as two offset lobes with narrow central division.
for sx in [-1,1]:
 flesh.append(ell('dromedary split lip lobe',(sx*.052,-2.14,2.255),(.058,.095,.048),(.02,0,sx*.045),seg=46,rings=28))
 flesh.append(ell('dromedary cheek masseter',(sx*.087,-1.73,2.36),(.058,.112,.086),(.10,0,sx*.06),seg=48,rings=30))
 flesh.append(ell('dromedary orbital bony arch',(sx*.128,-1.70,2.51),(.039,.066,.040),(0,sx*.21,0),seg=40,rings=24))
 # Short rounded upright pointed ears, slightly rearward.
 q,r=refine([(sx*.103,-1.55,2.55),(sx*.147,-1.485,2.60),(sx*.190,-1.465,2.621),(sx*.219,-1.45,2.642)],[(.041,.034),(.055,.038),(.045,.030),(.012,.012)],6);flesh.append(tube('small dromedary ear',q,r,36,.004))
 # Long thin yet powerful ungulate forelegs, high shoulder and knee callosity.
 pts=[(sx*.18,-.78,1.68),(sx*.26,-.76,1.37),(sx*.28,-.79,1.02),(sx*.282,-.83,.76),(sx*.284,-.80,.48),(sx*.285,-.81,.25),(sx*.285,-.85,.14)]
 rs=[(.130,.146),(.103,.112),(.067,.076),(.058,.069),(.038,.046),(.032,.039),(.075,.091)]
 q,r=refine(pts,rs,7);flesh.append(tube('long dromedary forelimb',q,r,44,.003))
 flesh.append(ell('oval callused frontal knee',(sx*.283,-.885,.779),(.052,.039,.085),(.08,0,0),seg=36,rings=24))
 # Hind limbs with natural rearward hock and long metatarsals.
 pts=[(sx*.19,.86,1.63),(sx*.259,.71,1.30),(sx*.28,.58,.99),(sx*.29,.82,.74),(sx*.297,.94,.55),(sx*.298,.94,.28),(sx*.30,.89,.14)]
 rs=[(.150,.174),(.113,.129),(.076,.091),(.060,.072),(.042,.052),(.034,.041),(.076,.092)]
 q,r=refine(pts,rs,7);flesh.append(tube('dromedary curved hindlimb',q,r,44,.003))
 # Two broad splayed padded weight-bearing toes, not narrow hard cloven hooves.
 for yy,cx in [(-.86,.285),(.87,.30)]:
  flesh.append(ell('broad dromedary plantar pad',(sx*cx,yy-.045,.078),(.109,.160,.051),(.05,0,0),seg=44,rings=26))
  for j in [-1,1]:
   flesh.append(ell('dromedary two splayed digits',(sx*cx+j*.057,yy-.144,.069),(.059,.097,.048),(.02,0,j*.08),seg=34,rings=22))
# Lower jaw is small integrated masseter/mandible (modest chewing bone).
flesh.append(ell('elongated lower dromedary jaw',(0,-1.90,2.283),(.075,.220,.061),(-.20,0,0),seg=50,rings=28))
flesh.append(ell('continuous dromedary jaw hinge',(0,-1.747,2.306),(.105,.107,.090),(-.17,0,0),seg=46,rings=28))
# Short desert coat and a restrained darker nape ridge, no thick hanging Bactrian throat mane.
q,r=refine([(0,-1.48,2.15),(0,-1.43,2.29),(0,-1.41,2.39),(0,-1.48,2.48)],[(.052,.035),(.073,.046),(.061,.038),(.025,.026)],5);flesh.append(tube('dromedary restrained nape ridge',q,r,32,.012))
# Tail hangs from croup with long dark tuft.
q,r=refine([(0,1.18,1.63),(0,1.29,1.43),(0,1.33,1.19),(0,1.35,.95),(0,1.38,.72)],[(.048,.051),(.038,.042),(.030,.032),(.025,.027),(.015,.017)],6);flesh.append(tube('dromedary slender tail',q,r,36,.003))
flesh.append(ell('dromedary long dark tail brush',(0,1.39,.68),(.037,.043,.142),(.20,0,0),seg=42,rings=28))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.013;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Smooth dromedary anatomy','SMOOTH');mod.factor=.53;mod.iterations=7;bpy.ops.object.modifier_apply(modifier=mod.name)
for v in body.data.vertices:
 if v.co.z<.012:v.co.z=.012
body.data.update();parts=[(body,0,'body')]
for sx in [-1,1]:
 # Actual long eyelashes as subtle tapered lashes along upper orbital edge, only source/HQ/R0.
 v=Vector((sx*.137,-1.74,2.49));normal=Vector((sx*.87,-.49,.09)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.27,-normal,distance=.54);assert hit,sx
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('dromedary dark upper orbital lid',loc+normal*.001,(.033,.004,.015),rot,36,24),2,'head'))
 parts.append((ell('dromedary dark brown iris',loc+normal*.004,(.017,.003,.012),rot,28,18),3,'head'))
 parts.append((ell('dromedary dark elliptical pupil',loc+normal*.006,(.011,.002,.008),rot,24,16),2,'head'))
 tangent=normal.cross(Vector((0,0,1))).normalized()
 for j in range(9):
  u=(j-4)/4;base=loc+normal*.003+tangent*(u*.025)+Vector((0,0,.011*(1-.35*u*u)))
  end=base+normal*(.010+.003*(1-u*u))+tangent*(.005*u)+Vector((0,0,.006+.004*(1-u*u)))
  q,r=refine([tuple(base),tuple(base.lerp(end,.55)+Vector((0,0,.003))),tuple(end)],[(.0015,.0015),(.0010,.0010),(.00028,.00030)],3);parts.append((tube('dromedary upper eyelash',q,r,10),2,'head'))
 v=Vector((sx*.051,-2.224,2.276));nr=Vector((sx*.44,-.87,.21)).normalized();hit,loc,no,f=body.ray_cast(v+nr*.19,-nr,distance=.38);assert hit
 parts.append((ell('dromedary nostril slit',loc+nr*.001,(.021,.005,.010),Vector((0,1,0)).rotation_difference(nr).to_euler(),30,20),2,'head'))
 # Distinct cleft lip seam follows forward center.
path=[]
for yy,zz in [(-2.242,2.265),(-2.228,2.247),(-2.208,2.228)]:
 v=Vector((0,yy,zz));nr=Vector((0,-1,-.12)).normalized();hit,loc,no,f=body.ray_cast(v+nr*.14,-nr,distance=.28)
 if hit:path.append(tuple(loc+no*.001))
if len(path)>2:parts.append((tube('dromedary divided upper lip seam',path,[(.003,.003) for _ in path],12),2,'head'))
def uv_atlas(o,tile):
 act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.012);bpy.ops.object.mode_set(mode='OBJECT')
 col,row=tile%2,tile//2
 for loop in o.data.uv_layers.active.data:loop.uv.x=(col+.015+loop.uv.x*.97)/2;loop.uv.y=(row+.015+loop.uv.y*.97)/2
 o.data.materials.clear();o.data.materials.append(mat)
 for f in o.data.polygons:f.use_smooth=True
col=bpy.data.collections.new(aid+' original sculpt');scene.collection.children.link(col)
for lod,ratio in [('MASTER',1),('HQ',.033),('R0',.0062),('R1',.00155)]:
 obs=[]
 for original,tile,region in parts:
  if lod=='R1' and region!='body':continue # tiny face overlays are baked into distant mesh; avoid detached subpixel geometry
  claw=original.name.startswith('dromedary claw')
  if claw and lod in ('R0','R1'):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod!='MASTER':
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=.15 if claw else .15 if original.name.startswith('dromedary inner ear') and lod=='HQ' else .05 if original.name.startswith('dromedary inner ear') and lod=='R0' else .018 if original.name.startswith('dromedary inner ear') else max(.0008,ratio if region in ('body','jaw') else min(.85,ratio*3.0));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co=morph(v.co)*scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Dromedary_working.blend'),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)
