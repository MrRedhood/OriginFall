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
 (6,'Portable camp toilet','closed weatherproof portable privacy cabin; no indoor geometry or person',1.25,2.2),
 (17,'River bathing platform','broad low timber bathing platform with stepped water access, rail and support piles',3.7,1.28),
 (18,'Stone wash basin','single low carved stone washing bowl on pedestal, no water-safety claim',.76,.69),
 (19,'Wooden wash tub','wide shallow staved wooden tub, rounded metal/rope exterior hoops',.82,.48),
 (20,'Communal bathing pool','open-air stone-lined pool with broad descending steps and exterior stone rim',4.8,.56),
 (23,'Hand-pump shower','external shower upright, hand pump silhouette, wood platform and partial privacy panel',1.18,2.28),
 (24,'Gravity-fed shower','outdoor privacy enclosure with elevated covered header tank and external pipe silhouette',1.46,2.72),
 (29,'Laundry washboard','portable ribbed inclined washboard with timber surround and grip',.43,.57),
 (30,'Manual clothes wringer','compact stacked roller wringer with crank mounted over wooden wash tub',.86,.93),
 (33,'Clothes drying line','two timber supports, suspended cord and representative draped clean fabric',3.4,1.92),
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
 aid,name,_,W,H=DATA[i];m=Mesh(613712+i*5517);r=m.r;master=lod=='MASTER';near=lod=='R0';mid=lod=='R1';far=lod=='R2'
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
  # Exterior closed portable enclosure only, no toilet interior geometry.
  X=W*.76;Y=W*.76;h=H*.85;z=.12
  box((0,0,.07),(X*1.05,Y*1.06,.14),12)
  box((0,0,z+h*.5),(X,Y,h),12 if used else 0)
  if not dam:
   box((0,0,z+h),(X*1.06,Y*1.05,.10),2)
   # Subtle raised molded roof, unlike double-door food storage cabinet.
   A=X*.5;B=Y*.5
   m.face([(-A,-B,z+h+.05),(A,-B,z+h+.05),(A,0,z+h+.15),(-A,0,z+h+.15)],2)
   m.face([(-A,0,z+h+.15),(A,0,z+h+.15),(A,B,z+h+.05),(-A,B,z+h+.05)],2)
   for side in (-1,1):m.face([(side*A,-B,z+h+.05),(side*A,B,z+h+.05),(side*A,0,z+h+.15)],2)
  else:
   box((-.12,0,z+h-.035),(X*.80,Y*1.01,.11),12,.025)
  # Clearly closed exterior panel, hinge and latch, no open door.
  box((0,-Y*.5-.023,z+h*.47),(X*.78,.046,h*.80),0 if not used else 8)
  box((X*.22,-Y*.5-.065,z+h*.51),(.087,.063,.038),14)
  box((0,-Y*.5-.060,z+h*.78),(.12,.018,.07),12)
  if not far:
   for side in (-1,1):
    for k in range(5 if master else 3 if near else 1):box((side*X*.515,-Y*.36+k*Y*.18,z+h*.47),(.026,.034,h*.71),0 if not used else 12)
  for side in (-1,1):
   box((side*X*.30,-Y*.5-.045,z+h*.73),(.035,.029,.095),2)
  n=9 if master else 5 if near else 3 if mid else 1
  for j in range(n):
   zz=z+h*.80+j*.035;box((0,Y*.51,zz),(X*.43,.018,.012),14)
  tube([(X*.25,Y*.22,z+h-.05),(X*.25,Y*.22,z+h+.11),(X*.25,Y*.22,z+h+.17)],[.055,.050,.058],14,10 if master else 6 if near else 4)
  if maint:box((X*.55,-Y*.25,.18),(.22,.25,.23),5)
 if i==1:
  # Low broader bathing deck with descending steps rather than a mooring jetty.
  X=W*.80;Y=W*.64;z=H*.52
  n=18 if master else 12 if near else 7 if mid else 4
  for j in range(n):
   if dam and j==n//2:continue
   y=-Y*.49+(j+.5)*Y/n;box((0,y,z),(X,Y/n*.94,.077),6 if used else 5)
  for side in (-1,1):
   for ss in (-1,1):beam((side*X*.42,ss*Y*.43,.006),(side*X*.42,ss*Y*.43,z),.12,6)
  # Descending steps exposed at one end; no terrain or actual connected water.
  if far:
   box((X*.51,0,z-.13),(.29,Y*.66,.075),5)
   box((X*.51+.375,0,z-.39),(.53,Y*.66,.16),5)
  else:
   for j in range(3):box((X*.51+.25*j,0,z-.13*(j+1)),(.29,Y*.66,.075),5 if not used else 6)
  for side in (-1,1):
   for k in range(3 if master or near else 2):
    p=(-X*.43+k*X*.36 if (master or near) else -X*.43+k*X*.76,side*Y*.48,z)
    beam(p,(p[0],p[1],H*.97),.058,6)
   if not(dam and side==1):beam((-X*.44,side*Y*.48,H*.91),(X*.34,side*Y*.48,H*.91),.06,5)
  if maint:box((-.15,0,z+.09),(X*.64,.10,.07),6,.13)
 if i==2:
  R=W*.43;h=H*.77
  lat((0,0,0),[(.006,R*.63),(.06,R*.74),(h*.40,R*.55),(h*.58,R*.66)],1,wobble=.025)
  rings=[(h*.55,R*.53),(h*.62,R*.80),(h*.81,R),(h*.93,R*.98),(h*.99,R*.93),(h*.98,R*.77),(h*.76,R*.66),(h*.60,R*.29)]
  if far:rings=[(h*.55,R*.53),(h*.82,R),(h*.97,R*.93),(h*.97,R*.74),(h*.61,R*.29)]
  lat((0,0,0),rings,12 if used else 1,wobble=.075 if dam else .026)
  if used:m.disk((0,0,h*.83),R*.70,11,N)
  if dam:stone((R*.95,0,.043),.065,.045,.055,1,4,2)
  if maint:box((R*.75,0,.055),(.18,.12,.10),5)
 if i==3:
  R=W*.48;h=H*.92
  rings=[(.008,R*.70),(.045,R*.76),(h*.42,R*.93),(h*.88,R),(h*.98,R*.97),(h*.98,R*.87),(h*.72,R*.81),(.05,R*.66)]
  if far:rings=[(.008,R*.70),(h*.45,R*.94),(h*.98,R*.97),(h*.98,R*.87),(.05,R*.66)]
  lat((0,0,0),rings,6 if used else 5,wobble=.06 if dam else .017)
  for j in range(2 if not far else 1):
   z=h*(.23+.57*j)
   if dam and j==1:continue
   R2=R*(.89+.11*j);lat((0,0,z),[(0,R2),(.02,R2*1.035),(.04,R2)],14,sides=20 if master else 12 if near else 8 if mid else 6,cap0=False,cap1=False)
  if master or near:
   for k in range(24 if master else 13):
    a=k*TAU/(24 if master else 13);q=V((R*.768*math.cos(a),R*.768*math.sin(a),.046));p=V((R*.939*math.cos(a),R*.939*math.sin(a),h*.43));v=V((R*1.008*math.cos(a),R*1.008*math.sin(a),h*.88));side=V((-math.sin(a),math.cos(a),0))*.004
    m.face([q-side,q+side,p+side,p-side],6);m.face([p-side,p+side,v+side,v-side],6)
  if used:m.disk((0,0,h*.64),R*.82,11,N)
  if maint:box((R*.63,0,.035),(.21,.13,.05),5)
 if i==4:
  # Outdoor basin: decorative water plane only, no potable or treatment claim.
  X=W*.83;Y=W*.61;h=H
  basin(0,0,.012,X,Y,h,1,12 if maint else 11,.17 if not dam else .14)
  for side in (-1,1):
   if dam and side==1:continue
   box((0,side*(Y*.5-.025),h+.006),(X,.27,.13),12 if used else 2)
  for side in (-1,1):box((side*(X*.5-.025),0,h+.006),(.27,Y-.24,.13),2)
  # Broad visible basin steps, reaching water plane rather than underground.
  for j in range(3):box((-X*.40+.27*j,0,h-.14*j),(.31,Y*.38,.13),1)
  if master or near:
   for side in (-1,1):
    for j in range(6 if master else 3):
     xx=-X*.46+X*.92*j/(5 if master else 2);box((xx,side*(Y*.5-.025),h+.073),(.021,.25,.008),12)
  if maint:box((X*.20,0,h+.08),(X*.28,Y*.66,.045),5)
 if i==5:
  X=W*.77;Y=W*.65;z=.16
  n=8 if master else 5 if near else 3 if mid else 2
  for j in range(n):
   if dam and j==1:continue
   y=-Y*.47+(j+.5)*Y/n;box((0,y,z),(X,Y/n*.92,.07),6 if used else 5)
  beam((-X*.44,Y*.37,z),(-X*.44,Y*.37,H*.90),.075,6)
  # Exterior generic shower pipe and head; no connected water flow.
  if not dam:tube([(-X*.36,Y*.29,z),(-X*.36,Y*.29,H*.91),(-X*.16,Y*.12,H*.96),(0,0,H*.95)],[.024,.024,.020,.020],14,8 if master else 6 if near else 4)
  if not dam:lat((0,0,H*.91),[(0,.11),(.025,.11),(.042,.05)],15,sides=16 if master else 10 if near else 6)
  # Small external hand pump casing and static leverage handle.
  lat((-X*.29,-Y*.25,z),[(0,.075),(.12,.075),(.22,.06),(.25,.064)],14,sides=16 if master else 10 if near else 6)
  if not omit_moving:tube([(-X*.29,-Y*.25,z+.22),(-X*.05,-Y*.25,z+.34),(X*.10,-Y*.25,z+.34)],[.018,.018,.027],5,6 if master or near else 4)
  if maint:box((X*.34,Y*.28,z+.07),(.21,.16,.13),5)
 if i==6:
  # Closed exterior privacy enclosure and elevated sealed tank, not a shower
  # interior or validated gravity/head/sanitation system.
  X=W*.76;Y=W*.71;h=H*.69;z=.10
  box((0,0,z*.5),(X*1.02,Y*1.02,z),12)
  for side in (-1,1):
   for ss in (-1,1):beam((side*X*.46,ss*Y*.46,z),(side*X*.46,ss*Y*.46,h+.19),.075,6)
  box((0,Y*.47,(z+h)*.5),(X,.065,h-z),12 if used else 9)
  for side in (-1,1):
   if dam and side==1:box((side*X*.48,0,(z+h)*.5),(.06,Y*.68,h-z),12)
   else:box((side*X*.48,0,(z+h)*.5),(.06,Y,h-z),12 if used else 9)
  box((0,-Y*.47,(z+h)*.5),(X*.91,.057,h-z),13 if not used else 12)
  for side in (-1,1):beam((-X*.49,side*Y*.49,h+.12),(X*.49,side*Y*.49,h+.12),.08,5)
  box((0,0,h+.17),(X*.97,Y*.97,.065),5)
  R=W*.30;hh=H-h-.22
  lat((0,0,h+.22),[(.004,R*.87),(.055,R),(hh*.82,R*.97),(hh*.91,R*.88),(hh*.95,R*.78)] if not far else [(.004,R*.87),(hh*.82,R*.97),(hh*.95,R*.78)],12 if used else 8,sides=24 if master else 14 if near else 10 if mid else 7)
  tube([(X*.42,0,h+.45),(X*.58,0,h+.43),(X*.58,0,h*.36)],[.024]*3,14,6 if master or near else 4 if mid else 3)
  if maint:box((X*.57,-Y*.32,.18),(.22,.23,.25),5)
 if i==7:
  # Ribbed hand washboard with slanted corrugations and readable wooden grip.
  X=W*.92;z0=.025;z1=H*.92;Y=.24
  for side in (-1,1):beam((side*X*.48,-Y*.48,z0),(side*X*.48,Y*.48,z1),.037,6)
  for f in (.08,.90):
   yy=-Y*.48+Y*.96*f;zz=z0+(z1-z0)*f;beam((-X*.48,yy,zz),(X*.48,yy,zz),.043,5)
  # Continuous backing sheet prevents floating bars at far LOD. Surface
  # appears as corrugated pressed washboard metal rather than a ladder.
  yy0=-Y*.48+Y*.96*.12;zz0=z0+(z1-z0)*.12;yy1=-Y*.48+Y*.96*.87;zz1=z0+(z1-z0)*.87
  m.face([(-X*.42,yy0+.017,zz0),(X*.42,yy0+.017,zz0),(X*.42,yy1+.017,zz1),(-X*.42,yy1+.017,zz1)],12 if used else 15)
  # Fine visible corrugation geometry; far stage uses broad proxy plane.
  n=21 if master else 14 if near else 8 if mid else 4
  for j in range(n):
   if dam and j==n//2:continue
   f=.16+.70*j/max(1,n-1);yy=-Y*.48+Y*.96*f;zz=z0+(z1-z0)*f
   beam((-X*.41,yy-.008,zz),(X*.41,yy-.008,zz),.020,12 if used else 15)
  if used:box((X*.10,.042,z1*.56),(X*.31,.046,H*.18),13,.12)
  if maint:box((X*.58,-Y*.24,.06),(.11,.09,.085),5)
 if i==8:
  # Vertical stacked clothes wringer mounted over a wide wash tub, different
  # from crop crusher. Decorative clean cloth only; no mechanism engineering.
  R=W*.43;h=H*.47
  lat((0,0,0),[(.006,R*.70),(.035,R*.76),(h*.81,R),(h*.96,R*.98),(h*.96,R*.87),(.05,R*.66)],6 if used else 5,sides=24 if master else 14 if near else 10 if mid else 7)
  X=W*.75;z=h+.12
  for side in (-1,1):
   beam((side*X*.41,0,h*.83),(side*X*.41,0,H*.94),.058,14)
  box((0,0,H*.90),(X*.90,.11,.072),14)
  for j in range(2):
   zz=z+j*.12;tube([(-X*.39,0,zz),(X*.39,0,zz)],[.049,.049],15,16 if master else 10 if near else 6)
  if not dam and not omit_moving:tube([(X*.39,0,z+.12),(X*.51,0,z+.12),(X*.51,.12,z+.21),(X*.58,.12,z+.21)],[.020,.020,.016,.028],14,8 if master else 6 if near else 4)
  if used:m.face([(-X*.30,-.06,z+.055),(X*.30,-.06,z+.055),(X*.26,-.23,h*.55),(-X*.26,-.23,h*.55)],13)
  if maint:box((R*.62,-R*.55,.09),(.20,.17,.16),6)
 if i==9:
  # Exterior clothesline, representative fabric (not actual clothing inventory).
  X=W*.86;z=H*.87
  for side in (-1,1):
   height=z*(.91 if dam and side==1 else 1);beam((side*X*.49,0,.005),(side*X*.49,.015,height),.075,6)
   beam((side*X*.49,.32,.005),(side*X*.49,0,height*.42),.055,5)
  n=20 if master else 12 if near else 7 if mid else 4
  pts=[(-X*.49+X*.98*j/n,0,z*(.96-.08*math.sin(j*PI/n) - (.07*j/n if dam else 0))) for j in range(n+1)];tube(pts,[.012]*len(pts),10,5 if master else 4 if near else 3)
  count=4 if master or near else 3 if mid else 2
  if dam:count=2
  for j in range(count):
   x=-X*.34+j*X*.68/max(1,count-1);w=X*(.15+.02*(j%2));hh=H*(.31+.07*(j%3))
   topz=z*(.96-.08*math.sin((x/X+.5)*PI))
   seg=9 if master else 5 if near else 3 if mid else 2
   for k in range(seg):
    xx=x-w/2+w*k/seg;xx2=x-w/2+w*(k+1)/seg;yy=.035*math.sin(k*2.3);yy2=.035*math.sin((k+1)*2.3)
    m.face([(xx,0,topz),(xx2,0,topz),(xx2,yy2,topz-hh*(.95+.05*math.cos(k))), (xx,yy,topz-hh*(.95+.05*math.cos(k+1)))],12 if used else (13 if j%2 else 8))
  if maint:beam((X*.42,-.15,.006),(X*.35,.1,z*.62),.06,5)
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
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Household_Exterior_Hygiene_001.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export[0];bpy.ops.export_scene.gltf(filepath=str(out/'Household_Exterior_Hygiene_001.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
for o in export:o.select_set(False);o.hide_set(True);o.hide_render=True
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.54,.65,.76,1);world.node_tree.nodes['Background'].inputs[1].default_value=.9
def aim(o,p):o.rotation_euler=(V(p)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=2.4;sun.rotation_euler=(.45,-.5,-.65)
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=False;scene.render.resolution_x=420;scene.render.resolution_y=420;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True;scene.view_settings.view_transform='AgX'
for i,o in enumerate(masters):
 for q in masters:q.hide_render=True
 o.hide_render=False;span=max(o.dimensions);p=o.location+V((0,0,o.dimensions.z*.47));cam.location=p+V((span*.8,-span,span*.85));aim(cam,p);cam.data.ortho_scale=max(.15,span*1.38);scene.render.filepath=str(out/(o.name+'.png'));bpy.ops.render.render(write_still=True);o.hide_render=True
(out/'manifest.json').write_text(json.dumps({'pack':'Household Exterior Hygiene 001','records':records,'blender':bpy.app.version_string,'notes':'Exterior household hygiene props only. One shared natural material atlas. R0/R1/R2 plus visual state meshes; operation animation and gameplay not implemented.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ('MASTER','R0','R1','R2')]) for r in records])
