"""Independent original adult FAU-000022 Tibetan yak: shaggy long straight guard-hair skirt, raised shoulders, compact bovine head and outward/upturned broad horns."""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000022';title='Yak';TAU=math.tau;scale=1.0
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(53022);N=1024;size=N//2
x,y=np.meshgrid(np.arange(size,dtype=np.float32)/size,np.arange(size,dtype=np.float32)/size)
rgb=np.ones((N,N,4),np.float32);norm=np.empty_like(rgb);norm[:]=(.5,.5,1,1)
# Natural long dark yak guard hair, leathery skin and iris reference atlases.
for idx,c in enumerate([(.087,.080,.065),(.035,.027,.022),(.006,.005,.004),(.27,.14,.047)]):
 yy,xx=divmod(idx,2);length=133 if idx==1 else 170
 hair=np.sin((x*length+.67*np.sin(y*TAU*7)+.48*np.sin(y*TAU*31+x*TAU*8))*TAU)*(0.005 if idx!=1 else .010)+np.sin((x*length*1.41+.61*np.sin(y*TAU*11))*TAU)*.004+rng.normal(0,.003,(size,size))
 broad=.015*np.sin(x*TAU*4+np.sin(y*TAU*5))+ .012*np.cos(y*TAU*8)
 data=np.clip(np.asarray(c)+hair[:,:,None]+broad[:,:,None]+rng.normal(0,.009,(size,size,1)),0,1)
 rgb[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=data
 dy,dx=np.gradient(hair);nn=np.stack([-dx*7,-dy*7,np.ones_like(dx)],axis=-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True);norm[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=nn*.5+.5
def img(name,ary,color='sRGB'):
 im=bpy.data.images.new(name,N,N,alpha=True);im.colorspace_settings.name=color;im.pixels.foreach_set(ary.reshape(-1));im.filepath_raw=str(out/(name+'.png'));im.file_format='PNG';im.save();im.pack();return im
albedo=img('yak_coat_atlas',rgb);normal=img('yak_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Yak natural coat atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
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
# Adult yak has a large high shoulder ridge, shorter muscular hindquarters and low compact head.
q,r=refine([(0,1.16,1.15),(0,.91,1.22),(0,.57,1.25),(0,.13,1.31),(0,-.30,1.42),(0,-.60,1.47),(0,-.82,1.40),(0,-1.01,1.30)],[(.17,.17),(.385,.35),(.455,.43),(.47,.45),(.49,.47),(.47,.46),(.36,.35),(.16,.16)],24)
torso=tube('continuous yak coat ribcage',q,r,112,.005)
def ss(v):
 v=max(0,min(1,v));return v*v*(3-2*v)
for v in torso.data.vertices:
 x,y,z=v.co;ax=abs(x);sx=1 if x>=0 else -1
 center=1.31-.085*y
 u=max(0,min(1,(y+1.01)/2.17));env=math.sin(math.pi*u)**.50
 # The same continuous closed ribcage surface flows into the lower long straight coat;
 # no separate curtain seam. Middle belly stays above the hair hem.
 lower=ss((center-z)/.33)*ss((ax-.065)/.17)
 ridges=.015*math.sin(y*74+sx*.67)+.008*math.sin(y*131+1.2)+.004*math.cos(y*223+sx*2.2)
 ends=.022*math.sin(y*31+sx*.9)+.014*math.sin(y*51+1.3)
 v.co.z-=env*lower*(.47+ends+ridges)
 v.co.x+=sx*env*lower*(.033+ridges*.65)
 # Coarse longitudinal guard-hair ridge extends upward gradually along the mantle.
 v.co.x+=sx*ridges*.34*env*ss((ax-.18)/.16)*ss((1.72-z)/.38)
torso.data.update()
withers=ell('yak tall front withers',(0,-.45,1.70),(.32,.36,.235),(.09,0,0),seg=64,rings=40)
furbody=join([torso,withers],'yak continuous shaggy coat volume');act(furbody);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
furbody.data.remesh_voxel_size=.011;bpy.ops.object.voxel_remesh();mod=furbody.modifiers.new('Blend shoulder and long coat root','SMOOTH');mod.factor=.36;mod.iterations=3;bpy.ops.object.modifier_apply(modifier=mod.name)
flesh.append(ell('yak long broad brisket',(0,-.72,1.12),(.31,.29,.24),(.14,0,0),seg=56,rings=34))
q,r=refine([(0,-.64,1.46),(0,-.88,1.38),(0,-1.08,1.37),(0,-1.26,1.37)],[(.32,.32),(.255,.26),(.219,.21),(.17,.16)],9);flesh.append(tube('yak short muscular neck ',q,r,64,.002))
flesh.append(ell('yak softly sloped tapered forehead',(0,-1.27,1.40),(.202,.214,.196),(.13,0,0),seg=64,rings=40))
q,r=refine([(0,-1.27,1.40),(0,-1.43,1.30),(0,-1.57,1.22),(0,-1.69,1.20)],[(.172,.158),(.147,.132),(.116,.099),(.098,.075)],8);flesh.append(tube('yak long tapered skull',q,r,56,.002))
flesh.append(ell('yak broad gray-black muzzle',(0,-1.69,1.20),(.151,.110,.084),(-.04,0,0),seg=56,rings=34))
flesh.append(ell('yak integrated jaw and chin',(0,-1.47,1.24),(.133,.192,.104),(-.24,0,0),seg=48,rings=30))
for sx in [-1,1]:
 flesh.append(ell('yak broad but compact cheek',(sx*.137,-1.32,1.31),(.101,.137,.132),(.10,0,sx*.08),seg=48,rings=32))
 flesh.append(ell('subtle yak orbital rim',(sx*.179,-1.27,1.46),(.049,.072,.046),(0,sx*.22,0),seg=40,rings=26))
 # Small outward ears with black fur, below separate horn bases.
 q,r=refine([(sx*.173,-1.115,1.43),(sx*.27,-1.06,1.39),(sx*.36,-1.02,1.40),(sx*.415,-.99,1.415)],[(.045,.040),(.072,.043),(.061,.037),(.012,.013)],6);flesh.append(tube('yak small outward rounded ear',q,r,40,.004))
 # A broad, separately rooted keratin base fully seated in the skull.
 flesh.append(ell('yak seated independent horn root',(sx*.151,-1.265,1.548),(.110,.101,.125),(0,sx*.12,0),seg=56,rings=34))
 # Independent separated tapering yak horns: outward, slightly forward, then upswept to pale tips.
 pts=[(sx*.158,-1.265,1.59),(sx*.29,-1.285,1.625),(sx*.42,-1.30,1.66),(sx*.54,-1.31,1.72),(sx*.68,-1.305,1.77),(sx*.78,-1.295,1.85),(sx*.83,-1.275,1.96),(sx*.82,-1.24,2.02)]
 rs=[(.099,.092),(.088,.083),(.074,.068),(.060,.055),(.046,.044),(.032,.030),(.019,.018),(.006,.006)]
 q,r=refine(pts,rs,8);flesh.append(tube('yak separated upward swept horn',q,r,52,.020))
 flesh.append(ell('yak shoulder muscle',(sx*.255,-.59,1.29),(.166,.22,.27),(.08,0,sx*.09),seg=56,rings=36))
 # Strong short legs with broad cloven hooves.
 pts=[(sx*.25,-.60,1.44),(sx*.345,-.57,1.13),(sx*.36,-.61,.89),(sx*.36,-.65,.67),(sx*.36,-.63,.46),(sx*.36,-.65,.25),(sx*.36,-.66,.14),(sx*.36,-.70,.095)]
 rs=[(.151,.17),(.128,.142),(.099,.107),(.073,.082),(.059,.068),(.047,.055),(.060,.073),(.080,.090)]
 q,r=refine(pts,rs,7);flesh.append(tube('yak stocky front limb',q,r,44,.003))
 flesh.append(ell('yak round croup muscle',(sx*.218,.80,1.22),(.158,.21,.22),(-.12,0,sx*.06),seg=56,rings=34))
 pts=[(sx*.22,.86,1.37),(sx*.335,.73,1.07),(sx*.35,.62,.85),(sx*.36,.81,.67),(sx*.365,.92,.52),(sx*.365,.93,.28),(sx*.365,.91,.14),(sx*.365,.87,.095)]
 rs=[(.143,.161),(.132,.148),(.084,.098),(.068,.081),(.059,.068),(.046,.055),(.061,.074),(.080,.091)]
 q,r=refine(pts,rs,7);flesh.append(tube('yak short hind limb',q,r,44,.003))
 for yy,cx in [(-.71,.36),(.87,.365)]:
  for j in [-1,1]:flesh.append(ell('yak cloven dark hoof',(sx*cx+j*.042,yy,.067),(.041,.093,.062),(.08,0,0),seg=40,rings=24))
# Beard/brisket: asymmetrical short fore-neck guard-hair locks on actual chest, integrated into source.
for sx in [-1,1]:
 for j in range(9):
  y=-.95+j*.050;rootx=sx*(.10+.018*j)
  z=1.16-.024*j
  endz=.74+.042*math.sin(j*2.2+sx*.7)+.013*j
  q,r=refine([(rootx,y,z),(rootx*1.16,y+.024,z-.14),(rootx*1.24,y+.046,endz+.085),(rootx*1.20,y+.072,endz)],[(.036,.033),(.038,.031),(.021,.018),(.007,.006)],6);flesh.append(tube('yak chest hanging tapered guard lock',q,r,20,.035))
# Broad long horse-like yak tail with thick stream of straight hair, not a cattle terminal tassel.
q,r=refine([(0,1.13,1.24),(0,1.26,1.10),(0,1.32,.91),(0,1.35,.70),(0,1.38,.47),(0,1.40,.29)],[(.066,.067),(.072,.065),(.095,.065),(.090,.055),(.058,.041),(.017,.013)],8);flesh.append(tube('long streaming yak tail',q,r,52,.075))
# Actual individual tapered tail guard-hair locks, connected to core.
for j in range(13):
 u=j*TAU/13;xx=.045*math.cos(u);yy=.037*math.sin(u)
 q,r=refine([(xx,1.34+yy,.85),(xx*1.5,1.36+yy,.63),(xx*.85,1.40+yy,.40),(xx*.65,1.42+yy,.27+.05*math.sin(j*2.3))],[(.024,.018),(.022,.016),(.013,.010),(.002,.002)],6);flesh.append(tube('long separate tail hair lock',q,r,14,.02))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.013;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Smooth yak anatomy','SMOOTH');mod.factor=.55;mod.iterations=7;bpy.ops.object.modifier_apply(modifier=mod.name)
for v in body.data.vertices:
 if v.co.z<.016:v.co.z=.016
body.data.update()
parts=[(body,0,'body'),(furbody,0,'skirt')]
for sx in [-1,1]:
 v=Vector((sx*.190,-1.29,1.445));normal=Vector((sx*.87,-.49,.035)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.33,-normal,distance=.66);assert hit,sx
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('buffalo orbital eyelid',loc+normal*.003,(.033,.006,.017),rot,36,22),2,'head'))
 parts.append((ell('dark umber iris',loc+normal*.006,(.017,.003,.014),rot,28,18),3,'head'))
 parts.append((ell('horizontal dark pupil',loc+normal*.009,(.010,.002,.008),rot,24,16),2,'head'))
 v=Vector((sx*.083,-1.785,1.215));nr=Vector((sx*.52,-.85,.04)).normalized();hit,loc,no,f=body.ray_cast(v+nr*.23,-nr,distance=.46);assert hit
 parts.append((ell('buffalo nostril',loc+nr*.002,(.027,.006,.014),Vector((0,1,0)).rotation_difference(nr).to_euler(),34,22),2,'head'))
def uv_atlas(o,tile):
 act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.012);bpy.ops.object.mode_set(mode='OBJECT')
 col,row=tile%2,tile//2
 for loop in o.data.uv_layers.active.data:loop.uv.x=(col+.015+loop.uv.x*.97)/2;loop.uv.y=(row+.015+loop.uv.y*.97)/2
 o.data.materials.clear();o.data.materials.append(mat)
 for f in o.data.polygons:f.use_smooth=True
col=bpy.data.collections.new(aid+' original sculpt');scene.collection.children.link(col)
for lod,ratio in [('MASTER',1),('HQ',.020),('R0',.0038),('R1',.00102)]:
 obs=[]
 for original,tile,region in parts:
  if lod=='R1' and region not in ('body','skirt'):continue # tiny face overlays are baked into distant mesh; avoid detached subpixel geometry
  claw=original.name.startswith('yak claw')
  if claw and lod in ('R0','R1'):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod!='MASTER':
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=.15 if claw else .15 if original.name.startswith('yak inner ear') and lod=='HQ' else .05 if original.name.startswith('yak inner ear') and lod=='R0' else .018 if original.name.startswith('yak inner ear') else max(.0008,ratio if region=='body' else ratio*.90 if region=='skirt' else min(.85,ratio*4));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Yak_working.blend'),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)
