"""Original exterior food appliances and portable objects for Android.
R0 close, R1 simplified, R2 intentionally no mesh (canonical).
The visible openings of cookware are surfaces of a portable object, not
an explorable building interior. No animation or gameplay implementation.
"""
import bpy,math,random,json,sys
from mathutils import Vector
from pathlib import Path
TAU=math.tau;PI=math.pi;V=lambda p:Vector(p)
args=sys.argv[sys.argv.index('--')+1:];out=Path(args[0]).resolve();out.mkdir(parents=True,exist_ok=True);tex=Path(args[1]).resolve()
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
mat=bpy.data.materials.new('OriginFall household natural materials');mat.use_nodes=True;mat.use_backface_culling=False
im=bpy.data.images.load(str(tex/'household_materials.jpg'));im.pack();nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.88;t=nt.nodes.new('ShaderNodeTexImage');t.image=im;nt.links.new(t.outputs['Color'],bs.inputs['Base Color'])
DATA=[
 (37,'Clay water jar','tall shouldered narrow-neck terracotta water vessel with opposing loop handles',.58,.79),
 (39,'Household rain barrel','upright staved rain barrel with closed lid/downspout inlet and external tap',.85,1.05),
 (55,'Hearth-heated water kettle','soot-dark rounded kettle with curved spout, lid and bail handle',.48,.53),
 (56,'Wood-fired bath boiler','closed standalone metal water boiler with lower firebox facade and chimney exterior',.89,1.62),
 (58,'Gravity roof header tank','closed rectangular elevated roof header tank with support frame and exterior pipe silhouette',1.44,1.25),
 (60,'Manual water lift pump','small cast-metal pedestal hand pump with spout and lever, no well/building duplicate',.52,1.02),
 (75,'Solar thermal water heater','roof-mount inclined flat collector and compact horizontal storage cylinder on frame',1.98,1.19),
 (76,'Heat-pump water heater','exterior fan compressor cabinet and closed thermal storage tank',1.52,1.66),
 (83,'Sealed holding tank','closed horizontal tank above ground, saddle supports and external cap/stubs',2.18,1.23),
 (86,'Sewer inspection chamber','surface access cover on square curb collar, no below-grade interior',.87,.18),
]
class Mesh:
 def __init__(self,seed):self.r=random.Random(seed);self.v=[];self.f=[];self.uv=[]
 def face(self,p,t,coords=None):
  p=[V(x) for x in p]
  if sum((p[j]-p[0]).cross(p[j+1]-p[0]).length for j in range(1,len(p)-1))<1e-10:return
  n=len(self.v);self.v.extend(tuple(x) for x in p);self.f.append(tuple(range(n,n+len(p))))
  if coords is None:coords=[(0,0),(1,0),(1,1),(0,1)] if len(p)==4 else [(.5+.46*math.cos(j*TAU/len(p)),.5+.46*math.sin(j*TAU/len(p))) for j in range(len(p))]
  a=t%4;b=t//4;self.uv.append([((a+.015+.97*x)/4,1-(b+.015+.97*(1-y))/4) for x,y in coords])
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
  me.from_pydata(vs,[],[tuple(rem[v] for v in f) for f in self.f]);me.update();me.materials.append(mat)
  uv=me.uv_layers.new(name='AtlasUV')
  for f,c in zip(me.polygons,self.uv):
   f.use_smooth=True
   for j,xy in zip(f.loop_indices,c):uv.data[j].uv=xy
  o=bpy.data.objects.new(name,me);col.objects.link(o);o.location=loc;return o
def create(i,lod,state='clean',omit_moving=False):
 aid,name,_,W,H=DATA[i];m=Mesh(376010+i*5517);r=m.r;master=lod=='MASTER';near=lod=='R0';mid=lod=='R1';far=lod=='R2'
 used=state=='used';dam=state=='damaged';maint=state=='maintenance'
 N=32 if master else 18 if near else 12 if mid else 8;U=10 if master else 6 if near else 4 if mid else 3
 def lat(c,rings,t,sides=None,**kw):m.lathe(c,rings,t,sides or N,**kw)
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
 if i==0:
  R=W*.47;h=H;tile=7
  rings=[(.006,R*.55),(.035,R*.65),(h*.23,R*.84),(h*.47,R),(h*.68,R*.87),(h*.79,R*.59),(h*.88,R*.39),(h*.94,R*.42),(h*.98,R*.49),(h,R*.48),(h,R*.35),(h*.86,R*.31),(h*.58,R*.66),(.05,R*.48)]
  if mid:rings=[(.006,R*.55),(h*.30,R*.95),(h*.61,R*.92),(h*.82,R*.43),(h,R*.48),(h,R*.35),(h*.80,R*.34),(.05,R*.48)]
  if far:rings=[(.006,R*.55),(h*.38,R),(h*.78,R*.45),(h,R*.48),(h,R*.35),(.05,R*.48)]
  lat((0,0,0),rings,tile,wobble=.06 if dam else .013)
  for side in (-1,1):
   if dam and side==1:continue
   n=14 if master else 8 if near else 5 if mid else 3
   pp=[(side*R*(.40+.45*j/(n-1)+.33*math.sin(j*PI/(n-1))),0,h*(.86-.22*j/(n-1))) for j in range(n)]
   tube(pp,[R*.055]*n,tile,6 if master or near else 4 if mid else 3)
  if used:m.disk((0,0,h*.87),R*.33,11,N)
  if maint:lat((0,0,0),[(h*.985,R*.49),(h*1.04,R*.37)],13,sides=8 if mid else 6,cap0=False)
 if i==1:
  R=W*.45;h=H*.83
  rings=[(.008,R*.87),(.06,R*.90),(h*.38,R*.99),(h*.77,R),(h*.96,R*.93)]
  if far:rings=[(.008,R*.87),(h*.48,R),(h*.96,R*.93)]
  lat((0,0,0),rings,6 if used else 5,wobble=.035 if dam else .012)
  for k in range(3 if master or near else 2 if mid else 1):
   if dam and k==1:continue
   f=.13+.76*k/max(1,2 if master or near else 1);z=h*f;rr=R*(.962 if f<.25 else 1.024 if f<.75 else 1.002)
   lat((0,0,z),[(0,rr),(.023,rr*1.04),(.045,rr)],14,sides=20 if master else 12 if near else 8 if mid else 6,cap0=False,cap1=False)
  lat((0,0,0),[(h*.96,R*.93),(h*.98,R*.97),(h*1.02,R*.92)],6,wobble=.02,sides=18 if master else 12 if near else 8 if mid else 6)
  # Closed inlet and short symbolic downward rain collection elbow.
  tube([(R*.43,R*.32,H*.83),(R*.43,R*.32,H*.97),(R*.43,R*.03,H*.97)],[.055,.055,.050],12,8 if master else 6 if near else 4 if mid else 3)
  # Exterior spigot visual and optional small lever, not connected plumbing.
  pivot=V((0,-R*1.12,h*.20));tube([(0,-R*.91,h*.20),pivot,(0,-R*1.17,h*.13)],[.033,.029,.023],14,8 if master else 6 if near else 4 if mid else 3)
  if not dam and not omit_moving:tube([pivot,pivot+V((.08,0,.005))],[.017,.020],14,6 if master or near else 4)
  if master or near:
   count=20 if master else 12
   for j in range(count):
    a=j*TAU/count;side=V((-math.sin(a),math.cos(a),0))*.005;q=V((R*.907*math.cos(a),R*.907*math.sin(a),.07));p=V((R*1.003*math.cos(a),R*1.003*math.sin(a),h*.76));m.face([q-side,q+side,p+side,p-side],6)
  if maint:box((R*.55,-R*.60,.06),(.16,.15,.105),5)
 if i==2:
  R=W*.43;h=H*.65;tile=3 if used else 4
  rings=[(.006,R*.58),(.04,R*.70),(h*.25,R*.92),(h*.52,R),(h*.80,R*.78),(h*.94,R*.65)]
  if far:rings=[(.006,R*.58),(h*.37,R),(h*.94,R*.65)]
  lat((-.018,0,0),rings,tile,wobble=.015)
  lat((-.018,0,0),[(h*.93,R*.65),(h*1.00,R*.66),(h*1.06,R*.17)],14,sides=20 if master else 12 if near else 8 if mid else 6)
  lat((-.018,0,0),[(h*1.05,R*.11),(h*1.13,R*.10)],14,sides=12 if master else 8 if near else 5)
  # Soot-dark utilitarian curved pouring spout, no active steam/flow.
  if not dam:tube([(R*.70,0,h*.42),(R*.93,0,h*.48),(R*1.08,0,h*.72),(R*1.23,0,h*.94)],[R*.18,R*.14,R*.10,R*.075],tile,10 if master else 7 if near else 5 if mid else 4)
  n=18 if master else 10 if near else 6 if mid else 4
  p=[(R*.86*math.cos(j*PI/n)-.018,.01,h*.78+(H-h*.78)*math.sin(j*PI/n)) for j in range(n+1)]
  tube(p,[R*.036]*len(p),14,8 if master else 6 if near else 4 if mid else 3)
  if maint:box((-.18,-.08,.045),(.13,.10,.07),5)
 if i==3:
  R=W*.34;h=H*.86;z=.07
  # Standalone closed firebox facade, upper vessel and chimney silhouette.
  box((0,0,z+.22),(W*.74,W*.65,.44),4 if used else 14)
  box((0,-W*.335,z+.23),(W*.47,.052,.30),4)
  box((W*.12,-W*.38,z+.24),(.074,.06,.043),12)
  lat((0,0,z+.44),[(.004,R*.94),(.05,R),(h*.58,R*.98),(h*.61,R*.91)],12 if used else 15,wobble=.008)
  lat((0,0,z+.44),[(h*.60,R*.91),(h*.64,R*.95),(h*.67,R*.83)],14,sides=18 if master else 12 if near else 8 if mid else 6)
  if not dam:tube([(R*.65,R*.44,z+.48),(R*.71,R*.44,H*.90),(R*.71,R*.44,H*.99)],[.06,.06,.051],4,10 if master else 6 if near else 4)
  if maint:box((W*.47,.06,.09),(.23,.20,.17),5)
 if i==4:
  # Elevated roof service component; not a standalone storage building.
  X=W*.76;Y=W*.53;z=H*.45;h=H-z
  for side in (-1,1):
   for ss in (-1,1):beam((side*X*.44,ss*Y*.44,.008),(side*X*.44,ss*Y*.44,z),.085,14)
  for side in (-1,1):beam((-X*.41,side*Y*.41,.08),(X*.41,side*Y*.41,z*.90),.056,14)
  box((0,0,z),(X*1.05,Y*1.05,.075),12)
  box((0,0,z+h*.45),(X,Y,h*.80),12 if used else 0)
  box((0,0,z+h*.86),(X*1.04,Y*1.04,.075),15)
  tube([(X*.29,-Y*.50,z+h*.34),(X*.29,-Y*.58,z+h*.29),(X*.29,-Y*.58,.17)],[.030]*3,14,8 if master else 6 if near else 4 if mid else 3)
  if not far:
   for j in range(4 if master else 2 if near else 1):
    box((0,-Y*.51,z+h*(.22+.15*j)),(X*.86,.025,.035),12)
  if dam:box((X*.30,Y*.48,z+h*.39),(.15,.07,.19),4)
  if maint:box((X*.25,-Y*.30,z+.12),(.23,.18,.16),5)
 if i==5:
  # Cast-metal outdoor hand pump; no well shaft or actual pumping process.
  R=W*.18;h=H
  box((0,0,.045),(W*.52,W*.50,.09),1)
  lat((0,0,0),[(.087,R*.85),(.12,R),(h*.50,R*.86),(h*.75,R*.93),(h*.82,R*.82),(h*.84,R*.65)],12 if used else 8,wobble=.009)
  tube([(R*.48,0,h*.66),(R*1.22,0,h*.66),(R*1.62,0,h*.60),(R*1.77,0,h*.51)],[R*.29,R*.27,R*.22,R*.16],8,10 if master else 7 if near else 5 if mid else 4)
  pivot=V((-.02,0,h*.77))
  if not dam and not omit_moving:tube([pivot,pivot+V((-W*.27,0,H*.10)),pivot+V((-W*.43,0,-H*.11))],[.020,.023,.030],14,8 if master else 6 if near else 4 if mid else 3)
  if maint:box((W*.28,-.055,.09),(.16,.12,.13),5)
 if i==6:
  # Roof heater collector and closed storage cylinder, no heat-transfer design.
  X=W*.78;Y=W*.47;z=.08;top=H*.66
  for side in (-1,1):
   beam((side*X*.42,-Y*.48,z),(side*X*.42,Y*.40,top),.062,14)
   beam((side*X*.42,Y*.40,z),(side*X*.42,Y*.40,top),.055,14)
  # Flat dark collector, visually readable rows but no solar performance claim.
  p=[(-X*.5,-Y*.51,z+.05),(X*.5,-Y*.51,z+.05),(X*.5,Y*.43,top),(-X*.5,Y*.43,top)]
  m.face(p,12 if used else 11)
  for j in range(4):beam(p[j],p[(j+1)%4],.045,12)
  n=16 if master else 9 if near else 4 if mid else 2
  for j in range(n):
   f=(j+.5)/n;x=-X*.48+X*.96*f;beam((x,-Y*.49,z+.055),(x,Y*.41,top+.003),.013,14)
  R=H*.17;cx=0;cy=Y*.42;cz=top+R*.75
  tube([(-X*.48,cy,cz),(X*.48,cy,cz)],[R,R],15,24 if master else 14 if near else 10 if mid else 7)
  tube([(-X*.48,cy,cz),(-X*.51,cy,cz)],[R*.83,R*.80],12,16 if master else 10 if near else 6)
  if dam:box((X*.14,-Y*.14,z+.30),(.18,.035,.10),4)
  if maint:box((X*.30,-Y*.38,.13),(.20,.17,.13),5)
 if i==7:
  # Exterior compressor housing and closed thermal storage. Fan art is
  # optional moving rotor only; no electricity, heat or pressure simulation.
  X=W*.52;Y=W*.50;z=.10;hh=H*.47
  box((-.22,0,z+hh*.5),(X,Y,hh),12 if used else 15)
  box((-.22,0,.055),(X*1.02,Y*1.05,.11),12)
  cx=-.22;cy=-Y*.5-.034;cz=z+hh*.53;R=X*.33
  tube([(cx,cy+.02,cz),(cx,cy,cz)],[R*1.04,R],4,24 if master else 14 if near else 10 if mid else 7)
  # Decorative blades visible behind sparse protective grille; alternate
  # companion rotates this exact visual component.
  if not omit_moving and not dam:
   for j in range(5 if master or near else 4 if mid else 3):
    a=j*TAU/(5 if master or near else 4 if mid else 3);u=V((math.cos(a),0,math.sin(a)));v=V((-math.sin(a),0,math.cos(a)));c=V((cx,cy-.025,cz));m.face([c+u*R*.15-v*R*.06,c+u*R*.84-v*R*.14,c+u*R*.67+v*R*.16,c+u*R*.18+v*R*.07],12)
  n=9 if master else 5 if near else 3 if mid else 2
  for j in range(n):
   x=cx+R*(-.72+1.44*j/max(1,n-1));l=(max(0,R*R-(x-cx)**2))**.5;beam((x,cy-.04,cz-l),(x,cy-.04,cz+l),.018,14)
  box((-.22,Y*.5+.03,z+hh*.80),(X*.63,.06,hh*.19),12)
  Rt=W*.19;h=H*.94;tx=W*.30
  lat((tx,.08,0),[(.006,Rt*.87),(.04,Rt),(h*.83,Rt*.98),(h*.91,Rt*.92),(h*.98,Rt*.82)],12 if used else 15,sides=24 if master else 14 if near else 10 if mid else 7)
  if not far:tube([(tx-Rt*.72,0,h*.26),(.12,-Y*.35,h*.25),(-.08,-Y*.35,z+hh*.39)],[.024,.024,.026],14,6 if master or near else 4)
  if maint:box((-.40,-Y*.39,.14),(.24,.20,.18),5)
 if i==8:
  # Closed holding tank outer shell. No displayed waste or underground area.
  X=W*.77;R=W*.22;cz=H*.53
  tube([(-X*.48,0,cz),(-X*.45,0,cz),(X*.45,0,cz),(X*.48,0,cz)],[R*.78,R,R,R*.78],12 if used else 8,24 if master else 14 if near else 10 if mid else 7)
  for side in (-1,1):box((side*X*.31,0,.12),(.27,R*1.54,.24),14)
  for side in (-1,1):
   if not far:tube([(side*X*.31,-R*.66,cz-R*.65),(side*X*.31,-R,cz),(side*X*.31,R*.0,cz+R),(side*X*.31,R,cz),(side*X*.31,R*.66,cz-R*.65)],[.029]*5,14,7 if master else 5 if near else 4)
  lat((X*.16,0,cz+R*.93),[(0,.15),(.055,.15),(.075,.13)],14,sides=16 if master else 10 if near else 6)
  if not dam:tube([(-X*.30,0,cz+R*.93),(-X*.30,0,cz+R+.14),(-X*.38,0,cz+R+.14)],[.045,.045,.038],14,10 if master else 6 if near else 4)
  if maint:box((X*.55,-R*.61,.10),(.24,.17,.18),5)
 if i==9:
  # Surface inspection access only. Underlying shaft/network is abstract.
  X=W*.94;R=W*.39;h=H
  box((0,0,.07),(X,X,.14),1)
  lat((0,0,0),[(.138,R*1.04),(.16,R*1.04),(.172,R*.99)],14,sides=32 if master else 18 if near else 12 if mid else 8)
  lat((0,0,0),[(.169,R*.91),(.182,R*.93),(.185,R*.88)],12 if used else 4,wobble=.03 if dam else .007,sides=32 if master else 18 if near else 12 if mid else 8)
  # Recessed knurled pattern and lift grip represented by relief strips.
  n=9 if master else 5 if near else 3 if mid else 2
  for j in range(n):
   f=-.68+1.36*j/max(1,n-1);x=R*f;L=R*(max(0,.74-f*f))**.5
   box((x,0,.188),(.012,L*2,.006),14)
  if dam:stone((R*.83,R*.42,.145),.056,.037,.026,1,5,2)
  if maint:box((X*.45,-X*.31,.062),(.14,.11,.09),5)
 return m
root=scene.collection;col=bpy.data.collections.new('OriginFall outdoor food props source');root.children.link(col)
records=[];export=[];masters=[]
for i,(n,name,desc,W,H) in enumerate(DATA):
 aid=f'HUT-{n:06}';sub=bpy.data.collections.new(aid+' '+name);col.children.link(sub);loc=(i%5*5,i//5*5,0);rec={'id':aid,'name':name,'description':desc,'source':'docs/infrastructure/households/originfall_household_utilities_sanitation_master_plan_001_HUT_000001_000142.md.gz','source_sha':'57ee5bd9d945d228ff1853274dc705df39e38fdd','scope':'Exterior-visible household fixture/service object, representative art only. No resource ID assignment, service connection, water flow, health or sanitation implementation. Clean LOD and visible used/damaged/maintenance state artwork; operation-linked animations not implemented.','lods':{}}
 for tier in ('MASTER','R0','R1','R2'):
  o=create(i,tier).obj(aid+'_'+tier,sub,loc if tier=='MASTER' else (0,0,0));o['asset_id']=aid;o['tier']=tier;o.data.calc_loop_triangles();rec['lods'][tier]={'triangles':len(o.data.loop_triangles),'vertices':len(o.data.vertices)}
  if tier=='MASTER':masters.append(o)
  else:export.append(o);o.hide_set(True);o.hide_render=True
 rec['states']={}
 for state in ('used','damaged','maintenance'):
  o=create(i,'R1',state).obj(aid+'_'+state,sub,(0,0,0));o['asset_id']=aid;o['state']=state;o.data.calc_loop_triangles();rec['states'][state]={'triangles':len(o.data.loop_triangles),'vertices':len(o.data.vertices)};export.append(o);o.hide_set(True);o.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Household_Water_Utility_002.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export[0];bpy.ops.export_scene.gltf(filepath=str(out/'Household_Water_Utility_002.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
for o in export:o.select_set(False);o.hide_set(True);o.hide_render=True
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.54,.65,.76,1);world.node_tree.nodes['Background'].inputs[1].default_value=.9
def aim(o,p):o.rotation_euler=(V(p)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=2.4;sun.rotation_euler=(.45,-.5,-.65)
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=False;scene.render.resolution_x=420;scene.render.resolution_y=420;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True;scene.view_settings.view_transform='AgX'
for i,o in enumerate(masters):
 for q in masters:q.hide_render=True
 o.hide_render=False;span=max(o.dimensions);p=o.location+V((0,0,o.dimensions.z*.47));cam.location=p+V((span*.8,-span,span*.85));aim(cam,p);cam.data.ortho_scale=max(.15,span*1.38);scene.render.filepath=str(out/(o.name+'.png'));bpy.ops.render.render(write_still=True);o.hide_render=True
(out/'manifest.json').write_text(json.dumps({'pack':'Household Water Utility 002','records':records,'blender':bpy.app.version_string,'notes':'Exterior household hygiene props only. One shared natural material atlas. R0/R1/R2 plus visual state meshes; operation animation and gameplay not implemented.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ('MASTER','R0','R1','R2')]) for r in records])
