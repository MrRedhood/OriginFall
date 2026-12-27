import bpy,math,json,os,random
from mathutils import Vector
from math import sin,cos,pi,sqrt
from array import array
OUT=os.path.dirname(os.path.abspath(__file__))
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
specs=[
 ('FAU-000092','Tuna — real adult wildlife visual','tuna',1.45,(.20,.30,.34),(.67,.69,.64)),
 ('FAU-000093','Salmon — real adult wildlife visual','salmon',.72,(.27,.32,.26),(.59,.52,.44)),
 ('FAU-000095','Carp — real adult wildlife visual','carp',.50,(.38,.32,.17),(.67,.58,.32)),
 ('FAU-000096','Catfish — real adult wildlife visual','catfish',.63,(.28,.27,.19),(.56,.49,.35)),
 ('FAU-000098','Electric eel — real adult wildlife visual','eel',1.4,(.23,.24,.16),(.39,.36,.25)),
 ('FAU-000099','Seahorse — real adult wildlife visual','seahorse',.15,(.49,.34,.16),(.71,.54,.26)),
 ('FAU-000100','Clownfish — real adult wildlife visual','clown',.095,(.70,.27,.045),(.85,.81,.66)),
 ('FAU-00104','Octopus — real adult wildlife visual','octopus',.78,(.39,.20,.13),(.61,.34,.22)),
 ('FAU-00105','Squid — real adult wildlife visual','squid',.61,(.43,.28,.24),(.71,.51,.43)),
 ('FAU-00107','Jellyfish — real adult wildlife visual','jelly',.39,(.54,.61,.70),(.69,.74,.77)),
 ('FAU-00108','Sea turtle — real adult wildlife visual','seaturtle',.90,(.30,.28,.15),(.49,.40,.23)),
 ('FAU-00112','Crab — real adult wildlife visual','crab',.22,(.36,.20,.12),(.59,.39,.22)),
 ('FAU-00113','Lobster — real adult wildlife visual','lobster',.35,(.24,.18,.12),(.40,.29,.19)),
 ('FAU-00114','Shrimp — real adult wildlife visual','shrimp',.10,(.60,.38,.27),(.72,.50,.40)),
 ('FAU-00116','Starfish — real adult wildlife visual','starfish',.26,(.61,.26,.08),(.76,.41,.17)),
 ('FAU-00123','Axolotl — real adult wildlife visual','axolotl',.24,(.54,.40,.33),(.66,.23,.25)),
]
# Normalize old five-digit IDs consistently.
specs=[('FAU-'+x[0].split('-')[1].zfill(6),*x[1:]) for x in specs]
mat=bpy.data.materials.new('OriginFall ecological pattern atlas');mat.use_nodes=True
nd=mat.node_tree.nodes;l=mat.node_tree.links
pbs=nd.get('Principled BSDF');pbs.inputs['Roughness'].default_value=.76
vc=nd.new('ShaderNodeVertexColor');vc.layer_name='Tint'
N=512;px=array('f')
for y in range(N):
 for x in range(N):
  s=.96+.011*cos(x*2.3+y*.7)+.013*sin(y*1.82+3*sin(x*2.3))+.008*sin(x*2.1-y*1.5)
  if x>450 or y>450:s=1
  px.extend((s,s,s,1))
img=bpy.data.images.new('Fine natural surface relief',width=N,height=N,alpha=False);img.pixels.foreach_set(px);img.pack()
tx=nd.new('ShaderNodeTexImage');tx.image=img
mul=nd.new('ShaderNodeMixRGB');mul.blend_type='MULTIPLY';mul.inputs[0].default_value=1;l.new(vc.outputs['Color'],mul.inputs[1]);l.new(tx.outputs['Color'],mul.inputs[2]);l.new(mul.outputs['Color'],pbs.inputs['Base Color'])
def mix(a,b,t):return tuple(a[i]*(1-t)+b[i]*t for i in range(3))
def v(x):return Vector(x)
def rgba(c,k=1):return tuple(max(.003,min(.98,x*k)) for x in c)+(1,)
class B:
 def __init__(self,S,lev):self.S=S;self.lev=lev;self.n=[6,8,12,24][lev];self.v=[];self.f=[];self.c=[];self.w=[]
 def add(self,verts,faces,col,bone='body',palette=None):
  off=len(self.v);self.v.extend(tuple(v(p)*self.S) for p in verts);self.f.extend(tuple(off+i for i in f) for f in faces)
  for i,p in enumerate(verts):self.c.append(rgba(palette(p) if palette else col,.94+.09*sin(sum(p)*43+i*.53)))
  self.w.extend([bone]*len(verts))
 def sweep(self,pts,radii,col,bone='body',sides=None,flatten=1,palette=None):
  n=sides or self.n;verts=[];faces=[]
  for j,p in enumerate(pts):
   P=v(p);d=(v(pts[min(j+1,len(pts)-1)])-v(pts[max(j-1,0)])).normalized();a=d.cross(Vector((0,1,0)))
   if a.length<.01:a=d.cross(Vector((0,0,1)))
   a.normalize();bb=d.cross(a).normalized()
   for i in range(n):
    t=2*pi*i/n;r=radii[j] if isinstance(radii[j],(int,float)) else radii[j][0];r2=r*flatten if isinstance(radii[j],(int,float)) else radii[j][1]
    verts.append(P+r*a*cos(t)+r2*bb*sin(t))
  for j in range(len(pts)-1):
   for i in range(n):
    a=j*n+i;b=j*n+(i+1)%n;faces.extend([(a,b,a+n),(b,b+n,a+n)])
  for j,k in [(0,True),(len(pts)-1,False)]:
   z=len(verts);verts.append(v(pts[j]))
   for i in range(n):
    a=j*n+i;b=j*n+(i+1)%n;faces.append((z,b,a) if k else (z,a,b))
  self.add(verts,faces,col,bone,palette)
 def ell(self,c,r,col,bone='body',detail=0,palette=None):
  n=max(5,self.n+detail);m=max(3,[3,4,6,12][self.lev]+detail//2);verts=[(c[0],c[1],c[2]+r[2])];faces=[]
  for j in range(1,m):
   t=pi*j/m
   for i in range(n):
    p=2*pi*i/n;verts.append((c[0]+r[0]*sin(t)*cos(p),c[1]+r[1]*sin(t)*sin(p),c[2]+r[2]*cos(t)))
  end=len(verts);verts.append((c[0],c[1],c[2]-r[2]))
  for i in range(n):
   k=(i+1)%n;faces.append((0,1+i,1+k))
   for j in range(m-2):
    a=1+j*n+i;b=1+j*n+k;faces.extend([(a,a+n,b+n),(a,b+n,b)])
   faces.append((end,1+(m-2)*n+k,1+(m-2)*n+i))
  self.add(verts,faces,col,bone,palette)
 def membrane(self,outline,col,bone='body',pattern=None,center=None):
  # Curved closed wing or fin blade: interpolated natural scalloped outline,
  # separate interior rings capture camber, actual patterns and gill/wing edges.
  pts=[v(q) for q in outline];n=len(pts)
  c=sum(pts,Vector())/n if center is None else v(center)
  normal=(pts[1]-pts[0]).cross(pts[2]-pts[0])
  if normal.length<.001:normal=(pts[2]-pts[0]).cross(pts[3]-pts[0])
  normal.normalize()
  sub=[1,1,2,5][self.lev]
  boundary=[]
  for j in range(n):
   a,b=pts[j],pts[(j+1)%n];pre=pts[(j-1)%n];post=pts[(j+2)%n]
   for k in range(sub):
    t=k/sub;v0=.5*((2*a)+(-pre+b)*t+(2*pre-5*a+4*b-post)*t*t+(-pre+3*a-3*b+post)*t*t*t);boundary.append(v0)
  n=len(boundary);verts=list(boundary);faces=[]
  for side in (1,-1):
   inner=[]
   rings=2 if self.lev>=2 else 1
   for r in range(rings):
    fac=.48 if rings==1 else .75 if r==0 else .35
    for q in boundary:inner.append(c+(q-c)*fac+normal*(side*.024*(1-fac)))
   offset=len(verts);verts+=inner;mid=len(verts);verts.append(c+normal*(side*.032))
   prev=list(range(n))
   for r in range(rings):
    cur=list(range(offset+r*n,offset+(r+1)*n))
    for j in range(n):
     k=(j+1)%n;faces.extend([(prev[j],prev[k],cur[k]),(prev[j],cur[k],cur[j])])
    prev=cur
   for j in range(n):faces.append((prev[j],prev[(j+1)%n],mid))
  self.add(verts,faces,col,bone,pattern)
 def finish(self,id,name,tier):
  import bmesh
  f=[x for x in self.f if (v(self.v[x[1]])-v(self.v[x[0]])).cross(v(self.v[x[2]])-v(self.v[x[0]])).length_squared>1e-20]
  me=bpy.data.meshes.new(id+'_'+tier+'_mesh');me.from_pydata(self.v,[],f);me.update();bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(me);bm.free()
  tint=me.color_attributes.new(name='Tint',type='BYTE_COLOR',domain='POINT');me.color_attributes.active_color=tint
  for a,c in zip(tint.data,self.c):a.color=c
  uv=me.uv_layers.new(name='DetailUV')
  for pp in me.polygons:
   pp.use_smooth=True
   for li in pp.loop_indices:
    p=me.vertices[me.loops[li].vertex_index].co/self.S;uv.data[li].uv=(.42+p.x*.24+.06*abs(p.y),.42+p.z*.24+.10*p.y)
  ob=bpy.data.objects.new(id+'_'+tier,me);bpy.context.collection.objects.link(ob);ob.data.materials.append(mat);ob['primary_id']=id;ob['asset_name']=name;ob['lod']=tier
  return ob
def profile(B,P,col,pal):
 factor=[1,1,3,7][B.lev];pts=[];rs=[]
 for j in range(len(P)-1):
  a=v(P[j][:3]);b=v(P[j+1][:3])
  # P=(x,z,vertical radius,width); cubic interpolation for body contour only.
  A=P[max(j-1,0)];D=P[min(j+2,len(P)-1)];C=P[j+1];B0=P[j]
  for k in range(factor):
   t=k/factor
   r0=[.5*(2*B0[i]+(-A[i]+C[i])*t+(2*A[i]-5*B0[i]+4*C[i]-D[i])*t*t+(-A[i]+3*B0[i]-3*C[i]+D[i])*t*t*t) for i in range(4)]
   x,z,rr,ww=r0;pts.append((x,0,z));rs.append((max(.004,rr),max(.004,ww)))
 x,z,rr,ww=P[-1];pts.append((x,0,z));rs.append((rr,ww))
 B.sweep(pts,rs,col,palette=pal,sides=[6,8,16,32][B.lev])
def fishreal(B,kind,col,accent):
 P={
 'tuna':[(-.43,.16,.025,.026),(-.31,.17,.058,.055),(-.05,.20,.113,.10),(.20,.21,.10,.091),(.38,.19,.067,.060),(.48,.18,.015,.021)],
 'salmon':[(-.42,.16,.022,.020),(-.27,.18,.060,.041),(-.04,.20,.103,.080),(.25,.19,.095,.065),(.39,.18,.053,.047),(.48,.17,.023,.028)],
 'carp':[(-.42,.16,.027,.030),(-.26,.19,.080,.058),(-.04,.22,.155,.093),(.21,.21,.133,.087),(.40,.17,.065,.072),(.48,.15,.028,.047)],
 'catfish':[(-.44,.15,.022,.02),(-.29,.16,.059,.045),(-.03,.17,.10,.096),(.24,.18,.108,.135),(.40,.17,.083,.114),(.50,.16,.040,.082)],
 'clown':[(-.32,.15,.018,.025),(-.20,.16,.075,.045),(-.025,.20,.17,.073),(.15,.20,.155,.067),(.28,.18,.075,.070),(.34,.17,.033,.038)],
 }[kind]
 def pal(p):
  x,y,z=p
  if kind=='clown':
   if abs(x-.19)<.032 or abs(x+.05)<.035 or abs(x+.235)<.025:return accent
   if abs(x-.19)<.043 or abs(x+.05)<.044 or abs(x+.235)<.034:return(.09,.065,.03)
   return col
  if kind=='carp':return mix(col,accent,.22+.27*max(0,cos(68*x+10*z)*cos(73*z)))
  if kind=='salmon' and z>.16:
   if cos(91*x)*cos(72*z+6*y)>.48:return(.075,.077,.052)
   return mix(col,accent,.21)
  return mix(col,accent,.78 if z<.115 else .20 if z<.17 else .03)
 profile(B,P,col,pal)
 tx=P[0][0];z=.16
 if kind=='tuna':pts=[(tx,0,z),(tx-.18,0,.32),(tx-.12,0,.19),(tx-.16,0,.018),(tx-.05,0,.10)]
 elif kind=='clown':pts=[(tx,0,z),(tx-.17,0,.28),(tx-.19,0,.15),(tx-.17,0,.045),(tx,0,.12)]
 else:pts=[(tx,0,z),(tx-.16,0,.29),(tx-.08,0,.17),(tx-.16,0,.05),(tx,0,.12)]
 B.membrane(pts,col,'tail',pal)
 df=.23 if kind=='carp' else .17 if kind=='tuna' else .095 if kind in ('catfish','clown') else .13
 B.membrane([(.18,0,.26),(.05,0,.28+df),(-.12,0,.25+df*.45),(-.25,0,.21)],col,'body',pal)
 if kind=='tuna' and B.lev>=1:
  for j in range(3):B.membrane([(-.18-.06*j,0,.23-.016*j),(-.21-.06*j,0,.27-.016*j),(-.26-.06*j,0,.22-.016*j)],accent)
 if kind=='salmon':B.membrane([(-.23,0,.23),(-.27,0,.28),(-.32,0,.20)],accent)
 for s,side in ((-1,'L'),(1,'R')):
  B.membrane([(.20,s*.050,.15),(.02,s*.15,.11),(-.12,s*.12,.07),(.02,s*.05,.13)],col,'wing_'+side)
  B.membrane([(-.15,s*.040,.115),(-.28,s*.08,.058),(-.32,s*.048,.12)],accent,'body')
  if B.lev>=1:
   ex=P[-2][0]+.025;ew=P[-2][3]
   B.ell((ex,s*ew*.9,.205),(.019,.009,.019),(.15,.14,.095),'head',detail=-4)
   B.ell((ex+.006,s*(ew*.9+.006),.205),(.011,.006,.012),(.012,.011,.008),'head',detail=-5)
  if kind in ('catfish','carp'):
   length=.25 if kind=='catfish' else .090
   for k in range(2 if B.lev>=2 else 1):B.sweep([(P[-1][0]-.025,s*P[-1][3]*.62,.16),(.52+length*.35,s*(.08+k*.03),.15-k*.03),(.51+length,s*(.14+k*.035),.12-k*.02)],[.008,.005,.001],accent,'head',sides=4)
def eel(B,col,accent):
 pts=[];rs=[];n=[8,13,26,62][B.lev]
 for j in range(n):
  t=j/(n-1);pts.append((-.63+1.13*t,.08*sin(t*8),.15+.024*sin(t*4)));rs.append((.015+.057*sin(pi*t*.86),.010+.043*sin(pi*t*.94)))
 B.sweep(pts,rs,col,palette=lambda p:mix(col,accent,.45 if p[2]<.13 else .06))
 # Long continuous lower fin follows actual elongated outline.
 p0=[(-.58,-.06,.12),(-.18,.07,.085),(.32,-.03,.11),(.22,-.03,.04),(-.20,.03,.02),(-.55,-.04,.062)]
 B.membrane(p0,accent,'body')
 B.ell((.51,0,.17),(.085,.047,.043),col,'head',detail=-2)
 for s in (-1,1):
  if B.lev>0:B.ell((.55,s*.04,.181),(.013,.007,.012),(.014,.013,.01),'head',detail=-5)
def seahorse(B,col,accent):
 pts=[(.02,0,.70),(-.08,0,.57),(-.12,0,.41),(-.14,0,.26),(-.25,0,.12),(-.40,.03,.10),(-.46,.035,.20),(-.39,.04,.26),(-.32,.04,.21)]
 B.sweep(pts,[.052,.08,.12,.09,.05,.033,.018,.009,.003],col,palette=lambda p:mix(col,accent,.3+.23*sin(69*p[2])**2))
 B.ell((.02,0,.74),(.095,.073,.091),col,'head')
 B.sweep([(.06,0,.74),(.17,0,.71),(.26,0,.69)],[.038,.029,.014],accent,'head',sides=7)
 for s,side in ((-1,'L'),(1,'R')):
  if B.lev>0:B.ell((.075,s*.064,.765),(.023,.013,.021),(.025,.018,.008),'head',detail=-4)
  B.membrane([(-.13,0,.45),(-.24,s*.02,.47),(-.25,s*.03,.34),(-.13,0,.32)],accent,'wing_'+side)
 if B.lev>=2:
  for j in range(5):B.sweep([(-.065,0,.68-j*.085),(-.14,0,.69-j*.085)],[.019,.002],accent,sides=4)
def ceph(B,kind,col,accent):
 octo=kind=='octopus'
 B.ell((-.08,0,.23),(.23,.18,.16) if octo else (.36,.115,.11),col,palette=lambda p:mix(col,accent,.18+.19*sin(p[0]*53+p[1]*65)**2))
 B.ell((.14,0,.17),(.11,.115,.09),col,'head')
 for j in range(8 if B.lev>=1 else 5):
  a=2*pi*j/8 if octo else 2*pi*j/8+.5
  if octo:pts=[(.13+.05*cos(a),.08*sin(a),.14),(.20+.17*cos(a),.22*sin(a),.10),(.20+.31*cos(a),.37*sin(a),.045),(.23+.40*cos(a+.15),.45*sin(a+.15),.018)]
  else:pts=[(.19,.058*sin(a),.13+.06*cos(a)),(.32,.087*sin(a),.11+.06*cos(a)),(.47,.16*sin(a),.075+.07*cos(a)),(.60,.20*sin(a),.04+.06*cos(a))]
  side='L' if sin(a)<0 else 'R'
  B.sweep(pts,[.038,.029,.017,.002],col,'wing_'+side,sides=6 if B.lev<3 else 15)
  if B.lev>=3:
   for k in range(4):
    t=(k+1)/6;P=v(pts[0]).lerp(v(pts[2]),t);P.z-=.02;B.ell(P,(.015,.014,.008),accent,'wing_'+side,detail=-10)
 for s,side in ((-1,'L'),(1,'R')):
  if B.lev>0:B.ell((.17,s*.097,.20),(.025,.015,.022),(.045,.032,.022),'head',detail=-4)
  if not octo:
   B.membrane([(-.35,0,.23),(-.27,s*.21,.22),(-.09,s*.12,.19),(-.14,0,.2)],col,'body')
   B.sweep([(.21,s*.05,.15),(.45,s*.09,.13),(.70,s*.17,.10),(.80,s*.19,.08)],[.025,.016,.010,.003],accent,'wing_'+side,sides=6)
def jelly(B,col,accent):
 # Closed bell silhouette, layered radial lobes/tentacles. Opaque mobile art proxy.
 B.ell((0,0,.45),(.34,.34,.22),col,palette=lambda p:mix(col,accent,.20+.17*sin(math.atan2(p[1],p[0])*12)**2))
 B.ell((0,0,.31),(.26,.26,.06),accent,detail=-2)
 for j in range([4,6,10,24][B.lev]):
  a=2*pi*j/([4,6,10,24][B.lev]);r=.27
  B.sweep([(r*cos(a),r*sin(a),.32),(.22*cos(a+.21),.22*sin(a+.21),.21),(.16*cos(a-.3),.16*sin(a-.3),.08),(.10*cos(a+.4),.10*sin(a+.4),-.10-.035*cos(j))],[.014,.011,.007,.001],accent,'wing_'+('L' if sin(a)<0 else 'R'),sides=4)
 for j in range(4 if B.lev>0 else 2):
  a=j*pi/2
  B.sweep([(.09*cos(a),.09*sin(a),.31),(.10*cos(a+.3),.10*sin(a+.3),.18),(.065*cos(a-.4),.065*sin(a-.4),.04)],[.049,.033,.006],col,'tail',sides=6)
def turtle(B,col,accent):
 B.ell((-.06,0,.23),(.35,.25,.14),col,palette=lambda p:mix(col,accent,.26+.24*sin(35*p[0])*sin(42*p[1])))
 B.ell((-.06,0,.145),(.31,.24,.043),accent,detail=-2)
 B.sweep([(.18,0,.19),(.33,0,.18),(.43,0,.19)],[.063,.069,.043],col,'head',sides=8)
 B.ell((.41,0,.19),(.074,.061,.045),col,'head')
 for s,side in ((-1,'L'),(1,'R')):
  B.membrane([(.20,s*.13,.18),(.04,s*.44,.15),(-.22,s*.50,.12),(-.11,s*.22,.15)],col,'wing_'+side)
  B.membrane([(-.26,s*.12,.18),(-.43,s*.25,.14),(-.51,s*.16,.12),(-.31,s*.08,.15)],col,'body')
  if B.lev>=1:B.ell((.446,s*.052,.21),(.017,.010,.015),(.016,.014,.010),'head',detail=-4)
 if B.lev>=2:
  for j in range(4):
   x=-.28+j*.13;B.sweep([(x,-.16,.286),(x-.035,0,.37),(x,.16,.286)],[.007,.006,.004],accent,sides=4)
 B.sweep([(-.38,0,.17),(-.46,0,.16),(-.50,0,.14)],[.027,.017,.003],col,'tail',sides=6)
def crustacean(B,kind,col,accent):
 crab=kind=='crab';shrimp=kind=='shrimp'
 B.ell((-.03,0,.18),(.29,.30,.14) if crab else (.24,.11,.11),col,palette=lambda p:mix(col,accent,.20+.22*sin(43*p[0])**2))
 if not crab:
  pts=[(-.03,0,.17),(-.18,0,.16),(-.32,0,.13),(-.44,0,.08),(-.51,0,.035)]
  if shrimp:pts=[(-.09,0,.18),(-.27,0,.18),(-.39,0,.12),(-.43,0,.045),(-.37,0,.025)]
  for j in range(4):
   p=pts[j+1];radius=.10-.017*j
   B.ell(p,(.12,.095-.012*j,radius),col,'tail',detail=-3,palette=lambda p:mix(col,accent,.20+.39*sin(55*p[0])**2))
  for sg in (-1,1):B.membrane([pts[-2],(-.56,sg*.10,.025),(-.66,sg*.085,.015),(-.59,0,.03)],accent,'tail')
 for s,side in ((-1,'L'),(1,'R')):
  for j in range(4 if B.lev>=1 else 2):
   x=.10-j*.105
   y=.20 if crab else .09
   B.sweep([(x,s*y,.14),(x-.04,s*(y+.10),.11),(x-.11,s*(y+.17),.02)],[.026,.019,.004],accent,'wing_'+side,sides=5)
  if not shrimp:
   y=.21 if crab else .07
   B.sweep([(.12,s*y,.14),(.27,s*(y+.11),.17),(.43,s*(y+.13),.16)],[.065,.062,.045],col,'wing_'+side,sides=6)
   B.ell((.43,s*(y+.13),.16),(.11 if crab else .15,.074,.066),col,'wing_'+side,detail=-2)
   for t in (-1,1):B.sweep([(.47,s*(y+.13)+t*.03,.16),(.59,s*(y+.13)+t*.047,.16),(.66,s*(y+.13)+t*.019,.15)],[.034,.026,.004],accent,'wing_'+side,sides=5)
  else:
   B.sweep([(.13,s*.07,.16),(.27,s*.12,.14),(.39,s*.10,.105)],[.020,.015,.003],accent,'wing_'+side,sides=5)
  B.sweep([(.15,s*.07,.24),(.27,s*.12,.29)],[.020,.012],col,'head',sides=5)
  if B.lev>0:B.ell((.27,s*.12,.29),(.022,.022,.02),(.012,.010,.008),'head',detail=-4)
  if not crab:B.sweep([(.19,s*.06,.24),(.41,s*.13,.29),(.67,s*.19,.35)],[.009,.006,.001],accent,'head',sides=4)
def star(B,col,accent):
 B.ell((0,0,.10),(.16,.16,.06),col)
 for j in range(5):
  a=j*2*pi/5;pts=[(.07*cos(a),.07*sin(a),.09),(.20*cos(a),.20*sin(a),.085),(.34*cos(a),.34*sin(a),.07),(.48*cos(a),.48*sin(a),.025)]
  B.sweep(pts,[(.055,.104),(.07,.085),(.045,.059),(.004,.006)],col,'body',palette=lambda p:mix(col,accent,.24+.22*sin(61*p[0])*sin(74*p[1])))
  if B.lev>=3:
   for k in range(4):B.ell(((.16+k*.065)*cos(a),(.16+k*.065)*sin(a),.14-.017*k),(.021,.021,.014),accent,detail=-12)
def axolotl(B,col,accent):
 B.sweep([(-.34,0,.13),(-.17,0,.17),(.06,0,.18),(.23,0,.18),(.38,0,.15)],[.06,.09,.11,.10,.057],col,flatten=.90)
 B.ell((.32,0,.18),(.15,.12,.073),col,'head')
 B.sweep([(-.33,0,.15),(-.49,.02,.13),(-.66,.075,.10),(-.79,.12,.07)],[.07,.059,.035,.003],col,'tail',flatten=.45)
 B.membrane([(-.29,0,.17),(-.49,.02,.25),(-.68,.075,.16),(-.79,.12,.07)],accent,'tail')
 for s,side in ((-1,'L'),(1,'R')):
  for x in (.14,-.20):
   B.sweep([(x,s*.07,.14),(x-.07,s*.17,.06),(x+.02,s*.24,.02)],[.031,.021,.009],col,'wing_'+side,sides=5)
  if B.lev>=1:B.ell((.38,s*.10,.216),(.017,.011,.016),(.016,.013,.010),'head',detail=-5)
  for j in range(2 if B.lev==0 else 3):
   x=.22-j*.048;z=.20+j*.03
   B.sweep([(x,s*.095,z),(x-.04,s*.17,z+.075),(x-.09,s*.27,z+.11)],[.024,.018,.003],accent,'head',sides=5)
   if B.lev>=2:
    for k in range(3):B.sweep([(x-.03-k*.018,s*(.16+k*.028),z+.06+k*.014),(x-.07-k*.023,s*(.19+k*.028),z+.12+k*.018)],[.008,.001],accent,'head',sides=4)
def rig(id,obj,B,kind,S):
 arm=bpy.data.armatures.new(id+'_skeleton');ao=bpy.data.objects.new(id+'_rig',arm);bpy.context.collection.objects.link(ao);bpy.context.view_layer.objects.active=ao;ao.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
 def bone(n,h,t,p=None):
  b=arm.edit_bones.new(n);b.head=v(h)*S;b.tail=v(t)*S
  if p:b.parent=arm.edit_bones[p]
 bone('body',(0,0,.10),(.15,0,.15))
 bone('head',(.15,0,.15),(.32,0,.18),'body');bone('tail',(-.15,0,.13),(-.48,0,.1),'body')
 for s,side in [(-1,'L'),(1,'R')]:bone('wing_'+side,(0,s*.05,.15),(0,s*.25,.18),'body')
 bpy.ops.object.mode_set(mode='OBJECT');ao.select_set(False)
 for b in arm.bones:
  vg=obj.vertex_groups.new(name=b.name);ix=[i for i,w in enumerate(B.w) if (('body' if kind in ('eel','seahorse','starfish') else w)==b.name)]
  if ix:vg.add(ix,1,'REPLACE')
 mod=obj.modifiers.new('Ecological articulation','ARMATURE');mod.object=ao;obj.parent=ao
 for f,t in [(1,0),(12,.32),(24,0)]:
  for name in (('body',) if kind in ('eel','seahorse','starfish') else ('wing_L','wing_R','tail')):
   pb=ao.pose.bones[name];pb.rotation_mode='XYZ';pb.rotation_euler=(0,0,t*.2) if name=='body' else (t*.25*(1 if name!='wing_R' else -1),0,0) if name!='tail' else (0,0,t*.2)
   pb.keyframe_insert('rotation_euler',frame=f)
 ac=ao.animation_data.action;ac.name=id+'_behavior';tr=ao.animation_data.nla_tracks.new();tr.name=id+'_behavior';tr.strips.new(ac.name,1,ac);ao.animation_data.action=None;bpy.context.scene.frame_set(1)
 return ao
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=False;scene.world.use_nodes=True;scene.world.node_tree.nodes.get('Background').inputs['Strength'].default_value=.75
scene.view_settings.view_transform='AgX';scene.render.resolution_x=420;scene.render.resolution_y=420;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True
bpy.ops.object.light_add(type='AREA');key=bpy.context.object
bpy.ops.object.light_add(type='AREA');rim=bpy.context.object
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
groups={};rigs={};rows=[]
for id,name,kind,S,base,accent in specs:
 groups[id]={}
 for level,tier in [(3,'MASTER'),(2,'R0'),(1,'R1'),(0,'R2')]:
  b=B(S,level)
  if kind in ('tuna','salmon','carp','catfish','clown'):fishreal(b,kind,base,accent)
  elif kind=='eel':eel(b,base,accent)
  elif kind=='seahorse':seahorse(b,base,accent)
  elif kind in ('octopus','squid'):ceph(b,kind,base,accent)
  elif kind=='jelly':jelly(b,base,accent)
  elif kind=='seaturtle':turtle(b,base,accent)
  elif kind in ('crab','lobster','shrimp'):crustacean(b,kind,base,accent)
  elif kind=='starfish':star(b,base,accent)
  else:axolotl(b,base,accent)
  ob=b.finish(id,name,tier);groups[id][tier]=ob
  if tier in ('R1','R2'):
   target=470 if tier=='R1' else 192
   if len(ob.data.polygons)>target:
    bpy.context.view_layer.objects.active=ob;mod=ob.modifiers.new('Mobile distance budget','DECIMATE');mod.ratio=target/len(ob.data.polygons);bpy.ops.object.modifier_apply(modifier=mod.name)
  if tier=='R0':rigs[id]=rig(id,ob,b,kind,S)
 rows.append({'id':id,'name':name,'kind':kind,'size_scale_m':S,'triangles':{t:len(o.data.polygons) for t,o in groups[id].items()},'bones':5,'clip':'Simple fin/wing/tail articulation only, no full locomotion or gameplay'})
for id,name,kind,S,_,_ in specs:
 for aid,g in groups.items():
  for tier,o in g.items():o.hide_render=not(aid==id and tier=='R0')
 target=Vector((0,0,(.35 if kind in ('seahorse','jelly') else .18)*S))
 loc=(1.8*S,-2.6*S,2.7*S) if kind in ('ray','crab','moth','butterfly') else (1.8*S,-3.0*S,1.8*S)
 cam.location=loc;cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.clip_start=max(.000001,S*.001);cam.data.clip_end=max(1,S*100);cam.data.ortho_scale=1.6*S
 for lamp,loc,energy,size in [(key,(1*S,-2*S,3*S),95*S*S,1.8*S),(rim,(-1*S,1.5*S,2*S),75*S*S,1.5*S)]:
  lamp.location=loc;lamp.data.energy=energy;lamp.data.size=size;lamp.rotation_euler=(target-lamp.location).to_track_quat('-Z','Y').to_euler()
 scene.render.filepath=os.path.join(OUT,id+'_R0.png');bpy.ops.render.render(write_still=True)
 scene.render.resolution_x=128;scene.render.resolution_y=128;scene.render.filepath=os.path.join(OUT,id+'_icon.png');bpy.ops.render.render(write_still=True);scene.render.resolution_x=420;scene.render.resolution_y=420
for g in groups.values():
 for tier,o in g.items():o.hide_render=False;o.hide_set(tier!='R0')
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'Wildlife_Aquatic_002.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for id,g in groups.items():
 for tier,o in g.items():
  if tier!='MASTER':o.hide_set(False);o.select_set(True)
 rigs[id].select_set(True)
l.new(tx.outputs['Color'],pbs.inputs['Base Color'])
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,'Wildlife_Aquatic_002.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE',export_animations=True,export_animation_mode='NLA_TRACKS')
json.dump({'primary_count':len(rows),'blender':bpy.app.version_string,'assets':rows},open(os.path.join(OUT,'manifest.json'),'w'),indent=2)
