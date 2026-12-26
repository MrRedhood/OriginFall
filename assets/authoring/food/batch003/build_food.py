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
mat=bpy.data.materials.new('OriginFall food natural materials');mat.use_nodes=True;mat.use_backface_culling=False
im=bpy.data.images.load(str(tex/'food_materials.jpg'));im.pack();nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.88;t=nt.nodes.new('ShaderNodeTexImage');t.image=im;nt.links.new(t.outputs['Color'],bs.inputs['Base Color'])
DATA=[
 (82,'Refrigerated transport container','closed corrugated insulated cargo box with distinct cold-unit grille, door and corner hardware',6.10,2.59),
 (90,'Smart food-storage module','compact insulated exterior cabinet on pallet base, closed doors, display and ventilation panel',1.32,1.82),
 (94,'Street-food stall','open market counter and canvas awning, lateral serving shelf and utensil space',2.52,2.38),
 (99,'Military field kitchen','noncombat mobile outdoor cooking trailer, enclosed field range, chimney and fold-out service ledge',3.12,2.15),
 (109,'Cast-iron cooking pan','shallow dark cast-iron skillet with long loop hand grip',.62,.085),
 (110,'Covered stew cauldron','large rounded dark cooking cauldron, lid, swing handle and feet',.65,.72),
 (111,'Bread kneading table','wide wooden preparation table with shallow kneading trough and rolled cloth',1.34,.97),
 (112,'Hand-cranked dough mixer','freestanding hand-crank mixing vessel, simple support and offset crank',.70,.77),
 (113,'Mechanical grain grinder','compact metal grinder, conical grain hopper and flywheel on external work stand',1.03,1.46),
 (114,'Pressure cooking vessel','closed brushed metal cooker body, sealed-looking lid and insulated handle silhouette',.52,.35),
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
def create(i,lod):
 aid,name,_,W,H=DATA[i];m=Mesh(822035+i*4421);r=m.r;master=lod=='MASTER';near=lod=='R0';mid=lod=='R1'
 N=32 if master else 20 if near else 12;U=10 if master else 6 if near else 4
 def lat(c,rings,t,sides=None,**kw):m.lathe(c,rings,t,sides or N,**kw)
 def tube(p,rs,t,s=None):m.tube(p,rs,t,s or U)
 def stone(c,rx,ry,rz,t=1,s=None,n=None,a=0):m.stone(c,rx,ry,rz,t,s or (10 if master else 7 if near else 5),n or (4 if master else 3 if near else 2),a)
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
  # Insulated cargo container, no vehicle chassis; reusable freight object.
  X=6.05;Y=2.42;z=.14;h=2.38
  box((0,0,z+h*.5),(X,Y,h),2)
  for side in (-1,1):
   for ss in (-1,1):
    box((side*(X*.5-.065),ss*(Y*.5-.045),z+h*.50),(.16,.14,h+.045),12)
   for zz in (z+.055,z+h-.045):box((0,side*(Y*.50+.004),zz),(X,.095,.13),12)
  # Corrugation ridges only when near enough to matter.
  ribs=21 if master else 12 if near else 3
  for side in (-1,1):
   # Fine shallow rib shading on the underlying plate, even after near ribs are simplified.
   m.face([(-X*.48,side*(Y*.5+.006),z+h*.06),(X*.48,side*(Y*.5+.006),z+h*.06),(X*.48,side*(Y*.5+.006),z+h*.94),(-X*.48,side*(Y*.5+.006),z+h*.94)],0)
   for j in range(ribs):
    x=-X*.46+X*.92*j/(ribs-1);box((x,side*(Y*.5+.026),z+h*.49),(.047,.055,h*.88),12)
  # Double loading doors at one end, insulated machinery face at the other.
  for side in (-1,1):
   y=side*Y*.243;box((X*.5+.026,y,z+h*.50),(.075,Y*.47,h*.89),15)
   tube([(X*.5+.095,y,z+.16),(X*.5+.095,y,z+h-.16)],[.022,.022],14,6 if master or near else 4)
   
   if not mid:box((X*.5+.12,y,z+h*.43),(.070,.27,.055),14)
   else:m.face([(X*.5+.115,y-.135,z+h*.43-.024),(X*.5+.115,y+.135,z+h*.43-.024),(X*.5+.115,y+.135,z+h*.43+.024),(X*.5+.115,y-.135,z+h*.43+.024)],14)
  box((-X*.5-.08,0,z+h*.54),(.16,Y*.79,h*.83),12)
  box((-X*.5-.17,0,z+h*.67),(.04,Y*.56,h*.35),3)
  for j in range(10 if master else 6 if near else 2):
   zz=z+h*.53+j*h*.026;box((-X*.5-.20,0,zz),(.025,Y*.52,.033),15)
  box((-X*.5-.19,Y*.27,z+h*.32),(.06,Y*.13,h*.13),11)
 if i==1:
  # Distinct compact external storage cabinet; closed panels, maintenance vents
  # and tiny neutral display, not a repeated freight container.
  X=W*.78;Y=W*.56;z=.16;h=H-z
  box((0,0,z+h*.5),(X,Y,h),15)
  box((0,0,.075),(X*1.08,Y*1.05,.14),12)
  for side in (-1,1):
   box((side*X*.246,-Y*.5-.035,z+h*.52),(X*.475,.075,h*.80),2)
   box((side*X*.08,-Y*.5-.090,z+h*.56),(.038,.09,.34),14)
  box((0,-Y*.5-.06,z+h*.915),(X*.94,.04,h*.11),8)
  box((X*.21,-Y*.5-.085,z+h*.913),(X*.26,.03,h*.07),11)
  # Opaque display status panel, no UI or actual control logic.
  for j in range(7 if master else 4 if near else 2):box((-X*.23,-Y*.5-.083,z+h*.876+j*.023),(X*.21,.025,.011),3)
  for side in (-1,1):box((side*X*.51,0,z+h*.15),(.06,Y*.69,.18),12)
  if not mid:
   for j in range(6 if master else 4):box((X*.545,0,z+h*.095+j*.026),(.014,Y*.60,.009),14)
 if i==2:
  # Open-air stall; fabric awning is exterior-only, all surfaces visible.
  X=W*.80;Y=W*.55;z=.91;top=H*.88
  for side in (-1,1):
   for ss in (-1,1):beam((side*X*.47,ss*Y*.43,0),(side*X*.47,ss*Y*.43,top+(H*.07 if ss==1 else 0)),.073,6)
  for side in (-1,1):
   beam((-X*.48,side*Y*.45,top+(H*.07 if side==1 else 0)),(X*.48,side*Y*.45,top+(H*.07 if side==1 else 0)),.062,5)
  # Subtle draped canvas profile, striped panels in muted natural colors.
  panels=11 if master else 7 if near else 4
  for j in range(panels):
   x=-X*.55+X*1.10*j/panels;xx=-X*.55+X*1.10*(j+1)/panels
   zz=top+.017*math.cos(j*PI);z2=top+.017*math.cos((j+1)*PI)
   c=13 if j%3!=0 else 8
   m.face([(x,-Y*.60,zz),(xx,-Y*.60,z2),(xx,0,z2+H*.018),(x,0,zz+H*.018)],c)
   m.face([(x,0,zz+H*.018),(xx,0,z2+H*.018),(xx,Y*.55,z2+H*.07),(x,Y*.55,zz+H*.07)],c)
   m.face([(x,-Y*.60,zz),(x,-Y*.60,zz-.17),(xx,-Y*.60,z2-.17*(.94+.06*math.cos(j))), (xx,-Y*.60,z2)],c)
  box((0,-Y*.31,z),(X*.99,Y*.41,.085),5)
  box((0,-Y*.35,z*.48),(X*.94,.08,z*.75),6)
  box((0,Y*.30,z*.84),(X*.94,Y*.30,.07),5)
  for side in (-1,1):box((side*X*.56,0,z*.86),(X*.15,Y*.42,.06),5)
 if i==3:
  # Mobile field-food kitchen, civilian-compatible utility trailer shape.
  # No weapons, tactical systems or military insignia. Visual only.
  X=W*.71;Y=W*.48;wheel=.29;z=wheel+.22
  box((0,0,z),(X,Y,.18),14)
  for side in (-1,1):
   tube([(0,side*Y*.49,wheel),(0,side*(Y*.5+.145),wheel)],[wheel,wheel],4,20 if master else 12 if near else 8)
   tube([(0,side*(Y*.5+.145),wheel),(0,side*(Y*.5+.18),wheel)],[wheel*.48,wheel*.45],12,16 if master else 10 if near else 6)
  box((-.12,0,z+.48),(X*.85,Y*.79,.79),8)
  box((-.12,0,z+.94),(X*.87,Y*.84,.15),12)
  box((X*.35,-Y*.42,z+.49),(X*.32,.12,.55),12)
  tube([(-X*.26,Y*.15,z+.90),(-X*.26,Y*.15,z+1.30),(-X*.26,Y*.15,z+1.49)],[.075,.075,.065],14,10 if master else 8 if near else 5)
  tube([(-X*.26,Y*.15,z+1.49),(-X*.26,Y*.15,z+1.53)],[.11,.10],14)
  beam((-X*.48,-Y*.35,z-.01),(-X*.80,0,z-.09),.075,14);beam((-X*.48,Y*.35,z-.01),(-X*.80,0,z-.09),.075,14)
  # Fold-out service ledge remains exterior, no detailed cooking mechanism.
  box((.0,-Y*.66,z+.39),(X*.66,Y*.32,.075),5)
  for side in (-1,1):beam((side*X*.28,-Y*.47,z+.22),(side*X*.28,-Y*.79,z+.36),.055,14)
 if i==4:
  R=W*.32;h=.072
  lat((-.1,0,0),[(.005,R*.83),(.019,R*.89),(.052,R),(.071,R),( .075,R*.91),(.033,R*.79),(.024,R*.66)],4,wobble=.009)
  tube([(.075,0,.047),(.15,0,.061),(.26,0,.069),(.35,0,.068)],[.030,.028,.025,.024],14,8 if master else 6 if near else 4)
  # Rounded loop at outer end. Decorative metal solid outline.
  p=[(.35+.032*math.cos(j*TAU/(12 if master else 8 if near else 5)),.024*math.sin(j*TAU/(12 if master else 8 if near else 5)),.069) for j in range((12 if master else 8 if near else 5)+1)]
  tube(p,[.008]*len(p),14,6 if master else 4)
 if i==5:
  R=W*.49;h=H*.68
  rings=[(.06,R*.58),(.12,R*.74),(h*.44,R*.95),(h*.67,R),(h*.88,R*.83),(h*.97,R*.73)]
  if mid:rings=[(.06,R*.58),(h*.46,R),(h*.91,R*.78),(h*.97,R*.73)]
  lat((0,0,0),rings,4,wobble=.012)
  lat((0,0,0),[(h*.94,R*.78),(h*.99,R*.79),(h*1.06,R*.65),(h*1.10,R*.16)],14,wobble=.008)
  lat((0,0,0),[(h*1.08,R*.12),(h*1.16,R*.11),(h*1.18,R*.09)],14,sides=12 if master else 8 if near else 5)
  n=18 if master else 10 if near else 6;p=[(R*.90*math.cos(j*PI/n),0,h*.78+(H-h*.78)*math.sin(j*PI/n)) for j in range(n+1)];tube(p,[R*.035]*len(p),14,8 if master else 6 if near else 4)
  for k in range(3):
   a=k*TAU/3;tube([(R*.45*math.cos(a),R*.45*math.sin(a),.105),(R*.57*math.cos(a),R*.57*math.sin(a),.006)],[R*.065,R*.043],14,6 if master else 5 if near else 4)
 if i==6:
  X=W*.88;Y=W*.52;z=H*.81;stand(0,0,z,X,Y,6,.064);box((0,0,z),(X,Y,.062),5)
  # Long shallow wooden dough trough and folded cloth at one end.
  basin(-X*.08,0,z+.035,X*.65,Y*.77,.13,5,None,.045)
  box((X*.35,0,z+.075),(X*.20,Y*.56,.026),13)
  tube([(X*.33,-Y*.25,z+.12),(X*.33,Y*.20,z+.12)],[.036,.036],5,10 if master else 7 if near else 5)
 if i==7:
  # Manual mixer decorative apparatus. No actual mixer design or recipe.
  X=W*.79;Y=W*.61;z=.18;R=W*.38
  box((0,0,.075),(X,Y,.15),6)
  lat((0,0,z),[(.005,R*.58),(.07,R*.70),(.24,R*.94),(.33,R),( .36,R*.97),(.36,R*.86),(.22,R*.80),(.06,R*.53)],14,sides=24 if master else 16 if near else 10,wobble=.009)
  for side in (-1,1):beam((side*R*.96,0,.10),(side*R*.96,0,H*.88),.054,12)
  box((0,0,H*.87),(X*.95,.082,.058),12)
  tube([(0,0,H*.90),(0,0,H*.97),(X*.40,-.06,H*.97),(X*.48,-.12,H*.92)],[.021,.021,.017,.026],14)
  if not mid:tube([(X*.48,-.12,H*.92),(X*.57,-.15,H*.91)],[.027,.027],5)
  tube([(0,0,H*.84),(0,0,.34),(.09,0,.30),(.14,.04,.31)],[.018,.018,.016,.016],14)
 if i==8:
  # Portable grain grinder visually distinct from the rotary stone quern.
  X=W*.67;Y=W*.53;z=.66;stand(0,0,z,X,Y,6,.068);box((0,0,z),(X,Y,.085),5)
  box((0,0,z+.20),(X*.67,Y*.64,.35),14)
  # Tapered hopper empty, open top aperture visible.
  R=W*.25;lat((0,0,z+.37),[(.003,R*.29),(.12,R*.45),(.34,R),(.37,R*.98),(.37,R*.86),(.14,R*.34)],15,wobble=.01,sides=20 if master else 14 if near else 8)
  # Side flywheel and simple discharge spout are stylized visual features.
  cx=X*.39;rr=W*.16
  tube([(cx,0,z+.22),(cx+.12,0,z+.22)],[.035,.035],14)
  n=22 if master else 12 if near else 6
  p=[(cx+.13,rr*math.cos(j*TAU/n),z+.22+rr*math.sin(j*TAU/n)) for j in range(n+1)];tube(p,[.022]*len(p),14,6 if master else 5 if near else 4)
  for j in range(5 if master else 3):
   a=j*TAU/(5 if master else 3);beam((cx+.13,0,z+.22),(cx+.13,rr*math.cos(a),z+.22+rr*math.sin(a)),.023,14)
  box((0,-Y*.38,z+.13),(X*.27,.17,.10),12)
 if i==9:
  # Closed pressure vessel, with generic sealed lid and insulated hand grips;
  # no detailed pressure mechanism or engineering specification.
  R=W*.38;h=H*.79
  lat((-.026,0,0),[(.006,R*.82),(.035,R*.97),(h*.40,R),(h*.83,R*.98),(h*.94,R*.91)],15,wobble=.006,sides=10 if mid else N)
  lat((-.026,0,0),[(h*.89,R*.99),(h*.94,R*1.03),(h,R*.98),(h*1.07,R*.78),(h*1.09,R*.18)],12,wobble=.003)
  lat((-.026,0,0),[(h*1.08,R*.15),(h*1.18,R*.15),(h*1.20,R*.11)],4,sides=12 if master else 8 if near else 5)
  tube([(R*.82,0,h*.92),(R*1.30,0,h*.95),(R*1.66,0,h*.94)],[R*.12,R*.12,R*.10],4,8 if master else 6 if near else 4)
  tube([(-R*.85,0,h*.73),(-R*1.13,.045,h*.72),(-R*1.16,-.045,h*.72),(-R*.87,0,h*.73)],[R*.09]*4,4,6 if master else 5 if near else 4)
 return m
root=scene.collection;col=bpy.data.collections.new('OriginFall outdoor food props source');root.children.link(col)
records=[];export=[];masters=[]
for i,(n,name,desc,W,H) in enumerate(DATA):
 aid=f'FOD-{n:06}';sub=bpy.data.collections.new(aid+' '+name);col.children.link(sub);loc=(i%5*5,i//5*5,0);rec={'id':aid,'name':name,'description':desc,'source':'docs/economy/food/originfall_food_production_cooking_consumption_master_plan_001_FOD_000001_000150.md.gz','source_sha':'ecf3746cf034f88f61e5402c9ee9f90e225d1b9b','scope':'Exterior-visible functional object, representative art only. No new resource ID, ingredient/production result, gameplay or indoor building model. R2 canonical cull with simulation untouched.','lods':{}}
 for tier in ('MASTER','R0','R1'):
  o=create(i,tier).obj(aid+'_'+tier,sub,loc if tier=='MASTER' else (0,0,0));o['asset_id']=aid;o['tier']=tier;o.data.calc_loop_triangles();rec['lods'][tier]={'triangles':len(o.data.loop_triangles),'vertices':len(o.data.vertices)}
  if tier=='MASTER':masters.append(o)
  else:export.append(o);o.hide_set(True);o.hide_render=True
 rec['lods']['R2']={'render':'CULLED','triangles':0};records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Food_Storage_Service_Objects_003.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export[0];bpy.ops.export_scene.gltf(filepath=str(out/'Food_Storage_Service_Objects_003.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
for o in export:o.select_set(False);o.hide_set(True);o.hide_render=True
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.54,.65,.76,1);world.node_tree.nodes['Background'].inputs[1].default_value=.9
def aim(o,p):o.rotation_euler=(V(p)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=2.4;sun.rotation_euler=(.45,-.5,-.65)
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=False;scene.render.resolution_x=420;scene.render.resolution_y=420;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True;scene.view_settings.view_transform='AgX'
for i,o in enumerate(masters):
 for q in masters:q.hide_render=True
 o.hide_render=False;span=max(o.dimensions);p=o.location+V((0,0,o.dimensions.z*.47));cam.location=p+V((span*.8,-span,span*.85));aim(cam,p);cam.data.ortho_scale=max(.15,span*1.38);scene.render.filepath=str(out/(o.name+'.png'));bpy.ops.render.render(write_still=True);o.hide_render=True
(out/'manifest.json').write_text(json.dumps({'pack':'Food Storage Service Objects 003','records':records,'blender':bpy.app.version_string,'notes':'Exterior portable food preparation props only. One shared natural material atlas. R2 no mesh per source.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ('MASTER','R0','R1')]) for r in records])
