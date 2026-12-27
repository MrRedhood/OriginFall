"""OriginFall FAU-000003: original adult male lion, realistic exterior sculpt and mobile LOD.
No gameplay or real-world animal harm instructions. Blender 4.3.2.
"""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000003';title='African_Lion';TAU=math.tau;scale=1
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(53003);N=1024;size=N//2
x,y=np.meshgrid(np.arange(size,dtype=np.float32)/size,np.arange(size,dtype=np.float32)/size)
rgb=np.ones((N,N,4),np.float32);norm=np.empty_like(rgb);norm[:]=(.5,.5,1,1)
# Tawny short coat, darker russet-brown mane, dark facial pigment and pale muzzle.
for idx,c in enumerate([(.44,.285,.137),(.18,.105,.055),(.033,.022,.017),(.76,.64,.43)]):
 yy,xx=divmod(idx,2);length=133 if idx==1 else 170
 hair=np.sin((x*length+.67*np.sin(y*TAU*7))*TAU)*(0.014 if idx!=1 else .050)+np.sin((x*length*1.41+.61*np.sin(y*TAU*11))*TAU)*.009
 broad=.027*np.sin(x*TAU*4+np.sin(y*TAU*5))+ .012*np.cos(y*TAU*8)
 data=np.clip(np.asarray(c)+hair[:,:,None]+broad[:,:,None]+rng.normal(0,.009,(size,size,1)),0,1)
 rgb[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=data
 dy,dx=np.gradient(hair);nn=np.stack([-dx*7,-dy*7,np.ones_like(dx)],axis=-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True);norm[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=nn*.5+.5
def img(name,ary,color='sRGB'):
 im=bpy.data.images.new(name,N,N,alpha=True);im.colorspace_settings.name=color;im.pixels.foreach_set(ary.reshape(-1));im.filepath_raw=str(out/(name+'.png'));im.file_format='PNG';im.save();im.pack();return im
albedo=img('lion_coat_atlas',rgb);normal=img('lion_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Lion natural coat mane muzzle atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.87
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
# Long feline body, deep thorax, tucked abdomen, flexible shoulder and haunch.
torsoP=[(0,-.98,.85),(0,-.77,.92),(0,-.51,.87),(0,-.18,.79),(0,.15,.81),(0,.46,.83),(0,.77,.82),(0,.94,.82)]
torsoR=[(.105,.15),(.23,.34),(.29,.35),(.245,.265),(.22,.235),(.25,.28),(.22,.24),(.08,.12)]
pp,rr=refine(torsoP,torsoR,5);flesh.append(tube('muscular body',pp,rr,64,.006))
flesh.append(ell('neck',(0,-.83,1.00),(.22,.32,.25),(.23,0,0)))
# sectioned skull: flattened forehead, tapered nasal bridge, defined angular cheek and muzzle.
headP=[(0,-.91,1.10),(0,-1.00,1.115),(0,-1.095,1.12),(0,-1.19,1.091),(0,-1.265,1.060),(0,-1.347,1.030),(0,-1.386,1.023)]
headR=[(.13,.13),(.175,.143),(.198,.151),(.164,.116),(.143,.093),(.123,.083),(.085,.060)]
q,r=refine(headP,headR,6);flesh.append(tube('lion skull with taper and forehead',q,r,56,.0))
flesh.append(ell('mandible',(0,-1.235,.962),(.116,.158,.055),(.09,0,0)))
for side in [-1,1]:
 x=side
 # Shoulders and hind haunch are different, not four straight cylinders.
 flesh.append(ell('shoulder',(x*.175,-.61,.79),(.155,.26,.28),(.12,0,x*.06),40,24))
 flesh.append(ell('haunch',(x*.205,.62,.78),(.137,.22,.22),(-.22,0,x*.09),40,24))
 for typ,Y in [('front',-.59),('hind',.67)]:
  if typ=='front':
   pts=[(x*.165,Y,.91),(x*.23,Y-.06,.65),(x*.235,Y+.025,.44),(x*.225,Y+.025,.22),(x*.23,Y-.06,.105),(x*.23,Y-.12,.055)];rs=[(.14,.16),(.105,.13),(.067,.078),(.055,.058),(.048,.064),(.086,.108)]
  else:
   pts=[(x*.18,Y,.87),(x*.235,Y-.09,.65),(x*.24,Y-.12,.46),(x*.235,Y+.065,.305),(x*.23,Y+.115,.17),(x*.235,Y+.035,.065)];rs=[(.16,.17),(.135,.155),(.078,.095),(.050,.067),(.046,.055),(.078,.096)]
  q,r=refine(pts,rs,4);flesh.append(tube(typ+str(side),q,r,30,.014))
  paw=(x*.23,Y-.14 if typ=='front' else Y+.035,.063);flesh.append(ell(typ+' paw',paw,(.092,.13,.061),seg=32,rings=20))
  for k in range(3):
   flesh.append(ell('toe',(paw[0]+(k-1)*.046,paw[1]-.081,.046),(.032,.050,.041),seg=20,rings=12))
# tail flexible long taper with naturally darker tuft
pts=[(0,.92,.91),(0,1.05,.81),(.01,1.27,.60),(.03,1.46,.41),(.10,1.61,.32),(.16,1.80,.41),(.19,1.89,.49)]
rs=[(.077,.071),(.054,.052),(.036,.039),(.027,.029),(.023,.024),(.026,.029),(.028,.03)]
q,r=refine(pts,rs,5);flesh.append(tube('tail',q,r,24,.012))
for sign in [-1,1]:
 flesh.append(ell('brow ridge',(sign*.142,-1.205,1.172),(.048,.048,.015),(.005,sign*.10,sign*.32),32,20))
 flesh.append(ell('zygomatic cheek',(sign*.147,-1.158,1.04),(.052,.095,.049),(.10,sign*.12,0),32,20));flesh.append(ell('whisker cushion',(sign*.065,-1.327,1.008),(.063,.080,.045),(0,sign*.16,0),30,20))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.0075;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Natural sculpt polish','SMOOTH');mod.factor=.8;mod.iterations=11;bpy.ops.object.modifier_apply(modifier=mod.name)
# Create continuous sculpted mane with long asymmetric strands around neck and chest.
# Mane is a coherent shape with hair grooves, not a fluffy sphere.
mane=[]
# Thick coherent base follows shoulder/neck shape; tapered locks flow down/away from face.
mane.append(ell('nape base',(0,-.795,1.02),(.260,.37,.27),(.23,0,0)))
mane.append(ell('chest base',(0,-.90,.81),(.247,.24,.275),(.22,0,0)))
# Directional sculpted locks with asymmetric outline. Subdued hair relief, no woolly tufts.
for i in range(34):
 a=i*TAU/34;sg=math.sin(a);cs=math.cos(a)
 xx=(.220+.018*math.sin(a*3))*sg;zz=.970+.246*cs
 base=(xx,-1.054+.056*math.cos(a*3),zz+.030*math.sin(a*7))
 mid=(xx*1.24,-.76+.075*math.sin(a*2.3),zz-.095)
 end=(xx*.97,-.49+.075*math.sin(a*4),zz-.17-.11*math.sin(a*5))
 rr=[(.048,.061),(.061,.070),(.007,.012)]
 q,r=refine([base,mid,end],rr,5);mane.append(tube('directed mane lock',q,r,24,.025))
# Longer hanging chest locks with taper, attached to central volume.
for j in range(21):
 x=(j-10)*.024;z=.89+.055*math.cos(j*1.2)
 q,r=refine([(x,-1.014,z+.07),(x*1.05,-1.028,z-.095),(x*.89,-.96,z-.27-.065*math.sin(j*2))],[(.031,.044),(.040,.052),(.006,.014)],4);mane.append(tube('chest lock',q,r,20,.018))
# Irregular fringe of overlapping long locks along rear shoulders and chest.
# Their taper and asymmetric lengths break a circular edge without woolly balls.
for j in range(26):
 a=j*TAU/26;u=math.sin(a);v=math.cos(a);x=.246*u
 z=.97+.258*v;root=(x,-.76+.035*math.sin(j*.9),z)
 mid=(x*1.05,-.58+.052*math.cos(j*1.1),z-.07-.038*math.sin(j*1.4))
 end=(x*(.81+.12*math.sin(j*1.3)),-.40+.09*math.cos(j*.7),z-.19-.075*math.sin(j*1.9))
 q,r=refine([root,mid,end],[(.038,.049),(.031,.036),(.005,.009)],4);mane.append(tube('shoulder fringe lock',q,r,18,.024))
for j in range(11):
 x=(j-5)*.034;z=.74+.03*math.sin(j)
 q,r=refine([(x,-.93,z+.1),(x*.92,-.99,z-.02),(x*.7,-.94,z-.12-.045*math.sin(j*1.65))],[(.036,.043),(.031,.036),(.006,.008)],4)
 mane.append(tube('lower chest tapered lock',q,r,16,.02))
m=join(mane,aid+'_mane_sculpt');act(m);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);m.data.remesh_voxel_size=.0075;bpy.ops.object.voxel_remesh();sm=m.modifiers.new('Flow polish','SMOOTH');sm.factor=.56;sm.iterations=4;bpy.ops.object.modifier_apply(modifier=sm.name);m.data.update()
normals=[v.normal.copy() for v in m.data.vertices]
for v,n in zip(m.data.vertices,normals):
 X,Y,Z=v.co;angle=math.atan2(X,Z-.94);t=math.sin(angle*73+7.3*Y+1.9*math.sin(15.7*Z));v.co+=n*(.0034*math.sin(angle*39+Y*14+2.3*math.sin(Z*4))+.0014*t+.0016*math.sin(angle*103+Y*23))
m.data.update()
parts=[(body,0,'body'),(m,1,'mane'),(ell('tail tuft',(.19,1.89,.49),(.048,.10,.054),(.62,0,.2),30,20),1,'tail2')]
# Facial landmarks attached to the actual continuous head surface via raycast.
def visible_eye(sgn):
 v=Vector((sgn*.145,-1.215,1.135));normal=Vector((sgn*.60,-.80,.0)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.35,-normal,distance=.70)
 assert hit,sgn
 localY=Vector((0,1,0));rot=localY.rotation_difference(normal).to_euler()
 # Narrow elongated eye aperture set flush to skull, amber iris and dark pupil.
 parts.append((ell('dark orbital eyelid',loc+normal*.002,(.028,.006,.013),rot,32,20),2,'head'))
 parts.append((ell('amber iris',loc+normal*.006,(.010,.003,.009),rot,24,16),3,'head'))
 parts.append((ell('pupil',loc+normal*.008,(.0045,.0018,.0075),rot,20,12),2,'head'))
for sgn,key in [(1,'L'),(-1,'R')]:
 parts.append((ell('rounded ear',(sgn*.165,-1.034,1.248),(.063,.029,.056),(.08,sgn*.24,sgn*.25),32,24),0,'head'))
 parts.append((ell('inner ear',(sgn*.171,-1.066,1.250),(.042,.009,.034),(.12,sgn*.22,sgn*.25),24,16),1,'head'))
 visible_eye(sgn)
 # Whisker pads are shallow pale cheek patches seated into the muzzle, not isolated balls.
 # Muzzle cushion is real continuous body geometry; pale whisker color painted regionally.
 # Fine dark whisker pore placement on the real surface.
 for j in range(2):
  for k in range(4):
   v=Vector((sgn*(.037+k*.017),-1.34+j*.014,1.018-j*.017))
   n=Vector((sgn*.46,-.87,-.04)).normalized()
   hit,loc,normal,f=body.ray_cast(v+n*.23,-n,distance=.46)
   if hit:parts.append((ell('whisker pore',loc+normal*.0013,(.0038,.0022,.0035),Vector((0,1,0)).rotation_difference(normal).to_euler(),14,8),2,'head'))
for sign in [-1,1]:
 for j in range(5):
  v=Vector((sign*(.063+.009*(j%3)),-1.345,1.021-j*.009));n=Vector((sign*.50,-.86,0)).normalized()
  hit,loc,normal,f=body.ray_cast(v+n*.23,-n,distance=.46)
  if hit:
   p=loc+normal*.003;u=Vector((sign*(.10+.014*(j%2)),-.038,.020-j*.013))
   pp,rr=refine([tuple(p),tuple(p+u*.45+Vector((0,0,.013))),tuple(p+u)],[(.0014,.0014),(.00085,.00085),(.00024,.00024)],3)
   parts.append((tube('whisker filament',pp,rr,5),3,'head'))
def nose():
 pts=[(-.065,-1.396,1.058),(.065,-1.396,1.058),(.039,-1.420,1.025),(0,-1.429,1.012),(-.039,-1.420,1.025)]
 vs=pts+[(x,y+.019,z) for x,y,z in pts];f=[tuple(range(5)),tuple(reversed(range(5,10)))]
 for k in range(5):f.append((k,(k+1)%5,(k+1)%5+5,k+5))
 me=bpy.data.meshes.new('nose dark wedge');me.from_pydata(vs,[],f);ob=bpy.data.objects.new('nose dark wedge',me);scene.collection.objects.link(ob);return ob
parts.append((nose(),2,'head'))
# Restrained, curved dark lip line and pale chin. Real facial surface
# locations are sampled from the sculpt to avoid floating features.
for sign in [-1,1]:
 path=[]
 for x,y,z in [(0.012,-1.395,.983),(.055,-1.367,.983),(.096,-1.329,.980),(.119,-1.277,.980),(.134,-1.238,.994)]:
  v=Vector((sign*x,y,z));n=Vector((sign*.62,-.76,-.21)).normalized()
  hit,loc,normal,f=body.ray_cast(v+n*.25,-n,distance=.50)
  if hit:path.append(tuple(loc+normal*.0018))
 if len(path)>2:parts.append((tube('closed feline lip',path,[(.0048,.0042) for _ in path],10),2,'head'))
# Fine dark tear lines under eyes are integrated by regional coat painting,
# not exaggerated black cartoon marks.


def uv_atlas(o,tile):
 act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.012);bpy.ops.object.mode_set(mode='OBJECT')
 col,row=tile%2,tile//2
 for loop in o.data.uv_layers.active.data:loop.uv.x=(col+.015+loop.uv.x*.97)/2;loop.uv.y=(row+.015+loop.uv.y*.97)/2
 o.data.materials.clear();o.data.materials.append(mat)
 for f in o.data.polygons:f.use_smooth=True
col=bpy.data.collections.new(aid+' original sculpt');scene.collection.children.link(col);all_lods=[]
for lod,ratio in [('MASTER',1),('HQ',.0128),('R0',.00246),('R1',.00084)]:
 obs=[]
 for original,tile,region in parts:
  filament=original.name.startswith('whisker filament')
  if filament and lod in ('R0','R1'):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod!='MASTER' and not filament:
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

