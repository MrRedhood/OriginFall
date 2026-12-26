"""Independent adult FAU-000019 rhinoceros, adult white-rhinoceros-like phenotype with square lip, two nasal horns and thick folded skin."""
import bpy,bmesh,math,sys,json
import numpy as np
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000019';title='Rhinoceros';TAU=math.tau;scale=1.0
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
rng=np.random.default_rng(53019);N=1024;size=N//2
x,y=np.meshgrid(np.arange(size,dtype=np.float32)/size,np.arange(size,dtype=np.float32)/size)
rgb=np.ones((N,N,4),np.float32);norm=np.empty_like(rgb);norm[:]=(.5,.5,1,1)
# Natural dark primate hair, leathery skin and iris reference atlases.
for idx,c in enumerate([(.087,.080,.065),(.035,.027,.022),(.006,.005,.004),(.27,.14,.047)]):
 yy,xx=divmod(idx,2);length=133 if idx==1 else 170
 # Irregular 2D micro-pore height, nonuniform field per UV tile.
 raw=rng.normal(0,1,(size,size))
 smoothraw=(raw+np.roll(raw,1,0)+np.roll(raw,-1,0)+np.roll(raw,1,1)+np.roll(raw,-1,1))/5
 speck=(rng.random((size,size))>.985).astype(np.float32)
 pore=-.022*(speck+.45*np.roll(speck,1,0)+.45*np.roll(speck,-1,0)+.45*np.roll(speck,1,1)+.45*np.roll(speck,-1,1))
 hair=.014*smoothraw+pore
 broad=.018*np.sin(x*TAU*17+np.sin(y*TAU*11))+.012*np.cos(y*TAU*23+x*TAU*13)
 modulation=np.clip((.84 if idx==0 else .97)+hair*2.2+broad*(1 if idx==0 else .30),.68,1)
 data=np.repeat(modulation[:,:,None],3,axis=2)
 rgb[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=data
 dy,dx=np.gradient(hair);nn=np.stack([-dx*16,-dy*16,np.ones_like(dx)],axis=-1);nn/=np.linalg.norm(nn,axis=-1,keepdims=True);norm[yy*size:(yy+1)*size,xx*size:(xx+1)*size,:3]=nn*.5+.5
def img(name,ary,color='sRGB'):
 im=bpy.data.images.new(name,N,N,alpha=True);im.colorspace_settings.name=color;im.pixels.foreach_set(ary.reshape(-1));im.filepath_raw=str(out/(name+'.png'));im.file_format='PNG';im.save();im.pack();return im
albedo=img('rhinoceros_coat_atlas',rgb);normal=img('rhinoceros_coat_normal',norm,'Non-Color')
mat=bpy.data.materials.new('Rhinoceros natural coat atlas');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.84
tex=nodes.new('ShaderNodeTexImage');tex.image=albedo;links.new(tex.outputs['Color'],p.inputs['Base Color']);texn=nodes.new('ShaderNodeTexImage');texn.image=normal;nm=nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.58;links.new(texn.outputs['Color'],nm.inputs['Color']);links.new(nm.outputs['Normal'],p.inputs['Normal'])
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
# Adult white rhinoceros representative: massive long rounded torso, high shoulder and sloping croup.
q,r=refine([(0,1.39,1.15),(0,1.15,1.29),(0,.76,1.38),(0,.25,1.40),(0,-.28,1.46),(0,-.74,1.49),(0,-1.05,1.40),(0,-1.23,1.28)],[(.16,.20),(.42,.42),(.52,.52),(.59,.57),(.60,.59),(.53,.63),(.38,.46),(.20,.25)],7);flesh.append(tube('massive rhinoceros torso',q,r,84,.004))
flesh.append(ell('strong white rhino nuchal shoulder hump',(0,-.79,1.85),(.34,.38,.20),(.12,0,0),seg=56,rings=34))
# Short strong neck descends from high nuchal hump; characteristic folded shoulder transition.
q,r=refine([(0,-.84,1.53),(0,-1.04,1.40),(0,-1.24,1.27),(0,-1.42,1.18)],[(.42,.41),(.375,.37),(.30,.31),(.23,.25)],7);flesh.append(tube('low broad rhino neck',q,r,64,.006))
# Long low skull: squared grazing lip and a broad concave nasal ridge.
q,r=refine([(0,-1.35,1.20),(0,-1.56,1.10),(0,-1.77,1.00),(0,-1.99,.92),(0,-2.19,.865)],[(.25,.27),(.235,.23),(.21,.195),(.20,.15),(.19,.11)],7);flesh.append(tube('elongated rhino skull',q,r,64,.004))
flesh.append(square_lip('broad square grazing lip',(0,-2.18,.85),(.285,.172,.092)))
flesh.append(ell('heavy rhino lower mandible',(0,-1.91,.86),(.224,.305,.111),(-.17,0,0),seg=56,rings=34))
for sx in [-1,1]:
 flesh.append(ell('broad cheek masseter',(sx*.143,-1.54,1.00),(.112,.224,.18),(.06,0,sx*.04),seg=48,rings=32))
 flesh.append(ell('small deep orbital ridge',(sx*.205,-1.47,1.19),(.056,.092,.050),(0,sx*.20,0),seg=40,rings=24))
 # Large upright leaf-like ears, behind eyes and horns.
 flesh.append(ear_cup('rhino integrated concave pinna',sx))
 # Thick short limbs with embedded upper origin and three splayed toes.
 for label,yy,cx,topz in [('front',-.93,.405,1.37),('hind',1.02,.43,1.31)]:
  if label=='front':
   pts=[(sx*.24,yy,topz),(sx*.39,yy+.035,1.11),(sx*cx,yy-.05,.84),(sx*(cx+.01),yy-.03,.55),(sx*(cx+.012),yy-.025,.30),(sx*(cx+.01),yy-.07,.14)]
   rs=[(.192,.207),(.192,.204),(.145,.153),(.105,.120),(.085,.100),(.143,.165)]
  else:
   pts=[(sx*.24,yy,topz),(sx*.37,yy-.11,1.04),(sx*.42,yy-.20,.77),(sx*.445,yy+.035,.55),(sx*.445,yy+.04,.30),(sx*.445,yy-.02,.14)]
   rs=[(.194,.205),(.185,.198),(.145,.159),(.108,.126),(.082,.100),(.144,.165)]
  q,r=refine(pts,rs,7);flesh.append(tube('thick rhino pillar limb',q,r,44,.004))
  flesh.append(ell('wide three-toed rhino foot',(sx*(cx+.01),yy-.075,.096),(.157,.194,.087),seg=48,rings=28))
  for j in [-1,0,1]:
   xx=sx*(cx+.01)+j*.094;ytoe=yy-.197+.020*abs(j)
   flesh.append(ell('three broad rhino toes',(xx,ytoe,.075),(.056,.092,.063),seg=30,rings=20))
# Two nasal keratin horns: anterior long curved horn, posterior shorter robust horn.
q,r=refine([(0,-1.98,1.04),(0,-2.005,1.18),(0,-1.975,1.34),(0,-1.927,1.51),(0,-1.86,1.68),(0,-1.78,1.79)],[(.114,.123),(.104,.109),(.084,.086),(.061,.066),(.037,.038),(.007,.008)],7);flesh.append(tube('large curved anterior rhino horn',q,r,48,.022))
q,r=refine([(0,-1.63,1.25),(0,-1.63,1.37),(0,-1.60,1.48),(0,-1.57,1.58)],[(.087,.088),(.072,.077),(.046,.048),(.007,.008)],6);flesh.append(tube('shorter posterior rhino horn',q,r,40,.020))
# Short slender tail with dark coarse small tassel (not elephant-like).
q,r=refine([(0,1.36,1.28),(0,1.49,1.14),(0,1.54,.95),(0,1.55,.75)],[(.053,.053),(.039,.041),(.027,.028),(.014,.016)],6);flesh.append(tube('tapered rhino tail',q,r,34,.004))
flesh.append(ell('small dark tail tassel',(0,1.56,.73),(.038,.042,.085),(.15,0,0),seg=36,rings=22))
body=join(flesh,aid+'_body_sculpt');act(body);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);body.data.remesh_voxel_size=.015;bpy.ops.object.voxel_remesh();mod=body.modifiers.new('Smooth rhino anatomy','SMOOTH');mod.factor=.55;mod.iterations=7;bpy.ops.object.modifier_apply(modifier=mod.name)
# Anatomical embossed skin folds (not exaggerated shell armour). Modulate primarily shoulder/neck and flank.
cached_normals=[v.normal.copy() for v in body.data.vertices]
for v,normal in zip(body.data.vertices,cached_normals):
 x,y,z=v.co
 if z<.013:v.co.z=.013
 if abs(x)>.20 and .53<z<1.89 and -1.34<y<1.18:
  side=min(1,max(0,(abs(x)-.20)/.20));edge=min(1,max(0,(z-.53)/.22),max(0,(1.89-z)/.20))
  neck=.025*math.exp(-((y+.90+.10*(z-1.20))/.052)**2)-.019*math.exp(-((y+.96+.11*(z-1.15))/.036)**2)+.019*math.exp(-((y+1.13+.14*(z-1.13))/.054)**2)-.013*math.exp(-((y+1.17+.12*(z-1.13))/.033)**2)
  flank=.004*math.exp(-((y-.74+.13*(z-.97))/.082)**2)-.003*math.exp(-((y-.65+.10*(z-.95))/.048)**2)+.002*np.sin(19*y+7*z+math.sin(z*8))
  v.co+=normal*(side*edge*(neck+flank))
body.data.update();parts=[(body,0,'body')]
for sx in [-1,1]:
 v=Vector((sx*.225,-1.50,1.176));normal=Vector((sx*.88,-.47,.09)).normalized()
 hit,loc,n,face=body.ray_cast(v+normal*.31,-normal,distance=.62);assert hit,sx
 rot=Vector((0,1,0)).rotation_difference(normal).to_euler()
 parts.append((ell('deep small rhino eyelid',loc+normal*.003,(.032,.010,.022),rot,36,24),2,'head'))
 parts.append((ell('rhino dark umber iris',loc+normal*.012,(.015,.005,.015),rot,28,18),3,'head'))
 parts.append((ell('rhino dark pupil',loc+normal*.016,(.008,.003,.009),rot,24,16),2,'head'))
 v=Vector((sx*.124,-2.29,.875));nr=Vector((sx*.46,-.86,.18)).normalized();hit,loc,no,f=body.ray_cast(v+nr*.22,-nr,distance=.44);assert hit
 parts.append((ell('rhino nostril slit',loc+nr*.002,(.031,.009,.016),Vector((0,1,0)).rotation_difference(nr).to_euler(),34,24),2,'head'))
for sx in [-1,1]:
 path=[]
 for xx,yy,zz in [(0,-2.35,.80),(.075,-2.31,.795),(.135,-2.25,.793),(.186,-2.17,.798),(.202,-2.07,.81)]:
  v=Vector((sx*xx,yy,zz));nr=Vector((sx*.76,-.56,-.12)).normalized();hit,loc,no,f=body.ray_cast(v+nr*.24,-nr,distance=.48)
  if hit:path.append(tuple(loc+no*.002))
 if len(path)>2:parts.append((tube('rhino square mouth seam',path,[(.004,.004) for _ in path],12),2,'head'))
def uv_atlas(o,tile):
 act(o);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.012);bpy.ops.object.mode_set(mode='OBJECT')
 col,row=tile%2,tile//2
 for loop in o.data.uv_layers.active.data:loop.uv.x=(col+.015+loop.uv.x*.97)/2;loop.uv.y=(row+.015+loop.uv.y*.97)/2
 o.data.materials.clear();o.data.materials.append(mat)
 for f in o.data.polygons:f.use_smooth=True
col=bpy.data.collections.new(aid+' original sculpt');scene.collection.children.link(col)
for lod,ratio in [('MASTER',1),('HQ',.0305),('R0',.0057),('R1',.00155)]:
 obs=[]
 for original,tile,region in parts:
  if lod=='R1' and region!='body':continue # tiny face overlays are baked into distant mesh; avoid detached subpixel geometry
  claw=original.name.startswith('rhinoceros claw')
  if claw and lod in ('R0','R1'):continue
  o=original.copy();o.data=original.data.copy();scene.collection.objects.link(o);act(o)
  if lod!='MASTER':
   mod=o.modifiers.new('Silhouette preserving LOD','DECIMATE');mod.ratio=.15 if claw else .15 if original.name.startswith('rhinoceros inner ear') and lod=='HQ' else .05 if original.name.startswith('rhinoceros inner ear') and lod=='R0' else .018 if original.name.startswith('rhinoceros inner ear') else max(.0008,ratio if region in ('body','jaw') else min(.85,ratio*3.2));bpy.ops.object.modifier_apply(modifier=mod.name)
  uv_atlas(o,tile);g=o.vertex_groups.new(name='_region_'+region);g.add(list(range(len(o.data.vertices))),1,'REPLACE');obs.append(o)
 mesh=join(obs,aid+'_'+lod);act(mesh);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 for v in mesh.data.vertices:v.co*=scale
 mesh.data.validate(verbose=False,clean_customdata=False);mesh.data.update()
 for c in list(mesh.users_collection):c.objects.unlink(mesh)
 col.objects.link(mesh);mesh.hide_set(lod!='MASTER');mesh.hide_render=lod!='MASTER';mesh.data.calc_loop_triangles();print('LOD',lod,len(mesh.data.loop_triangles),len(mesh.data.vertices),flush=True)
for original,_,_ in parts:bpy.data.objects.remove(original,do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Rhinoceros_working.blend'),compress=True)
print('SCULPT_SOURCE_READY',aid,flush=True)
