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
mat=bpy.data.materials.new('OriginFall lighting natural materials');mat.use_nodes=True;mat.use_backface_culling=False
im=bpy.data.images.load(str(tex/'lighting_materials.jpg'));im.pack();nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.88;t=nt.nodes.new('ShaderNodeTexImage');t.image=im;nt.links.new(t.outputs['Color'],bs.inputs['Base Color'])
em=bpy.data.materials.new('OriginFall decorative emission only');em.use_nodes=True
ei=bpy.data.images.load(str(tex/'lighting_emission.png'));ei.pack();en=em.node_tree;eb=en.nodes.get('Principled BSDF');eb.inputs['Roughness'].default_value=.9;eb.inputs['Emission Strength'].default_value=1.0;et=en.nodes.new('ShaderNodeTexImage');et.image=ei;en.links.new(et.outputs['Color'],eb.inputs['Base Color']);en.links.new(et.outputs['Color'],eb.inputs['Emission Color'])
DATA=[
(85,'Bicycle front lamp','small exterior lens barrel and handlebar attachment, red alternative',.13,.15),
(94,'Submarine external worklamp','closed recessed circular housing with hull mounting plate',.37,.33),
(97,'Handheld electric flashlight','long textured handheld shell and front lens',.08,.27),
(98,'Rechargeable work lantern','portable cylindrical diffused housing and carry handle',.22,.37),
(99,'Rescue searchlight','closed exterior dish and U-shaped movable support',.60,.66),
(100,'Underwater dive lamp','short robust sealed-looking lens housing with external hand grip',.27,.24),
(102,'Solar-storage road beacon','low recessed solar-style road marker and side light strips',.36,.11),
(108,'Holographic-style wayfinding projector','closed plaza plinth and stylized flat emissive graphic',.67,1.10),
(111,'Mars settlement dust-resistant lamp','sealed exterior double hood mast and amber/white states',.78,3.10),
(113,'Self-repairing smart lamp concept','segmented futuristic exterior post and panel array',.78,3.42)]
class Mesh:
 def __init__(self,seed):self.r=random.Random(seed);self.v=[];self.f=[];self.uv=[];self.m=[]
 def face(self,p,t,coords=None,kind=0):
  p=[V(x) for x in p]
  if sum((p[j]-p[0]).cross(p[j+1]-p[0]).length for j in range(1,len(p)-1))<1e-10:return
  n=len(self.v);self.v.extend(tuple(x) for x in p);self.f.append(tuple(range(n,n+len(p))));self.m.append(kind)
  if coords is None:coords=[(0,0),(1,0),(1,1),(0,1)] if len(p)==4 else [(.5+.46*math.cos(j*TAU/len(p)),.5+.46*math.sin(j*TAU/len(p))) for j in range(len(p))]
  div=4;a=t%div;b=t//div;self.uv.append([((a+.025+.95*x)/div,1-(b+.025+.95*(1-y))/div) for x,y in coords])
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
  me.from_pydata(vs,[],[tuple(rem[v] for v in f) for f in self.f]);me.update();me.materials.append(mat);me.materials.append(em)
  uv=me.uv_layers.new(name='AtlasUV')
  for f,c in zip(me.polygons,self.uv):
   f.use_smooth=True;f.material_index=self.m[f.index]
   for j,xy in zip(f.loop_indices,c):uv.data[j].uv=xy
  o=bpy.data.objects.new(name,me);col.objects.link(o);o.location=loc;return o
def create(i,lod,lit=True,color="red",head_mode="all"):
 aid,name,_,W,H=DATA[i];m=Mesh(17265+i*993);r=m.r;master=lod=='MASTER';near=lod=='R0';far=lod=='R2';N=24 if master else 12 if near else 8;U=8 if master else 6 if near else 4
 def lat(c,rings,t,s=None,**kw):m.lathe(c,rings,t,s or N,**kw)
 def tube(p,rs,t,s=None):m.tube(p,rs,t,s or U)
 def stone(c,rx,ry,rz,t=1,s=None,n=None,a=0):m.stone(c,rx,ry,rz,t,s or (10 if master else 7 if near else 5),n or (4 if master else 3 if near else 2),a)
 def flame(c,rx,ry,h,t=0):
  if not lit:return
  c=V(c);n=16 if master else 12 if near else 5;rows=[]
  profile=[(0,.31,0),(.12,.77,-.04),(.30,1,.04),(.50,.70,.09),(.68,.42,-.10),(.87,.16,.17),(.96,.055,.42)] if master or near else [(0,.31,0),(.17,.80,-.04),(.34,.95,.04),(.56,.62,.02),(.78,.20,.07),(.94,.055,.32)]
  for j,(z,R,dx) in enumerate(profile):
   rows.append([c+V((rx*(R*math.cos(k*TAU/n)*(1+.09*math.sin(k*TAU/n*3+j*.7))+dx),ry*R*math.sin(k*TAU/n),h*z)) for k in range(n)])
  for j in range(len(rows)-1):
   for k in range(n):
    l=(k+1)%n;v0=profile[j][0];v1=profile[j+1][0];m.face([rows[j][k],rows[j][l],rows[j+1][l],rows[j+1][k]],t,[(k/n,v0),((k+1)/n,v0),((k+1)/n,v1),(k/n,v1)],1)
  for k in range(n):m.face([rows[-1][k],rows[-1][(k+1)%n],c+V((rx*.49,0,h))],t,[(0,.94),(1,.94),(.5,1)],1)
 def bowl(c,R,h,t,ratio=1):
  # Exterior vessel rim/concave visible surface.
  before=len(m.v);lat(c,[(0,R*.38),(.07*h,R*.5),(.67*h,R*.91),(h,R),(h,R*.87),(.46*h,R*.60),(.28*h,R*.23)],t,cap0=True,cap1=True)
  if ratio!=1:
   for j in range(before,len(m.v)):
    x,y,z=m.v[j];m.v[j]=(x,c[1]+(y-c[1])*ratio,z)
 def marker(c,rad,h):
  c=V(c)
  for k in range(3):
   a=k*PI/3;u=V((math.cos(a)*rad,math.sin(a)*rad,0));m.face([c-u,c+u,c+V((0,0,h))],0,[(0,0),(1,0),(.5,1)],1)
 def box(c,s,t):
  c=V(c);x,y,z=[a*.5 for a in s];p=[c+V(v) for v in [(-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),(-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)]]
  for k in ((0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)):m.face([p[j] for j in k],t)
 def pane(c,rad,z0,z1,sides,frame_t,top_ratio=1,shape_x=1,shape_y=1,frame_fraction=.075,glow=0,lit_sides=None):
  # Opaque tinted illumination proxy, no alpha blend or interior geometry.
  c=V(c);row0=[];row1=[]
  for j in range(sides):
   a=TAU*(j+.5)/sides;v=V((shape_x*math.cos(a),shape_y*math.sin(a),0));row0.append(c+rad*v+V((0,0,z0)));row1.append(c+top_ratio*rad*v+V((0,0,z1)))
  for j in range(sides):
   k=(j+1)%sides;active=lit and (lit_sides is None or j in lit_sides);m.face([row0[j],row0[k],row1[k],row1[j]],glow if active else 11,kind=1 if active else 0)
   tube([row0[j],row1[j]],[rad*frame_fraction,rad*frame_fraction],frame_t,4 if master or near else 3)
 def coal(c,R,z):
  c=V(c)
  for j in range(6 if master or near else 4):
   a=j*TAU/(6 if master or near else 4)+r.uniform(-.2,.2);p=c+V((R*.48*math.cos(a),R*.48*math.sin(a),z+r.uniform(-.005,.003)));S=R*r.uniform(.20,.30);n=6 if master or near else 4;row=[p+V((S*r.uniform(.75,1.2)*math.cos(k*TAU/n),S*r.uniform(.70,1.17)*math.sin(k*TAU/n),-.025)) for k in range(n)]
   top=[p+V((S*.68*math.cos(k*TAU/n+.13),S*.65*math.sin(k*TAU/n+.13),.006+r.uniform(-.007,.007))) for k in range(n)]
   for k in range(n):m.face([row[k],row[(k+1)%n],top[(k+1)%n],top[k]],4)
   m.face(top,2 if lit else 4,kind=1 if lit else 0)
 def globe(c,rings,glow=0,sides=None,lit_sides=None,off_tile=13):
  c=V(c);n=sides or (20 if master else 14 if near else 8);rr=[]
  for z,R in rings:rr.append([c+V((R*math.cos(j*TAU/n),R*math.sin(j*TAU/n),z)) for j in range(n)])
  for j in range(len(rr)-1):
   for k in range(n):
    l=(k+1)%n;active=lit and (lit_sides is None or k in lit_sides);m.face([rr[j][k],rr[j][l],rr[j+1][l],rr[j+1][k]],glow if active else off_tile,[(k/n,j/(len(rr)-1)),((k+1)/n,j/(len(rr)-1)),((k+1)/n,(j+1)/(len(rr)-1)),(k/n,(j+1)/(len(rr)-1))],1 if active else 0)
 def lens(c,R,glow=0):
  n=18 if master else 12 if near else 8;c=V(c);m.face([c+V((R*math.cos(k*TAU/n),0,R*math.sin(k*TAU/n))) for k in range(n)],glow if lit else 4,kind=1 if lit else 0)
 def post(h,R=.08):
  lat((0,0,0),[(.01,R*2.2),(.06,R*2.2),(.13,R*1.45),(.27,R*1.3),(h*.25,R*.9),(h*.85,R*.65),(h,R*.69)],14,s=10 if master or near else 6)
 def marker2(c,R,h,glow=0):
  c=V(c)
  for j in range(3):
   a=j*PI/3;u=V((math.cos(a)*R,math.sin(a)*R,0));m.face([c-u,c+u,c+V((0,0,h))],glow,kind=1)
 def lightbox(c,X,Y,Z,glow=1,bottom=True):
  c=V(c);box(tuple(c),(X,Y,Z),14)
  z=c.z-Z*.5-.002 if bottom else c.z+Z*.5+.002
  m.face([c+V((-X*.44,-Y*.38,z-c.z)),c+V((X*.44,-Y*.38,z-c.z)),c+V((X*.44,Y*.38,z-c.z)),c+V((-X*.44,Y*.38,z-c.z))],glow if lit else 13,kind=1 if lit else 0)
  # Thin wrap diffuser lip, visible from the typical raised camera without a light source.
  zz=z+.018;rx=X*.46;ry=Y*.46
  for j in range(4):
   q=[(-rx,-ry),(rx,-ry),(rx,ry),(-rx,ry)];a=q[j];b=q[(j+1)%4]
   # Outside opaque housing edge and below it; prevents hidden coplanar emitter.
   a=(a[0]*1.10,a[1]*1.10);b=(b[0]*1.10,b[1]*1.10)
   m.face([c+V((a[0],a[1],z-c.z-.006)),c+V((b[0],b[1],z-c.z-.006)),c+V((b[0],b[1],zz-c.z)),c+V((a[0],a[1],zz-c.z))],glow if lit else 13,kind=1 if lit else 0)
 def rectmarker(c,R,H,glow=1):
  c=V(c)
  for j in range(2):
   a=j*PI/2;u=V((R*math.cos(a),R*math.sin(a),0));m.face([c-u,c+u,c+u+V((0,0,H)),c-u+V((0,0,H))],glow,kind=1)
 def front_glow(c,X,Z,glow=1):
  c=V(c);m.face([c+V((-X/2,0,-Z/2)),c+V((X/2,0,-Z/2)),c+V((X/2,0,Z/2)),c+V((-X/2,0,Z/2))],glow if lit else 13,kind=1 if lit else 0)
 def panel(c,X,Y,Z,glow=1):
  box(c,(X,Y,Z),14);front_glow((c[0],c[1]-Y/2-.002,c[2]),X*.88,Z*.79,glow)
 def rodglobe(c,rx,ry,rz,glow=1):
  # Vertical closed lens shell, decorative emission only.
  orig=len(m.v);globe(c,[(-rz,.25*rx),(-rz*.56,.80*rx),(0,rx),(rz*.70,.70*rx),(rz,.25*rx)],glow,sides=12 if near or master else 6)
  for j in range(orig,len(m.v)):
   x,y,z=m.v[j];m.v[j]=(x,c[1]+(y-c[1])*ry/rx,z)
 def axial(c,rings,t,sides=None):
  # Closed cylindrical form oriented toward -Y. No mechanical or pressure design.
  start=len(m.v);lat((0,0,0),rings,t,sides or N)
  cx,cy,cz=c
  for j in range(start,len(m.v)):
   x,y,z=m.v[j];m.v[j]=(cx+x,cy-z,cz+y)
 def lens2(c,R,glow=1,n=None):
  n=n or (18 if master else 12 if near else 8);x,y,z=c;m.face([(x+R*math.cos(k*TAU/n),y,z+R*math.sin(k*TAU/n)) for k in range(n)],glow if lit else 13,kind=1 if lit else 0)
 if far:
  for j,params in [(6,((0,-.14,.05),.16,.045,1)),(8,((0,-.36,2.80),.18,.12,1 if color=='white' else 0)),(9,((0,-.27,3.00),.24,.11,1))]:
   if i==j:rectmarker(*params)
  return m
 if i==0:
  axial((0,.05,.085),[(0,.030),(.025,.042),(.09,.045),(.11,.042)],14,sides=12 if near or master else 8)
  lens2((0,-.062,.085),.035,2 if color=='red' else 1)
  box((0,.01,.031),(.045,.071,.045),12)
  tube([(-.040,.02,.035),(-.029,.02,.008),(.029,.02,.008),(.040,.02,.035)],[.008]*4,14,4)
 elif i==1:
  box((0,.045,.16),(.31,.08,.29),14)
  axial((0,.04,.16),[(0,.12),(.05,.16),(.10,.16),(.13,.135)],14,sides=16 if near or master else 10)
  lens2((0,-.092,.16),.115,1)
  for a in range(6 if near or master else 4):
   q=a*TAU/(6 if near or master else 4);axial((.134*math.cos(q),-.05,.16+.134*math.sin(q)),[(0,.009),(.018,.009)],12,sides=5 if near or master else 4)
 elif i==2:
  # Vertical portable art orientation; held position configured by future game.
  lat((0,0,0),[(.01,.022),(.03,.024),(.17,.025),(.19,.034),(.245,.037),(.26,.033)],14,s=16 if near or master else 10)
  n=4 if near or master else 2
  for j in range(n):lat((0,0,.055+j*.095/max(1,n-1)),[(0,.027),(.012,.027)],4,s=10 if near or master else 6,cap0=False,cap1=False)
  m.disk((0,0,.261),.029,13,12 if near or master else 8)
  n=12 if near or master else 8;m.face([(.027*math.cos(k*TAU/n),.027*math.sin(k*TAU/n),.263) for k in range(n)],1 if lit else 13,kind=1 if lit else 0)
  box((0,-.024,.156),(.018,.01,.043),4)
 elif i==3:
  lat((0,0,0),[(.01,.08),(.03,.105),(.09,.102),(.11,.09)],14,s=14 if near or master else 8)
  globe((0,0,0),[(.11,.086),(.13,.093),(.24,.093),(.26,.08)],1,sides=14 if near or master else 8)
  lat((0,0,.26),[(0,.095),(.035,.103),(.06,.078)],14,s=14 if near or master else 8)
  tube([(-.08,0,.30),(-.075,0,.356),(.075,0,.356),(.08,0,.30)],[.011]*4,4,6 if near or master else 4)
  for ss in (-1,1):tube([(ss*.094,0,.11),(ss*.095,0,.27)],[.008,.008],14,4)
 elif i==4:
  if head_mode!="head":
   box((0,0,.05),(.43,.32,.10),14)
   lat((0,0,.10),[(0,.17),(.045,.16),(.08,.13)],14,s=12 if near or master else 8)
   for ss in (-1,1):tube([(ss*.12,0,.16),(ss*.27,0,.32),(ss*.27,0,.46)],[.035,.031,.029],14,6 if near or master else 4)
  if head_mode!="base":
   axial((0,.13,.46),[(0,.13),(.08,.20),(.21,.25),(.25,.24)],14,sides=16 if near or master else 10)
   lens2((0,-.123,.46),.209,1)
   axial((0,.145,.46),[(0,.07),(.035,.07)],12,sides=10 if near or master else 6)
 elif i==5:
  axial((0,.11,.13),[(0,.058),(.10,.069),(.17,.087),(.22,.083)],14,sides=16 if near or master else 10)
  lens2((0,-.112,.13),.067,1)
  tube([(-.065,.04,.13),(-.105,.04,.05),(.105,.04,.05),(.065,.04,.13)],[.014]*4,4,5 if near or master else 4)
  for z in (.13,):box((0,.092,z+.061),(.036,.045,.016),4)
 elif i==6:
  # Low recessed visual module; no functional energy circuit.
  box((0,0,.025),(.35,.26,.05),14)
  box((0,0,.070),(.30,.22,.04),14)
  m.face([(-.13,-.085,.092),(.13,-.085,.092),(.13,.085,.092),(-.13,.085,.092)],8)
  for x in (-.075,0,.075):box((x,0,.093),(.004,.16,.004),14)
  front_glow((0,-.112,.065),.26,.027,1)
  front_glow((0,.112,.065),.26,.027,1)
 elif i==7:
  lat((0,0,0),[(.01,.25),(.055,.26),(.11,.17),(.27,.15),(.32,.21),(.35,.18)],14,s=12 if near or master else 8)
  box((0,0,.35),(.40,.27,.075),12)
  if lit:
   # Pure stylized directional graphic/decal, not actual hologram or guidance.
   m.face([(-.32,0,.55),(.10,0,.55),(.10,0,.48),(.32,0,.68),(.10,0,.88),(.10,0,.81),(-.32,0,.81)],4,kind=1)
   m.face([(-.26,.01,.93),(.26,.01,.93),(.26,.01,.965),(-.26,.01,.965)],5,kind=1)
 elif i==8:
  lat((0,0,0),[(.01,.24),(.07,.24),(.12,.16),(.38,.115),(.62,.11),(2.72,.080)],14,s=10 if near or master else 6)
  for j in range(3):
   a=j*TAU/3;v=V((math.cos(a),math.sin(a),0));tube([v*.20+V((0,0,.04)),v*.115+V((0,0,.34))],[.028,.025],14,4)
  tube([(0,0,2.69),(0,-.09,2.92),(0,-.33,2.94)],[.045,.042,.04],14,6 if near or master else 4)
  for ss in (-1,1):
   box((ss*.16,-.34,2.95),(.29,.29,.18),14);front_glow((ss*.16,-.488,2.95),.23,.10,1 if color=='white' else 0)
  box((0,-.34,3.055),(.72,.36,.075),2)
  for ss in (-1,1):box((ss*.34,-.34,2.98),(.055,.30,.17),14)
 elif i==9:
  # Segmented modular silhouette, silver-gray panels and dark collars;
  # exterior concept art only, no self-repair mechanism.
  lat((0,0,0),[(.01,.19),(.07,.20),(.12,.14),(.38,.105),(1.05,.084)],14,s=10 if near or master else 6)
  for j in range(3):
   z=1.04+j*.60;lat((0,0,z),[(0,.084),(.04,.105),(.51,.085),(.56,.075)],2,s=8 if near or master else 6)
   lat((0,0,z+.01),[(0,.091),(.04,.108)],14,s=8 if near or master else 6,cap0=False,cap1=False)
  tube([(0,0,2.68),(0,-.10,3.03),(0,-.29,3.07)],[.045,.036,.03],14,6 if near or master else 4)
  for ss in (-1,1):
   panel((ss*.18,-.31,3.16),.30,.24,.13,1)
  box((0,-.31,3.255),(.70,.28,.045),2)
  box((0,-.10,2.66),(.07,.05,.15),14)
  front_glow((0,-.127,2.66),.036,.067,3)
 return m
root=scene.collection;col=bpy.data.collections.new('OriginFall lighting original masters');root.children.link(col);records=[];exports=[];masters=[]
for i,(n,name,desc,W,H) in enumerate(DATA):
 aid=f'LGT-{n:06}';sub=bpy.data.collections.new(aid+' '+name);col.children.link(sub);rec={'id':aid,'name':name,'description':desc,'nodes':{}}
 for label,lod,lit in [('MASTER','MASTER',True),('R0_lit','R0',True),('R1_lit','R1',True),('R0_off','R0',False),('R1_off','R1',False)]+([('R2_lit','R2',True)] if i in (6,8,9) else [])+([('R0_red','R0',True),('R1_red','R1',True)] if i==0 else [('R0_white','R0',True),('R1_white','R1',True),('R2_white','R2',True)] if i==8 else []):
  o=create(i,lod,lit,color="white" if label.endswith("white") else "red" if label.endswith("red") else "amber").obj(aid+'_'+label,sub,(i%5*4,i//5*4,0) if label=='MASTER' else (0,0,0));o.data.calc_loop_triangles();rec['nodes'][label]={'triangles':len(o.data.loop_triangles),'emissive_faces':sum(f.material_index==1 for f in o.data.polygons)}
  if label=='MASTER':masters.append(o)
  else:exports.append(o);o.hide_set(True);o.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Lighting_Future_006.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in exports:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=exports[0];bpy.ops.export_scene.gltf(filepath=str(out/'Lighting_Future_006.glb'),export_format='GLB',use_selection=True,export_normals=True,export_materials='EXPORT',export_lights=False)
(out/'manifest.json').write_text(json.dumps({'pack':'Lighting Future 006','records':records,'blender':bpy.app.version_string,'scope':'Exterior decorative visual emission only; no light objects, gameplay, fuel simulation, or terrain illumination. R2 cull for small props and all unlit.'},indent=2)+'\n')
