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
 (89,'Household greywater filter','low closed exterior filtration service cabinet with access caps and symbolic pipe stubs',1.23,.88),
 (95,'Sewer odor control vent','standing exterior capped sewer ventilation post on small surface collar',.50,1.50),
 (101,'Covered refuse barrel','closed reinforced lidded refuse barrel with handle and foot base, no displayed contents',.70,.91),
 (106,'Recycling sorting bench','outdoor segmented workbench with empty separated collection trays and labeled-neutral divisions',1.82,1.01),
 (108,'Organic waste compost bin','rectangular closed timber compost enclosure, slats, exterior lid and latch',1.15,1.02),
 (119,'Open hearth ventilation hood','freestanding tapered exterior canopy hood and flue on visible supports, no hearth duplicate',1.72,2.45),
 (120,'Roof smoke vent','roof attachment exterior curb and low louvered monitor vent with weather cap',.96,.67),
 (130,'Room air conditioner','exterior wall-mount window air conditioner sleeve with protective grille and support brackets',.92,.58),
 (141,'Backup home battery cabinet','closed compact exterior wall/pad-mounted battery cabinet with opaque indicator and connection cover',.76,1.23),
 (142,'Home emergency generator enclosure','closed skid-mounted exterior generator housing, service panel and vent grille',1.22,.91),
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
 aid,name,_,W,H=DATA[i];m=Mesh(891420+i*5517);r=m.r;master=lod=='MASTER';near=lod=='R0';mid=lod=='R1';far=lod=='R2'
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
  # Closed exterior service box, decorative interfaces not actual filter design.
  X=W*.92;Y=W*.56;z=.065;h=H*.79
  box((0,0,z+h*.5),(X,Y,h),12 if used else 8)
  box((0,0,z*.5),(X*1.03,Y*1.05,z),1)
  box((0,0,z+h),(X*1.02,Y*1.02,.064),2)
  for side in (-1,1):
   cx=side*X*.24;lat((cx,0,z+h),[(.02,.13),(.055,.14),(.081,.12)],12,sides=16 if master else 10 if near else 6)
  # Distinct visible access plates and closed side connection cap.
  box((0,-Y*.51,z+h*.44),(X*.68,.04,h*.55),0 if not used else 12)
  for ss in (-1,1):
   box((ss*X*.25,-Y*.54,z+h*.52),(.045,.045,.07),14)
  if not dam:
   tube([(-X*.50,0,z+h*.72),(-X*.57,0,z+h*.72),(-X*.57,0,z+h*.91)],[.042,.042,.035],14)
  tube([(X*.50,0,z+h*.28),(X*.61,0,z+h*.28)],[.047,.042],12)
  if maint:box((X*.50,-Y*.35,.12),(.22,.20,.18),5)
 if i==1:
  # Narrow capped exterior vent post, no underground or gas system.
  R=W*.17;h=H
  box((0,0,.05),(W*.64,W*.64,.10),1)
  lat((0,0,0),[(.10,R*1.18),(.15,R*1.18),(h*.83,R),(h*.92,R*.94)],12 if used else 8,sides=20 if master else 14 if near else 10 if mid else 7)
  if not dam:
   lat((0,0,0),[(h*.91,R*1.38),(h*.95,R*1.55),(h*.99,R*1.31),(h*1.015,R*.60)],14,sides=24 if master else 14 if near else 10 if mid else 7)
  n=12 if master else 8 if near else 4 if mid else 3
  for j in range(n):
   a=j*TAU/n;p=V((R*.94*math.cos(a),R*.94*math.sin(a),h*.85));q=p+V((0,0,h*.055));tube([p,q],[.010,.010],4,4 if master or near else 3)
  if maint:box((W*.35,0,.10),(.16,.15,.17),5)
 if i==2:
  # Closed covered refuse barrel. No waste/body depictions. The optional
  # lid opens a little over an opaque empty top, no contents modeled.
  R=W*.45;h=H*.88
  rings=[(.006,R*.82),(.05,R*.89),(h*.32,R*.99),(h*.78,R),(h*.98,R*.98)]
  if far:rings=[(.006,R*.82),(h*.48,R),(h*.98,R*.98)]
  lat((0,0,0),rings,12 if used else 8,wobble=.035 if dam else .012)
  for j in range(2 if (master or near) and not maint else 1):
   z=h*(.16+.63*j);rr=R*(1.026 if j else .973);lat((0,0,z),[(0,rr),(.023,rr*1.045),(.042,rr)],14,sides=16 if master else 10 if near else 12 if mid else 8,cap0=False,cap1=False)
  if not omit_moving:
   lat((0,0,0),[(h*.965,R*1.01),(h*.992,R*1.045),(h*1.025,R*.96)],14,wobble=.03 if dam else .01)
   tube([(-R*.24,0,h*1.022),(-R*.12,0,h*1.09),(R*.12,0,h*1.09),(R*.24,0,h*1.022)],[.021]*4,12,7 if master else 5 if near else 4)
  for side in (-1,1):
   box((side*R*.95,0,h*.73),(.052,.15,.07),14)
  if maint:box((R*.66,-.13,.08),(.17,.16,.13),5)
 if i==3:
  # Empty segregated outdoor sorting trays, not an actual sorting process.
  X=W*.86;Y=W*.57;z=H*.70;stand(0,0,z,X,Y,6,.064);box((0,0,z),(X,Y,.055),5)
  if far:
   for j in range(3):
    x=(j-1)*X*.31;box((x,0,z+.058),(X*.28,Y*.79,.045),2 if j==1 else 5)
   for side in (-1,1):
    y=side*Y*.39;m.face([(-X*.45,y,z+.075),(X*.45,y,z+.075),(X*.45,y,z+.22),(-X*.45,y,z+.22)],5)
   for j in range(4):
    x=-X*.465+j*X*.31;m.face([(x,-Y*.39,z+.075),(x,Y*.39,z+.075),(x,Y*.39,z+.22),(x,-Y*.39,z+.22)],5)
  else:
   for j in range(3):
    x=(j-1)*X*.31
    if dam and j==2:box((x,0,z+.065),(X*.27,Y*.80,.04),6)
    else:basin(x,0,z+.035,X*.28,Y*.80,.185,12 if used else (2 if j==1 else 5),None,.045)
    if master or near:box((x,-Y*.43,z+.16),(X*.15,.045,.035),14)
  box((0,Y*.44,z+.25),(X,.057,.23),5)
  if maint:box((X*.38,Y*.19,z+.25),(.17,.15,.13),5)
 if i==4:
  # Closed slatted compost bin, no decomposing waste visual.
  X=W*.88;Y=W*.73;h=H*.80;z=.06
  box((0,0,z+h*.48),(X*.97,Y*.97,h*.96),6 if used else 5)
  for side in (-1,1):
   for ss in (-1,1):box((side*X*.48,ss*Y*.48,h*.50),(.07,.07,h),6)
  n=10 if master else 6 if near else 3 if mid else 2
  for j in range(n):
   zz=z+h*.11+h*.75*j/max(1,n-1)
   for side in (-1,1):
    if dam and j==n//2 and side==1:continue
    box((0,side*Y*.51,zz),(X,.028,h*.062),6)
  if not omit_moving:
   box((0,0,h+z),(X*1.045,Y*1.06,.073),5)
   beam((-X*.29,-Y*.21,h+z+.055),(X*.29,-Y*.21,h+z+.055),.055,6)
  box((0,-Y*.54,h*.84),(.09,.06,.07),14)
  if maint:box((X*.52,-Y*.35,.09),(.22,.15,.16),5)
 if i==5:
  # Exterior canopy hood over shared hearth, no duplicate hearth or fire.
  X=W*.80;Y=W*.69;z=H*.58;top=H*.78
  for side in (-1,1):
   for ss in (-1,1):beam((side*X*.45,ss*Y*.45,.006),(side*X*.45,ss*Y*.45,z+.09),.075,6)
  # Tapered geometric exhaust canopy, open silhouette visible underside only.
  p=[V((-X*.49,-Y*.49,z)),V((X*.49,-Y*.49,z)),V((X*.49,Y*.49,z)),V((-X*.49,Y*.49,z))]
  q=[V((-X*.14,-Y*.14,top)),V((X*.14,-Y*.14,top)),V((X*.14,Y*.14,top)),V((-X*.14,Y*.14,top))]
  for j in range(4):
   k=(j+1)%4
   if dam and j==1:continue
   m.face([p[j],p[k],q[k],q[j]],4 if used else 14)
  for j in range(4):beam(p[j],p[(j+1)%4],.055,12)
  tube([(0,0,top),(0,0,H*.94),(0,0,H*.99)],[.13,.13,.10],4,12 if master else 8 if near else 6 if mid else 4)
  if not dam:tube([(0,0,H*.99),(0,0,H*1.015)],[.18,.17],14,10 if master else 8 if near else 6)
  if maint:box((X*.35,-Y*.35,.12),(.24,.20,.20),5)
 if i==6:
  # Modular roof curb and short louvered monitor cap, not an entire roof.
  X=W*.82;Y=W*.66;h=H*.79
  box((0,0,.045),(X*1.06,Y*1.05,.09),12)
  box((0,0,h*.42),(X*.83,Y*.82,h*.78),4)
  # Closed louvers rendered as raised bars around visible sides.
  n=6 if master else 4 if near else 2 if mid else 1
  for j in range(n):
   zz=h*.30+h*.40*j/max(1,n-1)
   for side in (-1,1):
    box((0,side*Y*.43,zz),(X*.78,.024,.027),12)
    if master or near:box((side*X*.43,0,zz),(.024,Y*.69,.027),12)
  p=[(-X*.51,-Y*.51,h),(X*.51,-Y*.51,h),(X*.51,Y*.51,h),(-X*.51,Y*.51,h)]
  q=[(-X*.52,0,H),(X*.52,0,H)]
  m.face([p[0],p[1],q[1],q[0]],14 if used else 12);m.face([q[0],q[1],p[2],p[3]],14 if used else 12)
  if not dam:
   m.face([p[0],q[0],p[3]],14);m.face([p[1],p[2],q[1]],14)
  else:box((X*.26,Y*.11,h*.88),(.11,.09,.045),4)
  if maint:box((X*.47,-Y*.38,.09),(.17,.11,.12),5)
 if i==7:
  # Window-mounted exterior sleeve and bracket art, no building wall/interior.
  X=W*.90;Y=W*.62;h=H*.76;z=.12
  box((0,0,z+h*.5),(X,Y,h),12 if used else 15)
  for side in (-1,1):
   beam((side*X*.40,-Y*.39,z-.09),(side*X*.40,Y*.42,z-.09),.056,14)
   beam((side*X*.40,-Y*.39,z-.09),(side*X*.40,Y*.32,z-.18),.047,14)
  cy=-Y*.5-.023;cz=z+h*.5;R=h*.37
  tube([(0,cy+.02,cz),(0,cy,cz)],[R*1.04,R],4,20 if master else 14 if near else 10 if mid else 8)
  if not omit_moving and not dam:
   for j in range(5 if master or near else 4 if mid else 3):
    a=j*TAU/(5 if master or near else 4 if mid else 3);u=V((math.cos(a),0,math.sin(a)));v=V((-math.sin(a),0,math.cos(a)));c=V((0,cy-.024,cz));m.face([c+u*R*.13-v*R*.08,c+u*R*.82-v*R*.11,c+u*R*.60+v*R*.16,c+u*R*.18+v*R*.06],12)
  n=8 if master else 5 if near else 3 if mid else 2
  for j in range(n):
   x=R*(-.72+1.44*j/max(1,n-1));l=(max(0,R*R-x*x))**.5;beam((x,cy-.038,cz-l),(x,cy-.038,cz+l),.015,14)
  box((X*.32,cy-.006,cz),(X*.18,.022,h*.66),12)
  if maint:box((X*.43,Y*.14,.07),(.13,.10,.11),5)
 if i==8:
  # Closed external battery cabinet, no live wiring/cells or engineering.
  X=W*.77;Y=W*.55;z=.10;h=H-z
  box((0,0,z+h*.49),(X,Y,h*.97),12 if used else 15)
  box((0,0,z*.5),(X*1.07,Y*1.08,z),12)
  box((0,-Y*.5-.03,z+h*.55),(X*.83,.06,h*.78),0)
  box((0,-Y*.5-.071,z+h*.80),(X*.65,.023,h*.13),4)
  box((X*.14,-Y*.5-.088,z+h*.80),(X*.18,.016,h*.064),11)
  box((-X*.29,-Y*.5-.083,z+h*.52),(.055,.038,.048),14)
  for side in (-1,1):
   if not far:
    for j in range(7 if master else 4 if near else 2):box((side*X*.51,0,z+h*.20+j*.027),(.018,Y*.51,.015),12)
  if dam:box((X*.30,-Y*.56,z+h*.23),(.087,.026,.16),12,.08)
  if maint:box((X*.52,-Y*.25,.10),(.17,.13,.15),5)
 if i==9:
  # Shut generator enclosure exterior, no engine/gas/electrical design.
  X=W*.91;Y=W*.64;z=.13;h=H-z
  for side in (-1,1):box((0,side*Y*.39,.065),(X*1.05,.09,.13),14)
  box((0,0,z+h*.45),(X,Y,h*.89),12 if used else 8)
  p=[(-X*.49,-Y*.49,z+h*.89),(X*.49,-Y*.49,z+h*.89),(X*.49,Y*.49,z+h*.89),(-X*.49,Y*.49,z+h*.89)]
  q=[(-X*.48,-Y*.43,z+h),(X*.48,-Y*.43,z+h),(X*.48,Y*.43,z+h),(-X*.48,Y*.43,z+h)]
  for j in range(4):k=(j+1)%4;m.face([p[j],p[k],q[k],q[j]],15)
  m.face(q,15)
  box((-.18,-Y*.51,z+h*.46),(X*.52,.03,h*.72),0)
  box((-.02,-Y*.54,z+h*.49),(.058,.05,.045),14)
  box((X*.49+.01,0,z+h*.48),(.03,Y*.75,h*.60),4)
  n=11 if master else 7 if near else 4 if mid else 2
  for j in range(n):
   zz=z+h*(.23+.53*j/max(1,n-1));box((X*.52,0,zz),(.025,Y*.70,.018),12)
  if dam:box((X*.20,-Y*.52,z+h*.18),(.19,.025,.12),12,.07)
  if maint:box((X*.49,-Y*.36,.13),(.23,.19,.18),5)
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
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Household_Waste_Vent_Power_003.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export[0];bpy.ops.export_scene.gltf(filepath=str(out/'Household_Waste_Vent_Power_003.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
for o in export:o.select_set(False);o.hide_set(True);o.hide_render=True
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.54,.65,.76,1);world.node_tree.nodes['Background'].inputs[1].default_value=.9
def aim(o,p):o.rotation_euler=(V(p)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=2.4;sun.rotation_euler=(.45,-.5,-.65)
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=False;scene.render.resolution_x=420;scene.render.resolution_y=420;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True;scene.view_settings.view_transform='AgX'
for i,o in enumerate(masters):
 for q in masters:q.hide_render=True
 o.hide_render=False;span=max(o.dimensions);p=o.location+V((0,0,o.dimensions.z*.47));cam.location=p+V((span*.8,-span,span*.85));aim(cam,p);cam.data.ortho_scale=max(.15,span*1.38);scene.render.filepath=str(out/(o.name+'.png'));bpy.ops.render.render(write_still=True);o.hide_render=True
(out/'manifest.json').write_text(json.dumps({'pack':'Household Waste Vent and Power 003','records':records,'blender':bpy.app.version_string,'notes':'Exterior household hygiene props only. One shared natural material atlas. R0/R1/R2 plus visual state meshes; operation animation and gameplay not implemented.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ('MASTER','R0','R1','R2')]) for r in records])
