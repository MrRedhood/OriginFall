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
(62,'Airport taxiway edge light','raised enclosed blue ground marker, alternate white visual',.19,.34),
(65,'Emergency exit exterior lamp','closed green exterior light panel with neutral pictogram',.37,.20),
(66,'Security motion floodlight','closed twin rectangular lamps and small sensor cover',.46,.31),
(67,'Stadium exterior floodlight','stadium mast crown with rectangular high-density array',1.72,6.70),
(68,'Construction site light tower','mobile closed trailer and telescoping exterior mast lamp',1.8,3.65),
(69,'Porch ceiling lamp','shallow circular ceiling-mounted warm diffuser',.32,.12),
(70,'Doorway wall sconce','slim shielded bowed wall fixture',.18,.43),
(72,'Garden path marker','small hooded warm stake on garden pathway',.25,.41),
(73,'Courtyard string lights','drooping outdoor cable and distinct hanging bulb rhythm',2.20,.57),
(79,'Factory warning beacon','compact closed amber dome, optional red visual variant',.21,.26)]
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
 if far:
  for j,params in [(0,((0,0,.18),.055,.10,1 if color=='white' else 4)),(3,((0,-.07,6.39),.63,.45,1)),(4,((0,0,3.30),.28,.18,1)),(9,((0,0,.11),.066,.13,2 if color=='red' else 0))]:
   if i==j:rectmarker(*params)
  if i==8:
   for k in range(7):
    x=-.90+1.8*k/6;z=.52-.20*(1-(x/1.10)**2);rectmarker((x,0,z-.13),.028,.06,0)
  return m
 if i==0:
  lat((0,0,0),[(.01,.09),(.03,.09),(.06,.055),(.17,.047)],14,s=12 if master or near else 8)
  lat((0,0,.17),[(0,.067),(.025,.08)],14,s=12 if master or near else 8)
  globe((0,0,0),[(.194,.066),(.226,.075),(.28,.055),(.30,.035)],1 if color=='white' else 4,sides=14 if near or master else 8)
  lat((0,0,.297),[(0,.07),(.028,.069),(.037,.045)],14,s=12 if near or master else 8)
 elif i==1:
  box((0,0,.10),(.36,.07,.18),14)
  front_glow((0,-.037,.10),.30,.13,3)
  # Abstract neutral door-shaped pictogram; no actual regulatory sign design.
  box((-.052,-.04,.10),(.075,.007,.11),4)
  box((.048,-.04,.10),(.035,.007,.06),13)
 elif i==2:
  box((0,.047,.17),(.17,.07,.25),14)
  for ss in (-1,1):
   tube([(ss*.055,.005,.19),(ss*.13,-.05,.20)],[.018,.018],14,4)
   panel((ss*.134,-.06,.21),.18,.09,.14,1)
  lat((0,0,.05),[(0,.05),(.035,.064),(.085,.052)],13,s=8 if near or master else 6)
 elif i==3:
  post(6.17,.19)
  tube([(-.70,0,6.13),(.70,0,6.13)],[.055,.055],14,6 if near or master else 4)
  tube([(-.55,.02,6.11),(-.55,.02,6.67)],[.045,.045],14,4)
  tube([(.55,.02,6.11),(.55,.02,6.67)],[.045,.045],14,4)
  # Six distinct panel housings near, same six luminous cells at mid using a shared closed array.
  if near or master:
   for j in range(3):
    for z in (6.30,6.57):panel(((j-1)*.45,-.05,z),.39,.12,.21,1)
  else:
   box((0,-.05,6.435),(1.30,.12,.49),14)
   for j in range(3):
    for z in (6.30,6.57):front_glow(((j-1)*.45,-.112,z),.38,.17,1)
 elif i==4:
  box((0,0,.31),(1.28,.79,.43),14);box((0,0,.53),(.94,.70,.20),13)
  box((0,-.43,.36),(.64,.035,.29),12)
  for ss in (-1,1):
   # wheels represented as closed mechanical silhouette, no actual operation.
   n=12 if near or master else 7;rows=[]
   for x,R in [(ss*.60,.29),(ss*.74,.29),(ss*.76,.20)]:rows.append([V((x,R*math.cos(k*TAU/n),.29+R*math.sin(k*TAU/n))) for k in range(n)])
   for j in range(2):
    for k in range(n):l=(k+1)%n;m.face([rows[j][k],rows[j][l],rows[j+1][l],rows[j+1][k]],4)
   m.face(rows[-1],14)
  tube([(0,-.40,.23),(0,-.92,.23)],[.045,.045],14,4)
  tube([(-.40,-.36,.23),(0,-.79,.23),(.40,-.36,.23)],[.032,.032,.032],14,4)
  tube([(0,0,.56),(0,0,1.61),(0,0,2.71),(0,0,3.37)],[.087,.067,.050,.037],14,6 if near or master else 4)
  tube([(-.42,0,3.30),(.42,0,3.30)],[.032,.032],14,4)
  for ss in (-1,1):panel((ss*.32,-.02,3.39),.38,.16,.22,1)
 elif i==5:
  lat((0,0,0),[(.078,.15),(.098,.16),(.12,.15),(.135,.12)],14,s=18 if near or master else 10)
  globe((0,0,0),[(.025,.10),(.045,.139),(.079,.146)],0,sides=16 if near or master else 8)
  n=16 if near or master else 8;m.face([(.10*math.cos(j*TAU/n),.10*math.sin(j*TAU/n),.024) for j in range(n)],0 if lit else 13,kind=1 if lit else 0)
 elif i==6:
  box((0,.04,.215),(.14,.045,.41),14)
  # Tapered bowed vertical diffuser between dark shield caps.
  p=[(-.075,-.005,.095),(.075,-.005,.095),(.068,-.005,.34),(-.068,-.005,.34)]
  q=[(-.064,-.063,.11),(.064,-.063,.11),(.057,-.063,.32),(-.057,-.063,.32)]
  for k in range(4):l=(k+1)%4;m.face([p[k],p[l],q[l],q[k]],14)
  m.face(q,0 if lit else 13,kind=1 if lit else 0)
  box((0,-.015,.35),(.17,.10,.055),14);box((0,-.01,.075),(.18,.09,.055),14)
 elif i==7:
  tube([(0,0,.006),(0,0,.29)],[.022,.020],14,s=8 if near or master else 5)
  globe((0,0,0),[(.24,.04),(.28,.08),(.32,.085),(.355,.065)],0,sides=12 if near or master else 8)
  lat((0,0,.34),[(0,.12),(.025,.125),(.07,.05),(.075,.025)],14,s=12 if near or master else 8)
 elif i==8:
  points=[]
  for j in range(9):
   x=-1.10+j*.275;z=.52-.20*(1-(x/1.10)**2);points.append((x,0,z))
  tube(points,[.006]*len(points),4,s=4 if near or master else 3)
  n=7 if master or near else 7
  for j in range(n):
   x=-.90+1.8*j/(n-1);z=.52-.20*(1-(x/1.10)**2)
   tube([(x,0,z),(x,0,z-.06)],[.005,.005],4,4 if near or master else 3)
   # Tiny closed amber bulb body.
   globe((x,0,0),[(z-.13,.009),(z-.117,.023),(z-.087,.027),(z-.055,.012)],0,sides=8 if near or master else 4)
  # Keep identical bulb count at both LODs, lower segment resolution at distance.
 elif i==9:
  if head_mode!="head":lat((0,0,0),[(.009,.09),(.035,.105),(.065,.10),(.075,.09)],14,s=12 if near or master else 8)
  if head_mode!="base":
   # Partial bright dome sector, visual rotation only.
   n=14 if near or master else 8
   active=tuple(range(int(.60*n),n))
   globe((0,0,0),[(.076,.076),(.135,.091),(.19,.088),(.23,.065),(.247,.025)],2 if color=='red' else 0,sides=n,lit_sides=active,off_tile=11)
   lat((0,0,.244),[(0,.024),(.009,.018)],14,s=8)
 return m
root=scene.collection;col=bpy.data.collections.new('OriginFall lighting original masters');root.children.link(col);records=[];exports=[];masters=[]
for i,(n,name,desc,W,H) in enumerate(DATA):
 aid=f'LGT-{n:06}';sub=bpy.data.collections.new(aid+' '+name);col.children.link(sub);rec={'id':aid,'name':name,'description':desc,'nodes':{}}
 for label,lod,lit in [('MASTER','MASTER',True),('R0_lit','R0',True),('R1_lit','R1',True),('R0_off','R0',False),('R1_off','R1',False)]+([('R2_lit','R2',True)] if i in (0,3,4,8,9) else [])+([('R0_white','R0',True),('R1_white','R1',True),('R2_white','R2',True)] if i==0 else [('R0_red','R0',True),('R1_red','R1',True),('R2_red','R2',True)] if i==9 else []):
  o=create(i,lod,lit,color="white" if label.endswith("white") else "red" if label.endswith("red") else "amber").obj(aid+'_'+label,sub,(i%5*4,i//5*4,0) if label=='MASTER' else (0,0,0));o.data.calc_loop_triangles();rec['nodes'][label]={'triangles':len(o.data.loop_triangles),'emissive_faces':sum(f.material_index==1 for f in o.data.polygons)}
  if label=='MASTER':masters.append(o)
  else:exports.append(o);o.hide_set(True);o.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Lighting_Exterior_005.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in exports:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=exports[0];bpy.ops.export_scene.gltf(filepath=str(out/'Lighting_Exterior_005.glb'),export_format='GLB',use_selection=True,export_normals=True,export_materials='EXPORT',export_lights=False)
(out/'manifest.json').write_text(json.dumps({'pack':'Lighting Exterior 005','records':records,'blender':bpy.app.version_string,'scope':'Exterior decorative visual emission only; no light objects, gameplay, fuel simulation, or terrain illumination. R2 cull for small props and all unlit.'},indent=2)+'\n')
