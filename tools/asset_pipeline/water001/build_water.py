"""Original exterior water fixtures for Android.
R0 close, R1 simplified, R2 distant exterior.
No hydraulic simulation or below-grade interiors. Representative visual states.
"""
import bpy,math,random,json,sys
from mathutils import Vector
from pathlib import Path
TAU=math.tau;PI=math.pi;V=lambda p:Vector(p)
args=sys.argv[sys.argv.index('--')+1:];out=Path(args[0]).resolve();out.mkdir(parents=True,exist_ok=True);tex=Path(args[1]).resolve()
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
mat=bpy.data.materials.new('OriginFall water infrastructure natural materials');mat.use_nodes=True;mat.use_backface_culling=False
im=bpy.data.images.load(str(tex/'water_materials.jpg'));im.pack();nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.88;t=nt.nodes.new('ShaderNodeTexImage');t.image=im;nt.links.new(t.outputs['Color'],bs.inputs['Base Color'])
mask=bpy.data.materials.new('OriginFall fog mesh Cutout');mask.use_nodes=True;mask.use_backface_culling=False
mi=bpy.data.images.load(str(tex/'water_fog_mesh.png'));mi.pack();mn=mask.node_tree;mb=mn.nodes.get('Principled BSDF');mb.inputs['Roughness'].default_value=.96;mt=mn.nodes.new('ShaderNodeTexImage');mt.image=mi;mn.links.new(mt.outputs['Color'],mb.inputs['Base Color']);mn.links.new(mt.outputs['Alpha'],mb.inputs['Alpha']);mask.surface_render_method='DITHERED';mask.alpha_threshold=.42
DATA=[
(6,'Animal-powered water lift','wide exterior timber wheel frame and circular rotary silhouette',2.40,2.10),
(7,'Windmill groundwater pump','skeletal mast with wind rotor and closed pump pedestal',1.45,3.05),
(8,'Solar-powered borewell','small inclined panel beside closed borewell head',1.45,1.12),
(10,'Roof rainwater gutter network','external fascia-mount open trough and closed downpipe segment',2.15,1.45),
(12,'Fog-harvesting mesh field','two framed fabric mesh screens above collection trough',3.10,1.83),
(13,'Dew collection canopy','low sloped fabric canopy and collecting edge',2.10,1.14),
(23,'Elevated wooden water tank','timber stave cylinder atop elevated braced wooden platform',1.55,2.55),
(24,'Elevated steel water tower','closed rounded elevated steel tank and lattice legs',1.65,3.20),
(25,'Rooftop polyethylene water tank','ribbed closed vertical rooftop cylinder and access cap',1.20,1.30),
(27,'Modular ferrocement tank','low closed circular masonry tank, seam panels and hatch',2.10,1.12)]
class Mesh:
 def __init__(self,seed):self.r=random.Random(seed);self.v=[];self.f=[];self.uv=[];self.m=[]
 def face(self,p,t,coords=None,kind=0):
  p=[V(x) for x in p]
  if sum((p[j]-p[0]).cross(p[j+1]-p[0]).length for j in range(1,len(p)-1))<1e-10:return
  n=len(self.v);self.v.extend(tuple(x) for x in p);self.f.append(tuple(range(n,n+len(p))));self.m.append(kind)
  if coords is None:coords=[(0,0),(1,0),(1,1),(0,1)] if len(p)==4 else [(.5+.46*math.cos(j*TAU/len(p)),.5+.46*math.sin(j*TAU/len(p))) for j in range(len(p))]
  a=t%4;b=t//4;self.uv.append([(x,y) for x,y in coords] if kind else [((a+.015+.97*x)/4,1-(b+.015+.97*(1-y))/4) for x,y in coords])
 def lathe(self,c,rings,t,sides,phase=0,wobble=0,cap0=True,cap1=True,texture_t=None):
  c=V(c);rr=[]
  for j,(z,r) in enumerate(rings):
   row=[]
   for k in range(sides):
    a=phase+k*TAU/sides;r2=r*(1+wobble*(math.sin(a*3+.4)+.55*math.cos(a*5+j*.7)));row.append(c+V((r2*math.cos(a),r2*math.sin(a),z)))
   rr.append(row)
  for j in range(len(rr)-1):
   tile=t if texture_t is None else texture_t[j]
   for k in range(sides):
    l=(k+1)%sides;self.face([rr[j][k],rr[j][l],rr[j+1][l],rr[j+1][k]],tile,[(k/sides,j/(len(rr)-1)),((k+1)/sides,j/(len(rr)-1)),((k+1)/sides,(j+1)/(len(rr)-1)),(k/sides,(j+1)/(len(rr)-1))])
  if cap0:self.face(list(reversed(rr[0])),t)
  if cap1:self.face(rr[-1],t)
 def tube(self,points,radii,t,sides=6):
  p=[V(x) for x in points];rows=[];phase=self.r.random()*TAU
  for j,c in enumerate(p):
   axis=(p[min(j+1,len(p)-1)]-p[max(0,j-1)]).normalized();u=axis.cross(V((0,0,1)))
   if u.length<.1:u=axis.cross(V((0,1,0)))
   u.normalize();v=axis.cross(u)
   rows.append([c+radii[j]*(u*math.cos(phase+k*TAU/sides)+v*math.sin(phase+k*TAU/sides)) for k in range(sides)])
  for j in range(len(rows)-1):
   for k in range(sides):
    l=(k+1)%sides;self.face([rows[j][k],rows[j][l],rows[j+1][l],rows[j+1][k]],t,[(k/sides,j/(len(rows)-1)),((k+1)/sides,j/(len(rows)-1)),((k+1)/sides,(j+1)/(len(rows)-1)),(k/sides,(j+1)/(len(rows)-1))])
  self.face(list(reversed(rows[0])),t);self.face(rows[-1],t)
 def stone(self,c,rx,ry,rz,t,sides=7,rings=3,angle=0):
  c=V(c);rows=[];ph=self.r.random()*TAU
  for j in range(rings):
   z=-.63+1.29*j/max(1,rings-1);f=(1-z*z)**.5;row=[]
   for k in range(sides):
    a=k*TAU/sides+ph;x=rx*f*math.cos(a)*(1+self.r.uniform(-.12,.12));y=ry*f*math.sin(a)*(1+self.r.uniform(-.12,.12));row.append(c+V((x*math.cos(angle)-y*math.sin(angle),x*math.sin(angle)+y*math.cos(angle),rz*z*(1+self.r.uniform(-.07,.07)))))
   rows.append(row)
  for j in range(rings-1):
   for k in range(sides):
    l=(k+1)%sides;self.face([rows[j][k],rows[j][l],rows[j+1][l],rows[j+1][k]],t)
  self.face(list(reversed(rows[0])),t);self.face(rows[-1],t)
 def disk(self,c0,r,t,sides):
  c=V(c0);self.face([c+V((r*math.cos(k*TAU/sides),r*math.sin(k*TAU/sides),0)) for k in range(sides)],t)
 def obj(self,name,col,loc):
  me=bpy.data.meshes.new(name);vs=[];mapping={};rem=[]
  for p in self.v:
   k=tuple(round(a,8) for a in p)
   if k not in mapping:mapping[k]=len(vs);vs.append(p)
   rem.append(mapping[k])
  me.from_pydata(vs,[],[tuple(rem[v] for v in f) for f in self.f]);me.update();me.materials.append(mat);me.materials.append(mask)
  uv=me.uv_layers.new(name='AtlasUV')
  for f,c in zip(me.polygons,self.uv):
   f.use_smooth=True;f.material_index=self.m[f.index]
   for j,xy in zip(f.loop_indices,c):uv.data[j].uv=xy
  o=bpy.data.objects.new(name,me);col.objects.link(o);o.location=loc;return o
def create(i,lod,state='clean',omit_moving=False,steel=False,moving_only=False):
 aid,name,_,W,H=DATA[i];m=Mesh(891420+i*5517);r=m.r;master=lod=='MASTER';near=lod=='R0';mid=lod=='R1';far=lod=='R2'
 used=state=='used';dam=state=='damaged';maint=state=='maintenance'
 N=24 if master else 14 if near else 8 if mid else 6;U=10 if master else 6 if near else 4 if mid else 3
 def lat(c,rings,t,sides=None,s=None,**kw):m.lathe(c,rings,t,sides or s or N,**kw)
 def tube(p,rs,t,s=None):m.tube(p,rs,t,s or U)
 def stone(c,rx,ry,rz,t=1,s=None,n=None,a=0):m.stone(c,rx,ry,rz,t,s or (10 if master else 7 if near else 5 if mid else 4),n or (4 if master else 3 if near else 2),a)
 def box(c,s,t,angle=0):
  c=V(c);sx,sy,sz=[v/2 for v in s];co,si=math.cos(angle),math.sin(angle)
  def p(x,y,z):return c+V((x*co-y*si,x*si+y*co,z))
  pts=[p(-sx,-sy,-sz),p(sx,-sy,-sz),p(sx,sy,-sz),p(-sx,sy,-sz),p(-sx,-sy,sz),p(sx,-sy,sz),p(sx,sy,sz),p(-sx,sy,sz)]
  for k in ((0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)):m.face([pts[j] for j in k],t)
 def beam(p,q,th,t=5):
  p,q=V(p),V(q);axis=(q-p).normalized();u=axis.cross(V((0,0,1)))
  if u.length<.1:u=axis.cross(V((0,1,0)))
  u.normalize();v=axis.cross(u)
  pts=[p+u*th/2*s+v*th/2*z for s,z in [(-1,-1),(1,-1),(1,1),(-1,1)]];end=[q+(x-p) for x in pts]
  for k in range(4):l=(k+1)%4;m.face([pts[k],pts[l],end[l],end[k]],t)
  m.face(list(reversed(pts)),t);m.face(end,t)
 def basin(cx,cy,z,X,Y,h,t=5,bottom=11,th=.045):
  # Open water/empty external basin; intentionally no fluid/sanitation simulation.
  box((cx,cy,z+th*.5),(X,Y,th),t)
  for side in (-1,1):
   box((cx,cy+side*(Y-th)*.5,z+h*.5),(X,th,h),t)
   box((cx+side*(X-th)*.5,cy,z+h*.5),(th,Y-2*th,h),t)
  if bottom is not None:box((cx,cy,z+h*.61),(X-2*th,Y-2*th,.016),bottom)
 def stand(cx,cy,z,X,Y,t=5,th=.055):
  for side in (-1,1):
   for ss in (-1,1):beam((cx+side*X*.38,cy+ss*Y*.34,.006),(cx+side*X*.43,cy+ss*Y*.38,z),th,t)
  for side in (-1,1):beam((cx+side*X*.43,cy-Y*.38,z*.58),(cx+side*X*.43,cy+Y*.38,z*.58),th*.75,t)
 def basket(c,R,h,t=9,sides=None):
  lat(c,[(.007,R*.62),(h*.45,R*.88),(h*.9,R),(h,R*.98),(h,R*.88),(.046,R*.56)],t,sides=sides or N,wobble=.017)
 def rim(c,R,h,t=10,sides=None):
  lat(c,[(h*.91,R*.98),(h*.96,R*1.018),(h,R*.99),(h*.97,R*.90)],t,sides=sides or N,cap0=False,cap1=False)
 def wheel(c,R,axisY=True,blades=8,wind=False):
  # Exterior open wheel/rotor silhouette. No mechanical or hydraulic model.
  c=V(c)
  if wind:
   for j in range(blades):
    a=j*TAU/blades;u=V((math.cos(a),0,math.sin(a)));v=V((-math.sin(a),0,math.cos(a)))
    if dam and j==blades//3:continue
    pts=[c+u*R*.17-v*R*.065,c+u*R*.93-v*R*.115,c+u*R*.98+v*R*.055,c+u*R*.24+v*R*.04]
    m.face(pts,12 if used else 14)
  else:
   n=16 if master else 12 if near else 8 if mid else 6
   for j in range(n):
    a=j*TAU/n;b=(j+1)*TAU/n;u=V((math.cos(a),0,math.sin(a)));v=V((math.cos(b),0,math.sin(b)))
    m.face([c+u*R,c+v*R,c+v*R*.84,c+u*R*.84],5)
    if master or near:
     m.face([c+u*R+V((0,.06,0)),c+v*R+V((0,.06,0)),c+v*R*.84+V((0,.06,0)),c+u*R*.84+V((0,.06,0))],6)
   for j in range(blades):
    a=j*TAU/blades;u=V((math.cos(a),0,math.sin(a)));v=V((-math.sin(a),0,math.cos(a)))
    if dam and j==blades//3:continue
    if near or master:beam(c,c+u*R*.86,.06,5)
    else:m.face([c+v*.035,c-v*.035,c+u*R*.86-v*.035,c+u*R*.86+v*.035],5)
  tube([c+V((0,-.07,0)),c+V((0,.12,0))],[R*.10,R*.10],14,8 if master or near else 5 if mid else 4)
 def waterstrip(p,q,width):
  p,q=V(p),V(q);u=V((q.y-p.y,p.x-q.x,0)).normalized()*width*.5;m.face([p-u,p+u,q+u,q-u],11)
 def tilted_panel(c,X,Y,dz,t=8):
  c=V(c);p=[c+V((x,y,z)) for x,y,z in [(-X/2,-Y/2,0),(X/2,-Y/2,0),(X/2,Y/2,dz),(-X/2,Y/2,dz)]];q=[v+V((0,0,.028)) for v in p]
  for j in range(4):k=(j+1)%4;m.face([p[j],p[k],q[k],q[j]],14)
  m.face(q,t)
  for j in range(1,5 if master or near else 3):
   t=j/(5 if master or near else 3);a=q[0].lerp(q[1],t);b=q[3].lerp(q[2],t);m.face([a+V((-.005,0,.002)),a+V((.005,0,.002)),b+V((.005,0,.002)),b+V((-.005,0,.002))],14)
 if moving_only:
  if i==0:wheel((.37,-.15,.96),.78,blades=10 if master or near else 6 if mid else 4)
  elif i==1:wheel((0,-.23,2.41),.64,wind=True,blades=14 if master or near else 9 if mid else 5)
  return m
 if i==0:
  # Scale-distinct exterior animal-drive rotary frame, existing shaduf not duplicated.
  if not omit_moving:
   wheel((.37,-.15,.96),.78,blades=10 if master or near else 6 if mid else 4)
  for ss in (-1,1):
   beam((.37+ss*.76,.11,.03),(.37+ss*.62,.11,1.72),.095,6)
   beam((.37+ss*.73,-.48,.03),(.37+ss*.62,.11,1.72),.075,5)
  beam((-.45,.10,1.72),(1.10,.10,1.72),.10,5)
  tube([(.37,-.22,.96),(.37,.60,.96)],[.048,.048],14,6 if near or master else 4)
  # Closed symbolic rotary sweep and low trough; no animal or actual transmission.
  tube([(-.67,.62,.04),(-.67,.62,.91)],[.07,.063],5)
  beam((-.67,.62,.91),(-.67,1.35,.91),.07,5)
  basin(-.58,-.49,.025,.75,.47,.22,5,11 if used else None,.05)
  if dam:box((-.86,-.37,.10),(.11,.14,.12),3)
  if maint:box((-.92,-.24,.13),(.23,.18,.21),5)
 if i==1:
  # Lattice exterior wind pump tower and separate lightweight rotor.
  for ss in (-1,1):
   for sy in (-1,1):beam((ss*.54,sy*.39,.015),(ss*.13,sy*.12,2.34),.050,14)
  for z in (.64,1.36,2.16) if near or master else (1.06,2.16):
   w=.54*(1-z/2.48)+.13*z/2.48;d=.39*(1-z/2.48)+.12*z/2.48
   for ss in (-1,1):beam((-w,ss*d,z),(w,ss*d,z),.033,14)
  for ss in (-1,1) if not far else (-1,):beam((- .50,ss*.34,.12),(.17,ss*.12,2.22),.035,14)
  box((0,0,2.30),(.30,.29,.22),8)
  beam((0,.13,2.36),(0,.56,2.42),.055,14)
  m.face([(-.02,.54,2.40),(.02,.54,2.40),(.02,.83,2.56),(-.02,.83,2.56)],14)
  if not omit_moving:wheel((0,-.23,2.41),.64,wind=True,blades=14 if master or near else 9 if mid else 5)
  lat((0,0,0),[(.01,.17),(.13,.17),(.22,.09)],8,s=8)
  if maint:box((.38,-.23,.13),(.23,.20,.22),5)
 if i==2:
  box((0,0,.07),(1.42,.93,.14),1)
  for ss in (-1,1):beam((ss*.28,.17,.14),(ss*.28,.36,.76),.045,14)
  tilted_panel((0,.04,.64),1.10,.61,.26,12 if used else 3 if dam else 8)
  if dam:m.face([(-.20,-.25,.67),(.18,.28,.89),(.21,.28,.89),(-.17,-.25,.67)],4)
  lat((-.41,-.27,.14),[(0,.095),(.14,.105),(.20,.08),(.26,.055)],14,s=12 if near or master else 8)
  box((.38,-.25,.27),(.27,.22,.26),8)
  tube([(-.41,-.27,.39),(-.41,-.47,.39),(-.31,-.47,.31)],[.031,.029,.026],14,5 if near or master else 4)
  if maint:box((.55,-.35,.14),(.16,.16,.12),5)
 if i==3:
  # Mounted fascia fragment and open gutter profile, not a whole roof.
  X=2.10;z=1.36
  box((0,.06,z), (X,.10,.18),6)
  # Three-plane U-shaped gutter; active/damp surface only in representative used state.
  for ss in (-1,1):
   left=-X/2 if not dam or ss==1 else -X*.22
   m.face([(left,-.09+ss*.06,z), (X/2,-.09+ss*.06,z),(X/2,-.09+ss*.035,z-.08),(left,-.09+ss*.035,z-.08)],14)
  m.face([(-X/2,-.125,z-.08),(X/2,-.125,z-.08),(X/2,-.055,z-.08),(-X/2,-.055,z-.08)],14)
  for x in (-.86,-.43,0,.43,.86) if near or master else (-.72,0,.72):
   beam((x,.02,z-.07),(x,-.13,z-.11),.025,14)
  tube([(X*.43,-.09,z-.08),(X*.43,-.09,z-.20),(X*.43,.03,z-.36),(X*.43,.04,.13)],[.046,.046,.046,.046],14,8 if near or master else 5 if mid else 4)
  if used:waterstrip((-X*.49,-.09,z-.074),(X*.45,-.09,z-.074),.048)
  if maint:box((X*.35,.05,.13),(.18,.20,.17),5)
 if i==4:
  # Two independent fine masked fabric screens, actual frame geometry at all tiers.
  for cx in (-.76,.76):
   if dam and cx>0:hi=1.50
   else:hi=1.75
   for ss in (-1,1):
    beam((cx+ss*.67,0,.04),(cx+ss*.67,0,hi),.053,5)
    if near or master:beam((cx+ss*.67,-.37,.04),(cx+ss*.67,0,hi*.65),.041,6)
   beam((cx-.67,0,hi),(cx+.67,0,hi),.047,5)
   beam((cx-.67,0,.39),(cx+.67,0,.39),.047,5)
   m.face([(cx-.64,0,.41),(cx+.64,0,.41),(cx+.64,0,hi-.03),(cx-.64,0,hi-.03)],0,kind=1)
   if far:
    x=cx;z=.17;m.face([(x-.655,-.22,z),(x+.655,-.22,z),(x+.655,-.02,z),(x-.655,-.02,z)],5)
    for y in (-.22,-.02):m.face([(x-.655,y,z),(x+.655,y,z),(x+.655,y,z+.11),(x-.655,y,z+.11)],5)
   else:basin(cx,-.12,.17,1.31,.20,.11,5,11 if used else None,.025)
  if maint:box((1.45,-.27,.13),(.22,.19,.15),5)
 if i==5:
  # Low sloping canopy membrane, independent from framed vertical mesh field.
  X=1.95;Y=1.36
  for ss in (-1,1):
   beam((ss*.91,-.61,.02),(ss*.91,-.61,1.04),.058,6)
   beam((ss*.91,.61,.02),(ss*.91,.61,.67),.058,6)
  p=[V((-.98,-.68,1.07)),V((.98,-.68,1.07)),V((.98,.68,.69)),V((-.98,.68,.69))]
  q=[V((-.97,0,.83)),V((.97,0,.83))]
  m.face([p[0],p[1],q[1],q[0]],13 if not used else 2)
  if not dam:m.face([q[0],q[1],p[2],p[3]],13 if not used else 2)
  beam(p[0],p[1],.045,5);beam(p[3],p[2],.045,5)
  basin(0,.69,.46,1.96,.19,.15,5,11 if used else None,.025)
  lat((.76,.86,.02),[(0,.12),(.22,.15),(.29,.12)],7,s=10 if near or master else 6)
  if maint:box((-.70,.55,.10),(.21,.15,.18),5)
 if i==6:
  # Elevated round timber stave tank; closed external tank art.
  R=.65;z=1.30;h=1.10
  for x in (-.54,.54):
   for y in (-.48,.48):beam((x,y,.015),(x*.92,y*.92,z),.10,5)
  for ss in (-1,1):
   beam((-.54,ss*.48,.09),(.50,ss*.45,z),.065,6)
  box((0,0,z),(1.43,1.28,.13),6)
  lat((0,0,z+.065),[(0,R*.91),(.18,R*.99),(.85,R),(1.03,R*.95)],6 if used else 5,wobble=.015)
  for zz in (.19,.89) if near or master else (.55,):
   lat((0,0,z+zz),[(0,R*1.008),(.045,R*1.008)],14,s=N,cap0=False,cap1=False)
  if not dam:lat((0,0,z+1.095),[(0,R),(.08,R*.92),(.16,R*.16)],5,s=N)
  tube([(-.25,-.53,z+.14),(-.25,-.72,z+.14),(-.25,-.72,.22)],[.035]*3,14,5 if near or master else 4)
  if maint:box((.48,-.48,.13),(.22,.15,.18),5)
 if i==7:
  # Closed elevated steel tank, open structural legs. No structural design.
  z=2.03;R=.70
  for x in (-.57,.57):
   for y in (-.52,.52):beam((x,y,.012),(x*.58,y*.58,z),.065,14)
  for ss in (-1,1):beam((-.55,ss*.5,.16),(.34,ss*.32,z-.10),.038,14)
  lat((0,0,z),[(0,.26),(.22,.54),(.53,R),(.85,R*.91),(1.0,.38),(1.07,.11)],12 if used else 2,s=N)
  if not dam:lat((0,0,z+1.06),[(0,.12),(.06,.12),(.085,.085)],14,s=10 if near or master else 6)
  tube([(0,0,z+.03),(0,0,.23),(.10,-.25,.20)],[.045,.045,.04],14,6 if near or master else 4)
  if maint:box((.55,-.38,.14),(.24,.19,.19),5)
 if i==8:
  # Cylindrical tank family with actual separate steel variant for later WTR026 material use.
  R=.53;h=1.12
  base=2 if steel else (12 if used else 8)
  lat((0,0,0),[(.015,R*.87),(.09,R),(.90,R),(.98,R*.88),(1.06,R*.64)],base,s=N)
  if not steel:
   for zz in (.18,.36,.54,.72,.86) if near or master else (.28,.62,.83) if mid else (.45,):
    lat((0,0,zz),[(0,R*1.016),(.023,R*1.045),(.055,R*1.016)],base,s=N,cap0=False,cap1=False)
  if not dam:lat((0,0,1.055),[(0,.16),(.07,.16),(.09,.135)],14,s=10 if near or master else 6)
  tube([(R*.95,0,.15),(R*1.10,0,.15)],[.035,.032],14,5 if near or master else 4)
  if maint:box((R*.83,-.32,.10),(.18,.14,.18),5)
 if i==9:
  R=.92;h=.90
  lat((0,0,0),[(.01,R*.93),(.075,R),(.17,R),(.81,R),(.88,R*.95)],1 if not used else 3,s=16 if near or master else 10 if mid else 7)
  if near or master:
   for j in range(12):
    a=j*TAU/12;v=V((math.cos(a),math.sin(a),0));u=V((-math.sin(a),math.cos(a),0));p=v*R*1.002;m.face([p-u*.012+V((0,0,.13)),p+u*.012+V((0,0,.13)),p+u*.012+V((0,0,.81)),p-u*.012+V((0,0,.81))],3)
  lat((0,0,.88),[(0,R),(.04,R*.96),(.10,R*.22)],1,s=16 if near or master else 10 if mid else 7)
  if not dam:lat((0,0,.98),[(0,.18),(.045,.18),(.055,.14)],14,s=10 if near or master else 6)
  tube([(R*.95,0,.25),(R*1.09,0,.25)],[.044,.041],14,5 if near or master else 4)
  if maint:box((R*.82,-.32,.10),(.24,.16,.18),5)
 return m
root=scene.collection;col=bpy.data.collections.new('OriginFall exterior water fixture original masters');root.children.link(col)
records=[];export=[];masters=[]
for i,(n,name,desc,W,H) in enumerate(DATA):
 aid=f'WTR-{n:06}';sub=bpy.data.collections.new(aid+' '+name);col.children.link(sub);loc=(i%5*5,i//5*5,0);rec={'id':aid,'name':name,'description':desc,'nodes':{}}
 for label,lod,state,steel in [('MASTER','MASTER','clean',False),('R0','R0','clean',False),('R1','R1','clean',False),('R2','R2','clean',False)]+[(x,'R1',x,False) for x in ('used','damaged','maintenance')]+([('R0_steel','R0','clean',True),('R1_steel','R1','clean',True),('R2_steel','R2','clean',True)] if i==8 else []):
  o=create(i,lod,state,steel=steel).obj(aid+'_'+label,sub,loc if label=='MASTER' else (0,0,0));
  if n==6 and label=='R0':
   import bmesh;bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.triangulate(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free();o.data.update()
  o.data.calc_loop_triangles();rec['nodes'][label]={'triangles':len(o.data.loop_triangles),'masked_faces':sum(f.material_index==1 for f in o.data.polygons)}
  if label=='MASTER':masters.append(o)
  else:export.append(o);o.hide_set(True);o.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Water_Sources_Storage_001.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export[0];bpy.ops.export_scene.gltf(filepath=str(out/'Water_Sources_Storage_001.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
# Mask alpha rather than blended transparency for Android; preserve actual embedded RGBA.
import struct
p=out/'Water_Sources_Storage_001.glb';b=p.read_bytes();n,t=struct.unpack('<II',b[12:20]);j=json.loads(b[20:20+n]);tail=b[20+n:]
ma=next(x for x in j['materials'] if 'Cutout' in x['name']);ma['alphaMode']='MASK';ma['alphaCutoff']=.42;ma['doubleSided']=True
js=json.dumps(j,separators=(',',':')).encode();js+=b' '*((-len(js))%4);p.write_bytes(b'glTF'+struct.pack('<II',2,20+len(js)+len(tail))+struct.pack('<II',len(js),0x4e4f534a)+js+tail)
(out/'manifest.json').write_text(json.dumps({'pack':'Water Sources Storage 001','records':records,'blender':bpy.app.version_string,'scope':'External art only, no water transfer, hydraulic mechanics, equipment certification or game integration.'},indent=2)+'\n')
