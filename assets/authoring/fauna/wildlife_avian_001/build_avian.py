import bpy,math,random,json,os,hashlib
from mathutils import Vector
from math import sin,cos,pi,sqrt
OUT=os.path.dirname(os.path.abspath(__file__))
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
# x is forward, y lateral, z height. Measurements in metres; shapes are normalized
# by species-specific body height, not uniform in-game scaled toys.
SPECS=[
("Vulture — real adult wildlife visual","vulture",.82,(.47,.285,.26,.54),(.31,.75,.47,1.00),(.117,.097,.122),(.27,.21,.14),(.16,.13,.09),(.085,.073,.055),(.48,.39,.25),(.50,.45,.35),"long","vulture"),
("Eagle — real adult wildlife visual","eagle",.77,(.43,.26,.29,.52),(.28,.73,.40,.93),(.15,.115,.15),(.26,.17,.095),(.18,.13,.075),(.08,.06,.04),(.63,.44,.15),(.58,.41,.15),"long","raptor"),
("Falcon — real adult wildlife visual","falcon",.46,(.37,.175,.22,.51),(.25,.67,.36,.84),(.132,.10,.135),(.28,.32,.36),(.19,.235,.27),(.085,.10,.12),(.48,.39,.23),(.64,.48,.22),"long","falcon"),
("Owl — real adult wildlife visual","owl",.47,(.28,.275,.33,.51),(.11,.77,.23,.90),(.205,.18,.18),(.39,.29,.18),(.31,.26,.19),(.13,.12,.10),(.45,.36,.20),(.54,.42,.29),"short","owl"),
("Raven — real adult wildlife visual","raven",.53,(.43,.205,.25,.55),(.25,.73,.44,.96),(.132,.11,.135),(.045,.050,.055),(.067,.069,.072),(.024,.027,.029),(.10,.095,.083),(.10,.10,.095),"long","raven"),
("Parrot — real adult wildlife visual","parrot",.39,(.29,.19,.28,.62),(.18,.81,.33,1.02),(.15,.125,.16),(.22,.47,.14),(.16,.36,.18),(.065,.21,.10),(.43,.35,.24),(.25,.27,.23),"parrot","parrot"),
("Toucan — real adult wildlife visual","toucan",.50,(.38,.20,.259,.51),(.28,.73,.43,.86),(.137,.11,.135),(.065,.065,.061),(.085,.08,.07),(.03,.032,.03),(.73,.43,.09),(.35,.35,.35),"long","toucan"),
("Hummingbird — real adult wildlife visual","hummingbird",.095,(.24,.125,.165,.29),(.19,.42,.28,.57),(.112,.095,.105),(.22,.45,.29),(.15,.28,.21),(.07,.18,.11),(.13,.12,.10),(.23,.20,.17),"long","hummingbird"),
("Woodpecker — real adult wildlife visual","woodpecker",.24,(.31,.17,.26,.60),(.22,.81,.40,1.01),(.12,.10,.12),(.22,.21,.17),(.14,.15,.13),(.08,.085,.075),(.30,.29,.24),(.39,.34,.28),"long","woodpecker"),
("Swan — real adult wildlife visual","swan",1.05,(.48,.27,.24,.39),(.35,.84,.40,1.17),(.105,.088,.110),(.80,.80,.76),(.73,.73,.69),(.58,.58,.55),(.72,.42,.13),(.21,.21,.19),"goose","webbed"),
("Flamingo — real adult wildlife visual","flamingo",1.10,(.34,.18,.17,.68),(.25,1.02,.40,1.29),(.085,.075,.092),(.74,.48,.44),(.68,.34,.33),(.11,.11,.10),(.61,.40,.35),(.63,.34,.34),"short","flamingo"),
("Pelican — real adult wildlife visual","pelican",1.03,(.46,.255,.25,.52),(.30,.85,.46,1.03),(.13,.10,.13),(.72,.71,.64),(.49,.47,.40),(.25,.24,.19),(.70,.51,.25),(.47,.39,.29),"goose","pelican"),
("Seagull — real adult wildlife visual","seagull",.46,(.42,.20,.25,.55),(.25,.76,.43,.94),(.13,.105,.125),(.79,.79,.74),(.45,.47,.48),(.075,.075,.068),(.70,.52,.21),(.60,.43,.32),"pigeon","webbed"),
("Penguin — real adult wildlife visual","penguin",.71,(.25,.215,.43,.49),(.07,.87,.15,1.03),(.13,.112,.14),(.08,.09,.085),(.07,.08,.08),(.03,.04,.04),(.48,.28,.09),(.22,.22,.19),"short","penguin"),
]
ids=[57,58,59,60,61,63,64,65,66,67,70,71,72,74]
MAT=bpy.data.materials.new("OriginFall avian palette");MAT.use_nodes=True
n=MAT.node_tree.nodes.new('ShaderNodeVertexColor');n.layer_name='AnimalTint'
p=MAT.node_tree.nodes.get('Principled BSDF');MAT.node_tree.links.new(n.outputs['Color'],p.inputs['Base Color']);p.inputs['Roughness'].default_value=.71
# Original procedural feather detail baked once into a 512px atlas; the lower
# 3/4 carries staggered feather coverts, upper right is a neutral swatch for beaks/eyes/feet.
SIZE=512
from array import array
px=array('f')
for yy in range(SIZE):
 for xx in range(SIZE):
  if xx>416 or yy>416: shade=1.
  elif xx>290:shade=.89+.035*sin(xx*2.91+yy*.76)+.035*sin(yy*2.14+xx*.49)+.02*cos(xx*4.61+yy*2.24)
  else:
   uy=yy/11.;irow=int(uy); fy=uy-irow
   ux=xx/8.+.5*(irow%2);icol=int(ux);fx=(ux-icol)-.5
   feather=.49*(math.sin(pi*(.16+.80*fy))**.65)
   edge=math.exp(-((abs(fx)-feather)/.045)**2)
   shaft=math.exp(-(fx/.032)**2)
   barb=.5+.5*sin(2*pi*(8*fy-3.1*abs(fx)+.28*sin(icol+irow*7)))
   mott=.5+.5*sin(2.87*icol+1.67*irow)
   shade=max(.55,min(1.,.89+.065*mott-.065*edge+.045*shaft-.065*barb+.035*cos(12*fx+9*fy)))
  px.extend((shade,shade,shade,1.))
detail_img=bpy.data.images.new('OriginFall feather relief atlas',width=SIZE,height=SIZE,alpha=False);detail_img.pixels.foreach_set(px);detail_img.pack()
tx=MAT.node_tree.nodes.new('ShaderNodeTexImage');tx.image=detail_img;tx.label='Baked feather barb detail'
mix=MAT.node_tree.nodes.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.inputs[0].default_value=1.
MAT.node_tree.links.new(n.outputs['Color'],mix.inputs[1]);MAT.node_tree.links.new(tx.outputs['Color'],mix.inputs[2]);MAT.node_tree.links.new(mix.outputs['Color'],p.inputs['Base Color'])
p.inputs['Roughness'].default_value=.82
def clamp(a):return min(1,max(0,a))
def rgb(base,k):return tuple(clamp(x*k) for x in base)+(1,)
def blend(a,b,t):return tuple(a[i]*(1-t)+b[i]*t for i in range(3))
def v(x):return Vector(x)
class Builder:
 def __init__(self,scale,level,kind):
  self.scale=scale;self.level=level;self.kind=kind;self.vs=[];self.fs=[];self.cs=[];self.weights=[]
  self.sides=[5,6,9,18][level];self.rings=[3,3,5,12][level]
 def add(self,verts,faces,colors,bone):
  offset=len(self.vs);self.vs += [tuple(v(p)*self.scale) for p in verts];self.fs += [tuple(offset+i for i in f) for f in faces];self.cs+=colors;self.weights += [bone]*len(verts)
 def ell(self,c,sc,col,bone,rot=0,detail=0,pattern=None):
  # Closed longitude/latitude mesh with shared poles, no degenerate triangles.
  n=max(5,self.sides+detail);m=max(3,self.rings+detail//2);vs=[(0,0,sc[2])];fs=[];cs=[rgb(col,1.06)]
  for j in range(1,m):
   theta=pi*j/m
   for i in range(n):
    phi=2*pi*i/n
    x=sc[0]*sin(theta)*cos(phi);y=sc[1]*sin(theta)*sin(phi);z=sc[2]*cos(theta)
    vs.append((x,y,z));k=.91+.18*sin(3*phi+5*theta)*cos(2*theta)+.12*cos(7*phi+11*theta)
    base=col
    if pattern=='bars':base=blend(col,tuple(a*.38 for a in col),.70 if sin(9*theta+2*phi)>.3 else .03)
    if pattern=='spots':base=blend(col,(.79,.79,.74),.83 if cos(5*theta)*cos(5*phi)>.56 else 0)
    if pattern=='mottled':base=blend(col,tuple(a*.48 for a in col),.48 if sin(9*theta+4*phi)*cos(6*phi)>.2 else 0)
    cs.append(rgb(base,k*(1.05 if z>0 else .86)))
  bottom=len(vs);vs.append((0,0,-sc[2]));cs.append(rgb(col,.83))
  for i in range(n):
   k=(i+1)%n;fs.append((0,1+i,1+k))
   for j in range(m-2):
    a=1+j*n+i;b=1+j*n+k;d=1+(j+1)*n+i;e=1+(j+1)*n+k;fs += [(a,d,e),(a,e,b)]
   fs.append((bottom,1+(m-2)*n+k,1+(m-2)*n+i))
  co=cos(rot);si=sin(rot);vs=[(c[0]+a*co+d*si,c[1]+b,c[2]-a*si+d*co) for a,b,d in vs]
  self.add(vs,fs,cs,bone)
 def tube(self,points,radii,col,bone,sides=None,flatten=1):
  # Closed variable radius sweep. Natural articulated curves, elliptical cross sections.
  n=sides or max(5,self.sides-2);vs=[];fs=[];cs=[]
  for j,p in enumerate(points):
   p=v(p);d=v(points[min(j+1,len(points)-1)])-v(points[max(j-1,0)]);d.normalize()
   a=d.cross(Vector((0,1,0)))
   if a.length<.03:a=d.cross(Vector((0,0,1)))
   a.normalize();b=d.cross(a).normalized()
   for i in range(n):
    t=2*pi*i/n;vs.append(p+radii[j]*(cos(t)*a+sin(t)*b*flatten));cs.append(rgb(col,.95+.08*sin(t+1.2*j)))
  for j in range(len(points)-1):
   for i in range(n):
    a=j*n+i;b=j*n+(i+1)%n;c=a+n;d=b+n;fs += [(a,c,d),(a,d,b)]
  for start,rev in [(0,True),((len(points)-1)*n,False)]:
   idx=len(vs);vs.append(v(points[0 if rev else -1]));cs.append(rgb(col,.9))
   for i in range(n):
    a=start+i;b=start+(i+1)%n;fs.append((idx,b,a) if rev else (idx,a,b))
  self.add(vs,fs,cs,bone)
 def wedge(self,pts,col,bone):
  # convex double-pyramid feather or flat webbed bill with closed sides
  center=sum((v(p) for p in pts),Vector())/len(pts)
  norm=(v(pts[1])-v(pts[0])).cross(v(pts[2])-v(pts[0])).normalized()
  h=max(.003,.012 if bone.startswith('wing') else .009)
  vs=list(pts)+[center+norm*h,center-norm*h];N=len(pts);fs=[]
  for i in range(N):
   j=(i+1)%N;fs.extend([(i,j,N),(j,i,N+1)])
  self.add(vs,fs,[rgb(col,.9+.24*(i/(N+1))) for i in range(N+2)],bone)
 def finish(self,name):
  me=bpy.data.meshes.new(name+'_mesh');self.fs=[f for f in self.fs if len(set(f))==3 and (v(self.vs[f[1]])-v(self.vs[f[0]])).cross(v(self.vs[f[2]])-v(self.vs[f[0]])).length_squared>1e-18];me.from_pydata(self.vs,[],self.fs);me.update()
  # Recalculate winding, generated islands closed individually.
  import bmesh
  bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(me);bm.free()
  ca=me.color_attributes.new(name='AnimalTint',type='BYTE_COLOR',domain='POINT')
  for a,c in zip(ca.data,self.cs):a.color=c
  me.color_attributes.active_color=ca
  uv=me.uv_layers.new(name='FeatherAtlas')
  for poly in me.polygons:
   for li in poly.loop_indices:
    vi=me.loops[li].vertex_index
    x,y,z=(cc/self.scale for cc in me.vertices[vi].co)
    group=self.weights[vi]
    # X/Z project individual feathers along bird forward axis. All UVs
    # remain in the atlas's feather square; bare skin and bill use neutral swatch.
    if group in ('body','wing_L','wing_R','tail') or (group=='neck' and self.kind not in ('turkeyhen','turkeytom','ostrich','emu','guinea')):
     u=.26+.20*x+.035*abs(y);vv=.03+.59*z
     if self.kind in ('chick','poult','duckling','gosling','quailchick','keet','squab'):u=.69+.095*x+.025*abs(y)
     uv.data[li].uv=(max(.02,min(.79,u)),max(.02,min(.79,vv)))
    else:uv.data[li].uv=(.92,.92)
  for p in me.polygons:p.use_smooth=True
  o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o);o.data.materials.append(MAT)
  return o
def build(spec,level,id,tier):
 name,kind,H,body,nh,hr,col,wcol,dark,bill,leg,tail,extra=spec
 bx,by,bz,z=body;nx,nz,hx,hz=nh;rx,ry,rz=hr;B=Builder(H,level,kind)
 pattern='spots' if extra=='guinea' else 'mottled' if kind in ('hen','duck','quail','poult') else 'bars' if 'turkey' in kind else None
 # Closed unified sculpted breast, neck and head. Voxel union removes the
 # artificial intersecting ball/cylinder seam; remesh a dense authoring surface,
 # smooth it and reduce to measured near/distance triangle budgets.
 core=Builder(H,3,kind)
 core.ell((0,0,z),(bx,by,bz),col,'body',detail=8,pattern=pattern)
 neckcol=(.43,.35,.23) if extra=='vulture' else (.69,.70,.64) if kind=='eagle' else col
 if extra=='guinea':neckcol=(.33,.42,.48)
 width=ry*(.48 if kind=='flamingo' else .65 if kind=='swan' else .75 if kind=='vulture' else 1.05)
 core.tube([(bx*.30,0,z+.05),(bx*.52,0,z+.14),(nx,0,nz-.10),(hx-.065,0,hz-.065),(hx-.027,0,hz-.023)],[width*1.7,width*1.42,width*1.03,width*.89,width*.68],neckcol,'neck',flatten=.95,sides=24)
 core.ell((hx-.012,0,hz-.014),(rx*1.04,ry*.87,rz*.87),neckcol,'head',rot=-.18,detail=8)
 ob=core.finish(id+'_core_TMP'); bpy.context.view_layer.objects.active=ob
 rem=ob.modifiers.new('Anatomical union','REMESH');rem.mode='VOXEL';rem.voxel_size=H*.018
 bpy.ops.object.modifier_apply(modifier=rem.name)
 sm=ob.modifiers.new('Smooth feather contours','SMOOTH');sm.factor=.78;sm.iterations=7
 bpy.ops.object.modifier_apply(modifier=sm.name)
 tri=ob.modifiers.new('Triangles','TRIANGULATE');bpy.ops.object.modifier_apply(modifier=tri.name)
 target=[86,138,420,3600][level]
 dec=ob.modifiers.new('Measured core budget','DECIMATE');dec.ratio=min(1,target/max(1,len(ob.data.polygons)))
 bpy.ops.object.modifier_apply(modifier=dec.name)
 vs=[vv.co/H for vv in ob.data.vertices]; fs=[tuple(pp.vertices) for pp in ob.data.polygons]
 colors=[]
 for co in vs:
  x,y,zz=co; hfac=max(0,min(1,(zz-z-.10)/max(.1,hz-z-.10)))
  base=blend(col,neckcol,hfac)
  # Feather shafts, naturally alternating mottles, underside and dorsal shading.
  phi=math.atan2(y,x+.015);wave=sin(53*zz+10*phi+5*sin(22*x))*sin(31*x+8*phi)
  if pattern=='spots' and hfac<.35:base=blend(base,(.72,.73,.69),.78 if cos(67*zz)*cos(52*x+2*phi)>.57 else .02)
  elif pattern=='bars':base=blend(base,dark,.22+.25*max(0,sin(54*zz+23*x)))
  elif pattern=='mottled':base=blend(base,dark,.19+.34*max(0,wave))
  if kind=='rooster' and hfac>.22:base=blend(base,(.65,.26,.055),hfac*.68)
  if kind=='penguin' and x>-.025 and zz<hz-.10:base=blend(base,(.79,.78,.72),.96*max(0,min(1,(x+.025)/.12)))
  if kind=='toucan' and x>.10 and zz>z+.02:base=blend(base,(.82,.79,.68),.8)
  if kind=='hummingbird' and hfac>.44 and x>.20:base=blend(base,(.61,.18,.17),.75)
  if kind=='woodpecker' and hfac>.86:base=blend(base,(.55,.08,.06),.80)
  if kind=='falcon' and hfac<.45:base=blend(base,(.68,.63,.53),.3+.28*sin(54*zz)**2)
  shade=.93+.18*wave+.10*sin(7*x+8*zz)
  colors.append(rgb(base,shade))
 # Preserve editable skeleton-compatible core geometry. Weights correspond to
 # position on the continuous neck/head rather than separate intersecting balls.
 off=len(B.vs); B.vs += [tuple(co*H) for co in vs];B.fs += [tuple(off+i for i in f) for f in fs];B.cs += colors
 B.weights += [('head' if co.z>hz-rz*.57 and co.x>hx-rx*.93 else 'neck' if co.z>z+bz*.55 and co.x>bx*.34 else 'body') for co in vs]
 bpy.data.objects.remove(ob,do_unlink=True)
 # feathered folded wings; pointed primaries remain visibly layered
 for s,side in [(-1,'L'),(1,'R')]:
  yc=s*by*.79
  
  if kind=='penguin':
   B.tube([(.03,yc,z+.19),(-.015,s*(by+.07),z-.01),(-.13,s*(by+.10),z-.24)],[.060,.057,.005],wcol,'wing_'+side,sides=8 if level>1 else 5,flatten=.54)
  elif level>0:
   wx=bx*(.98 if kind in ('falcon','eagle','vulture','woodpecker') else .79)
   wy=by*(.36 if kind in ('eagle','vulture') else .23 if kind=='falcon' else .28)
   wz=bz*(.55 if kind in ('falcon','hummingbird') else .73 if kind in ('vulture','eagle') else .66)
   B.ell((-.075 if kind in ('falcon','woodpecker') else -.04,yc,z+.035),(wx,wy,wz),wcol,'wing_'+side,rot=-.28 if kind=='falcon' else -.16,pattern=pattern)
  if level>=2 and kind!='penguin':
   ct=5 if level==2 else 11
   for t in range(ct):
    f=t/(ct-1)
    root=(-.05-.025*f,yc+s*(by*.28+.005),z+.09-.18*f)
    tip=(-bx*(1.18 if kind in ('falcon','hummingbird','woodpecker') else 1.05 if kind in ('vulture','eagle') else .88)-.018*f,yc+s*(by*.19+.006),z+.035-.17*f)
    # Each visible primary is an elongated tapered closed blade with overlapping root.
    B.wedge([root,(root[0]-.085,root[1]+s*.010,root[2]+.024),tip,(root[0]-.11,root[1]+s*.009,root[2]-.025)],blend(wcol,dark,.40+.36*f),'wing_'+side)
  # legs are raised metatarsi + tapered toes, or webbed plantar silhouettes.
  lx=.025 if kind not in ('duck','duckling','goose') else -.08
  knee=(lx-.028,s*by*.49,z-bz*.65);ank=(lx+.045,s*by*.51,max(.065,z-bz-.13));toe=(lx+.07,s*by*.52,.045)
  if kind=='penguin':knee=(lx-.025,s*by*.48,.095);ank=(lx+.04,s*by*.51,.055);toe=(lx+.085,s*by*.52,.027)
  if kind=='hummingbird':knee=(lx-.025,s*by*.40,.13);ank=(lx+.025,s*by*.44,.070);toe=(lx+.04,s*by*.45,.042)
  if kind=='swan':knee=(lx-.025,s*by*.46,.16);ank=(lx+.016,s*by*.48,.075);toe=(lx+.05,s*by*.49,.025)
  B.tube([knee,ank,toe] if level>0 else [knee,toe],[.035,.026,.023] if level>0 else [.036,.018],leg,'leg_'+side,sides=5 if level>0 else 3)
  if extra in ('webbed','penguin','pelican'):
   B.wedge([toe,(lx+.24,s*(by*.52+.07),.025),(lx+.27,s*by*.52,.023),(lx+.22,s*(by*.52-.07),.025)],leg,'foot_'+side)
  else:
   for t in ([-1,0,1] if level>1 else [0] if level==1 else []):
    B.tube([toe,(lx+.15,s*by*.52+t*.035,.038 if extra in ('raptor','falcon','owl') else .022),(lx+.205,s*by*.52+t*.054,.012 if extra in ('raptor','falcon','owl') else .019)],[.017 if extra in ('raptor','falcon','owl') else .014,.011,.004],leg,'foot_'+side,sides=4 if level<2 else 5)
   if level>=2:B.tube([toe,(lx-.055,s*by*.55,.022)],[.012,.004],leg,'foot_'+side,sides=4)
  eye=(hx+rx*.34,s*ry*.88,hz+rz*.19)
  if level>1 and extra!='owl':
   B.ell(eye,(.022, .010,.022),(.49,.27,.09),'head',detail=-2)
   B.ell((eye[0]+.008,eye[1]+s*.010,eye[2]),(.016,.007,.016),(.011,.008,.006),'head',detail=-2)
   if level>=2:B.ell((eye[0]+.008,eye[1]+s*.016,eye[2]+.006),(.006,.004,.006),(.78,.76,.67),'head',detail=-4)
  elif level==1 and extra!='owl':B.ell(eye,(.017,.010,.017),(.015,.012,.010),'head',detail=-2)
 # bills: shovel shape for ducks/geese; cones for seed eaters, separate jaw seam.
 start=(hx+rx*.72,0,hz-rz*.14)
 if extra=='flamingo':
  B.tube([start,(start[0]+.11,0,start[2]-.035),(start[0]+.13,0,start[2]-.10),(start[0]+.11,0,start[2]-.15)],[.045,.054,.042,.007],bill,'head',sides=9 if level>=2 else 5,flatten=1.17)
 elif extra=='pelican':
  B.tube([start,(start[0]+.15,0,start[2]-.005),(start[0]+.36,0,start[2]-.012),(start[0]+.42,0,start[2]-.012)],[.040,.046,.034,.006],bill,'head',sides=8 if level>=2 else 5,flatten=1.5)
  B.tube([start,(start[0]+.14,0,start[2]-.084),(start[0]+.31,0,start[2]-.069),(start[0]+.42,0,start[2]-.018)],[.048,.073,.044,.005],(.60,.43,.24),'head',sides=8 if level>=2 else 5,flatten=1.4)
 elif extra=='toucan':
  B.tube([start,(start[0]+.10,0,start[2]+.065),(start[0]+.28,0,start[2]+.035),(start[0]+.38,0,start[2]-.025)],[.055,.115,.095,.007],bill,'head',sides=10 if level>=2 else 6,flatten=.52)
 elif extra=='hummingbird':
  B.tube([start,(start[0]+.15,0,start[2]),(start[0]+.35,0,start[2]-.016)],[.020,.012,.001],bill,'head',sides=6)
 elif extra in ('raptor','falcon','parrot','owl','vulture'):
  leng=.15 if extra=='raptor' else .12
  B.tube([start,(start[0]+leng*.56,0,start[2]+.012),(start[0]+leng,0,start[2]-.030),(start[0]+leng*.87,0,start[2]-.095)],[.057,.055,.036,.004],bill,'head',sides=8 if level>=2 else 5)
 elif kind=='seagull':
  B.tube([start,(start[0]+.065,0,start[2]+.003),(start[0]+.16,0,start[2]-.010),(start[0]+.185,0,start[2]-.028)],[.038,.032,.024,.006],bill,'head',sides=8 if level>=2 else 5,flatten=.85)
 elif extra=='webbed':
  B.tube([start,(start[0]+.075,0,start[2]-.005),(start[0]+.20,0,start[2]-.016),(start[0]+.23,0,start[2]-.011)],[.045,.047,.038,.009],bill,'head',flatten=1.75,sides=8 if level>=2 else 5)
 else:
  leng=.135 if extra not in ('cere','quail') else .10
  B.tube([start,(start[0]+leng*.55,0,start[2]-.012),(start[0]+leng,0,start[2]-.029)],[.042,.024,.004],bill,'head',flatten=1.05)
 if extra=='cere':B.ell((start[0]+.014,0,start[2]+.025),(.045,.035,.021),(.79,.72,.63),'head',detail=-2)
 # Distinct real owl facial disks and raptor head feather shading.
 if extra=='owl':
  for sg in (-1,1):
   B.ell((hx+rx*.71,sg*ry*.43,hz+.005),(.025,.094,.105),(.58,.50,.39),'head',detail=-1)
   if level>0:
    B.ell((hx+rx*.85,sg*ry*.43,hz+.021),(.010,.028,.030),(.46,.32,.12),'head',detail=-3)
    B.ell((hx+rx*.88,sg*ry*.43,hz+.021),(.006,.018,.020),(.035,.028,.019),'head',detail=-4)
 if extra=='vulture' and level>0:
  B.ell((nx-.02,0,nz-.10),(.17,.17,.074),(.42,.38,.29),'neck',detail=0)
 # ornamental structures actually change silhouettes; not palette variants
 if extra=='comb' and level>0:
  n=4 if kind=='rooster' else 3
  for i in range(n):
   xx=hx-rx*.75+i*rx*1.45/(n-1);zz=hz+rz*.82
   B.wedge([(xx-.048,0,zz-.025),(xx+.047,0,zz-.025),(xx+.022,0,zz+(.075 if kind=='rooster' else .042)),(xx-.014,0,zz+.027)],(.52,.055,.032),'head')
  B.ell((hx+rx*.45,0,hz-rz*.76),(.057,.032,.077 if kind=='rooster' else .045),(.49,.041,.028),'head',detail=-1)
 if extra=='bare' and level>0:
  B.ell((hx+rx*.28,0,hz-rz*.67),(.078,.049,.093 if tail=='fan' else .056),(.57,.09,.075),'head',detail=-2)
  if tail=='fan':B.tube([(hx+.04,0,hz+.058),(hx+.12,0,hz-.067),(hx+.17,0,hz-.12)],[.028,.024,.011],(.58,.12,.10),'head',sides=6)
 if extra=='guinea' and level>0:
  B.tube([(hx-.04,0,hz+rz*.8),(hx-.05,0,hz+rz+.08)],[.055,.005],(.42,.27,.16),'head',sides=6)
  B.ell((hx+.07,0,hz-.105),(.06,.045,.05),(.59,.13,.11),'head',detail=-2)
 # tail architecture
 tc=(-bx*.79,0,z+.08)
 if level==0:
  B.wedge([tc,(-bx-.11,-.045,z+.04),(-bx-.24,0,z+(.32 if tail=='fan' else .14)),(-bx-.12,.045,z+.04)],dark,'tail')
 elif tail=='fan':
  feathers=[7,9,13,17][level]
  for i in range(feathers):
   a=-1.20+2.40*i/(feathers-1);delta=.15 if level<2 else .115
   pp=lambda r,t:(-bx-.12,.63*r*sin(t),z+.65*r*cos(t))
   B.wedge([tc,pp(.80,a-delta),pp(.99,a-delta),pp(1.03,a),pp(.99,a+delta),pp(.80,a+delta)],blend(wcol,dark,.24+(.19 if i%2 else .02)),'tail')
 elif tail in ('long','parrot'):
  ln=.51 if kind=='falcon' else .31 if kind=='eagle' else .42 if kind=='raven' else .30 if kind=='hummingbird' else .36 if kind=='woodpecker' else .37 if tail=='long' else .60
  for j in range(3 if level<2 else 5):
   yy=(j-(1 if level<2 else 2))*.032
   B.wedge([tc,(-bx-.09,yy,z+.07),(-bx-ln+.030*abs(yy),yy,z-.035 if tail=='parrot' else z+.025),(-bx-.15,yy-.04,z-.018)],dark,'tail')
 elif tail=='rooster':
  for i in range([2,2,5,10][level]):
   a=(i-([2,2,5,10][level]-1)/2)*.050
   B.tube([tc,(-bx-.13,a*.5,z+.32),(-bx-.25,a*.8,z+.43),(-bx-.36,a,z+.44),(-bx-.46,a,z+.35),(-bx-.52,a*1.1,z+.17)],[.045,.048,.043,.035,.022,.004],blend(dark,wcol,.20+i*.035),'tail',sides=4 if level<3 else 8,flatten=.76)
 elif tail in ('duck','goose','pigeon','turkeyclosed'):
  ln=.27 if tail=='pigeon' else .18 if tail in ('duck','goose') else .32
  for i in range(3 if level<2 else 5):
   a=(i-(1 if level<2 else 2))*.055
   B.wedge([tc,(-bx-.08,a*.8,z+.11),(-bx-ln,a,z+.045),(-bx-.09,a-.035,z-.01)],dark,'tail')
 else:
  for i in range(2 if level<2 else 4):
   a=(i-(.5 if level<2 else 1.5))*.045
   rise=.25 if tail=='hen' else .08
   B.tube([tc,(-bx-.10,a,z+rise*.6),(-bx-.22,a,z+rise)],[.05,.039,.004],dark,'tail',sides=5)
 obj=B.finish(id+'_'+tier);obj['primary_id']=id;obj['asset_name']=name;obj['lod']=tier;obj['license']='Original OriginFall authored visual'
 return obj,B
def rig(id,obj,B,spec):
 name,kind,H,body,nh,hr,*_=spec;bx,by,bz,z=body;nx,nz,hx,hz=nh
 arm=bpy.data.armatures.new(id+'_skeleton');ao=bpy.data.objects.new(id+'_rig',arm);bpy.context.collection.objects.link(ao);ao.show_in_front=True
 bpy.context.view_layer.objects.active=ao;ao.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
 def bone(n,h,t,p=None):
  b=arm.edit_bones.new(n);b.head=v(h)*H;b.tail=v(t)*H
  if p:b.parent=arm.edit_bones[p]
 bone('body',(0,0,z-.12),(.15,0,z+.12))
 bone('neck',(bx*.44,0,z+.09),(nx,0,nz),'body');bone('head',(nx,0,nz),(hx+.07,0,hz),'neck');bone('tail',(-bx*.55,0,z+.05),(-bx-.18,0,z+.13),'body')
 for s,side in [(-1,'L'),(1,'R')]:
  bone('wing_'+side,(.08,s*by*.55,z+.10),(-bx*.65,s*by,z+.06),'body')
  bone('leg_'+side,(.025,s*by*.49,z-bz*.65),(.07,s*by*.52,.08),'body')
  bone('foot_'+side,(.07,s*by*.52,.08),(.19,s*by*.52,.02),'leg_'+side)
 bpy.ops.object.mode_set(mode='OBJECT');ao.select_set(False)
 for b in arm.bones:
  gr=obj.vertex_groups.new(name=b.name); inds=[i for i,k in enumerate(B.weights) if k==b.name]
  if inds:gr.add(inds,1,'REPLACE')
 mod=obj.modifiers.new('Avian articulation','ARMATURE');mod.object=ao;obj.parent=ao
 # Idle/peck gesture clip with head rotation only (not full locomotion).
 for f,rot in [(1,0),(15,-.14),(30,0)]:
  pb=ao.pose.bones['neck'];pb.rotation_mode='XYZ';pb.rotation_euler=(0,rot,0);pb.keyframe_insert('rotation_euler',frame=f)
  pb=ao.pose.bones['head'];pb.rotation_mode='XYZ';pb.rotation_euler=(0,rot*.5,0);pb.keyframe_insert('rotation_euler',frame=f)
 if ao.animation_data and ao.animation_data.action:
  ac=ao.animation_data.action;ac.name=id+'_idle_peck'; track=ao.animation_data.nla_tracks.new();track.name=id+'_idle_peck';track.strips.new(ac.name,1,ac);ao.animation_data.action=None
 bpy.context.scene.frame_set(1)
 return ao
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=18;scene.cycles.use_denoising=False
scene.world.use_nodes=True;scene.world.node_tree.nodes.get('Background').inputs['Color'].default_value=(.65,.71,.79,1);scene.world.node_tree.nodes.get('Background').inputs['Strength'].default_value=.68
scene.view_settings.view_transform='AgX'
bpy.ops.object.light_add(type='AREA',location=(1,-1,2));key=bpy.context.object;key.data.energy=90;key.data.shape='DISK';key.data.size=2
bpy.ops.object.light_add(type='AREA',location=(-1,1,1.5));rim=bpy.context.object;rim.data.energy=35;rim.data.size=2
scene.render.resolution_x=420;scene.render.resolution_y=420;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
groups={};manifest=[];rigs={}
for i,spec in enumerate(SPECS,1):
 id=f'FAU-{ids[i-1]:06d}';groups[id]={}
 for level,tier in [(3,'MASTER'),(2,'R0'),(1,'R1'),(0,'R2')]:
  o,B=build(spec,level,id,tier);groups[id][tier]=o
  if tier=='R0':rigs[id]=rig(id,o,B,spec)
 manifest.append({'id':id,'name':spec[0],'height_scale_m':spec[2],'anatomy':spec[1],'triangles':{t:len(o.data.polygons) for t,o in groups[id].items()},'rig_bones':len(rigs[id].data.bones),'articulation':'skinned R0; static reduced LODs; idle/peck clip only; locomotion not implemented'})
# Actual isolated render at each primary's R0 scale.
for i,spec in enumerate(SPECS,1):
 id=f'FAU-{ids[i-1]:06d}';H=spec[2]
 for xid,a in groups.items():
  for tier,o in a.items():o.hide_render=not(xid==id and tier=='R0')
 key.location=(1.4*H,-2.4*H,3.0*H);key.data.energy=130*H*H;key.data.size=2.2*H;key.rotation_euler=(Vector((0,0,.55*H))-key.location).to_track_quat('-Z','Y').to_euler();rim.location=(-1.8*H,1.6*H,2.2*H);rim.data.energy=120*H*H;rim.data.size=1.5*H;rim.rotation_euler=(Vector((0,0,.55*H))-rim.location).to_track_quat('-Z','Y').to_euler();cam.location=((2.8 if spec[1]=='owl' else 1.7)*H,-3.1*H,1.75*H);target=Vector((0,0,.55*H));cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=1.7*H
 scene.render.filepath=os.path.join(OUT,id+'_R0.png');bpy.ops.render.render(write_still=True)
 scene.render.resolution_x=128;scene.render.resolution_y=128;scene.render.filepath=os.path.join(OUT,id+'_icon.png');bpy.ops.render.render(write_still=True);scene.render.resolution_x=420;scene.render.resolution_y=420
# Editable masters and reduced meshes each individually named; only one near mesh visible when reopened.
for a in groups.values():
 for tier,o in a.items():o.hide_render=False;o.hide_set(tier!='R0')
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'Wildlife_Avian_001.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for id,a in groups.items():
 for tier,o in a.items():
  if tier!='MASTER':o.hide_set(False);o.select_set(True)
 rigs[id].select_set(True)
MAT.node_tree.links.new(tx.outputs['Color'],p.inputs['Base Color'])
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,'Wildlife_Avian_001.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE',export_animations=True,export_animation_mode='NLA_TRACKS')
json.dump({'primary_count':len(manifest),'blender':bpy.app.version_string,'assets':manifest},open(os.path.join(OUT,'manifest.json'),'w'),indent=2)
