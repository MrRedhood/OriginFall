import bpy,math,json,os,random
from mathutils import Vector
from math import sin,cos,pi,sqrt
from array import array
OUT=os.path.dirname(os.path.abspath(__file__))
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
specs=[
 ('FAU-000037','Komodo dragon — real adult wildlife visual','komodo',1.55,(.28,.27,.19),(.43,.40,.29)),
 ('FAU-000038','Python — real adult wildlife visual','python',1.1,(.37,.28,.16),(.18,.13,.085)),
 ('FAU-000039','Cobra — real adult wildlife visual','cobra',.78,(.35,.28,.14),(.18,.13,.07)),
 ('FAU-000041','Tortoise — real adult wildlife visual','tortoise',.48,(.31,.25,.15),(.48,.41,.26)),
 ('FAU-000042','Frog — real adult wildlife visual','frog',.12,(.24,.36,.16),(.42,.50,.23)),
 ('FAU-000043','Salamander — real adult wildlife visual','salamander',.20,(.13,.13,.10),(.70,.47,.09)),
 ('FAU-000044','Hedgehog — real adult wildlife visual','hedgehog',.25,(.27,.20,.13),(.43,.34,.23)),
 ('FAU-000045','Porcupine — real adult wildlife visual','porcupine',.66,(.23,.20,.15),(.55,.49,.37)),
 ('FAU-000046','Mole — real adult wildlife visual','mole',.16,(.13,.13,.125),(.42,.29,.22)),
 ('FAU-000047','Squirrel — real adult wildlife visual','squirrel',.28,(.42,.24,.12),(.68,.46,.30)),
 ('FAU-000048','Rat — real adult wildlife visual','rat',.25,(.29,.26,.22),(.52,.42,.33)),
 ('FAU-000050','Bat — real adult wildlife visual','bat',.26,(.20,.16,.12),(.35,.29,.22)),
 ('FAU-000052','Ant — real adult wildlife visual','ant',.009,(.15,.09,.055),(.36,.23,.13)),
 ('FAU-000053','Termite — real adult wildlife visual','termite',.0065,(.62,.51,.34),(.42,.29,.17)),
 ('FAU-000055','Dragonfly — real adult wildlife visual','dragonfly',.075,(.14,.29,.26),(.40,.46,.36)),
 ('FAU-000056','Earthworm — real adult wildlife visual','worm',.14,(.41,.23,.18),(.59,.34,.26)),
]
mat=bpy.data.materials.new('OriginFall ecological pattern atlas');mat.use_nodes=True
nd=mat.node_tree.nodes;l=mat.node_tree.links
pbs=nd.get('Principled BSDF');pbs.inputs['Roughness'].default_value=.76
vc=nd.new('ShaderNodeVertexColor');vc.layer_name='Tint'
N=512;px=array('f')
for y in range(N):
 for x in range(N):
  s=.91+.025*cos(x*2.3+y*.7)+.036*sin(y*.92+3*sin(x*.2))+.018*sin(x*2.1-y*1.5)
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
def shell(B,kind,base,accent):
 # Carapace follows anatomical relief; low aquatic terrapin and high domed woodland tortoise.
 rx=.47;ry=.33 if kind=='terrapin' else .37;h=.19 if kind=='terrapin' else .38;cz=.14 if kind=='terrapin' else .25
 n=[10,14,28,64][B.lev];rings=[4,6,10,24][B.lev]
 vs=[(0,0,cz+h)];fs=[]
 for j in range(1,rings+1):
  t=(pi*.5)*j/rings
  for i in range(n):
   p=2*pi*i/n;x=rx*sin(t)*cos(p);y=ry*sin(t)*sin(p)
   a=x/rx*(2.8 if kind=='terrapin' else 3.3)+.08*sin(y*12);b=y/ry*(2.3 if kind=='terrapin' else 2.8)+.13*sin(x*13)
   seam=max(math.exp(-((a-round(a))/.067)**2),math.exp(-((b-round(b))/.070)**2))
   z=cz+h*cos(t)-(.012 if kind=='terrapin' else .025)*seam*(sin(t)**.40)
   z+=.009*sin(5*p+6*t) if kind=='tortoise' else .004*sin(8*p+5*t);vs.append((x,y,z))
 for i in range(n):
  k=(i+1)%n;fs.append((0,1+i,1+k))
  for j in range(rings-1):
   a=1+j*n+i;b=1+j*n+k;fs.extend([(a,a+n,b+n),(a,b+n,b)])
 center=len(vs);vs.append((0,0,cz-.015))
 for i in range(n):fs.append((center,1+(rings-1)*n+(i+1)%n,1+(rings-1)*n+i))
 def pal(p):
  x,y,z=p;t=math.atan2(y/ry,x/rx);u=sqrt((x/rx)**2+(y/ry)**2);az=x/rx*(2.8 if kind=='terrapin' else 3.3)+.08*sin(y*12);rad=y/ry*(2.3 if kind=='terrapin' else 2.8)+.13*sin(x*13)
  edge=max(math.exp(-((az-round(az))/.11)**2),math.exp(-((rad-round(rad))/.10)**2))
  moss=max(0,sin(18*x+7*y)*sin(13*y+5*x));c=mix(base,accent,.26+.45*moss) if kind=='terrapin' else mix(base,accent,.32+.18*cos(rad*14))
  return mix(c,(.065,.065,.045),.65*edge)
 B.add(vs,fs,base,'body',pal)
 B.ell((0,0,cz-.026),(rx*.9,ry*.87,.075 if kind=='terrapin' else .11),mix(base,accent,.40),detail=-2)
 hz=cz-.01 if kind=='terrapin' else .22
 B.sweep([(.32,0,hz),(.45,0,hz+.01),(.59,0,hz+.02)],[.076,.065,.055],base,'head',sides=7 if B.lev<3 else 16,flatten=.83)
 B.ell((.61,0,hz+.035),(.095,.069,.063),base,'head',detail=-2)
 for s,side in [(-1,'L'),(1,'R')]:
  for xx in (.23,-.23):
   if kind=='terrapin':
    pts=[(xx,s*.23,cz-.04),(xx-.04,s*.36,.11),(xx-.08,s*.47,.07)]
    B.sweep(pts,[.082,.058,.046],base,'wing_'+side,sides=6 if B.lev<3 else 14,flatten=.68)
    if B.lev>=1:B.membrane([pts[-1],(xx-.16,s*.55,.05),(xx-.11,s*.59,.048),(xx-.04,s*.56,.056)],accent,'wing_'+side)
   else:
    pts=[(xx,s*.23,cz-.06),(xx+.03,s*.31,.13),(xx+.05,s*.33,.055)]
    B.sweep(pts,[.10,.085,.072],base,'wing_'+side,sides=6 if B.lev<3 else 14,flatten=.90)
    if B.lev>=2:
     for t in (-1,0,1):B.sweep([(xx+.05,s*.33+t*.034,.055),(xx+.11,s*.34+t*.037,.018)],[.013,.0025],(.49,.42,.28),'wing_'+side,sides=4)
  if B.lev>=1:B.ell((.64,s*.060,hz+.061),(.016,.008,.019),(.023,.018,.007),'head',detail=-4)
 B.sweep([(-.39,0,cz-.025),(-.51,0,cz-.06),(-.58,.018,.06)],[.045,.027,.004],base,'tail',sides=5 if B.lev<2 else 8)
def reptile(B,kind,col,lit):
 if kind=='komodo':
  B.sweep([(-.37,0,.20),(-.18,0,.22),(.015,0,.26),(.28,0,.24),(.45,0,.23),(.64,0,.21)],[(.08,.09),(.17,.16),(.18,.19),(.115,.105),(.095,.089),(.04,.059)],col,palette=lambda p:mix(col,lit,.20+.24*sin(48*p[0])*cos(55*p[2])))
  B.sweep([(-.37,0,.20),(-.58,.025,.15),(-.86,.105,.08),(-1.03,.17,.04)],[.09,.067,.034,.003],col,'tail',flatten=.75)
  for sg,side in ((-1,'L'),(1,'R')):
   for j,x in enumerate((.22,-.24)):
    B.sweep([(x,sg*.12,.18),(x-.08,sg*.25,.13),(x+.02,sg*.31,.04)],[.058,.046,.023],col,'wing_'+side,sides=6 if B.lev<3 else 14)
    if B.lev>=1:
     for k in (-1,0,1):B.sweep([(x+.02,sg*.31,.04),(x+.10+k*.024,sg*(.35+.01*abs(k)),.02)],[.015,.002],lit,'wing_'+side,sides=4)
   if B.lev>=1:B.ell((.56,sg*.060,.242),(.016,.010,.014),(.017,.016,.012),'head',detail=-5)
  if B.lev>=2:
   B.sweep([(.64,0,.20),(.73,0,.199),(.78,.017,.198)],[.008,.006,.002],(.54,.32,.20),'head',sides=4);B.sweep([(.73,0,.199),(.78,-.017,.198)],[.006,.002],(.54,.32,.20),'head',sides=4)
 elif kind=='salamander':
  B.sweep([(-.35,0,.11),(-.17,0,.14),(.04,0,.15),(.23,0,.15),(.39,0,.13)],[(.046,.05),(.081,.088),(.09,.115),(.075,.095),(.034,.056)],col,palette=lambda p:lit if sin(45*p[0]+13*p[1])*cos(51*p[1])>.48 else col)
  B.sweep([(-.35,0,.11),(-.57,.025,.10),(-.78,.08,.065),(-.89,.15,.035)],[.050,.041,.022,.002],col,'tail',flatten=.77)
  for sg,side in ((-1,'L'),(1,'R')):
   for x in (.18,-.23):
    B.sweep([(x,sg*.08,.12),(x-.07,sg*.18,.07),(x+.02,sg*.26,.025)],[.030,.019,.010],col,'wing_'+side,sides=6)
    if B.lev>=1:
     for t in (-1,0,1):B.sweep([(x+.02,sg*.26,.025),(x+.086+t*.017,sg*.30,.01)],[.006,.001],col,'wing_'+side,sides=4)
   if B.lev>=1:B.ell((.34,sg*.072,.170),(.022,.015,.018),(.012,.012,.009),'head',detail=-4)
 else:
  # Wide squat frog, folded rear thighs, long toes and rounded bulging eyes.
  B.ell((-.08,0,.21),(.24,.25,.20),col,palette=lambda p:mix(col,lit,.20+.25*max(0,sin(44*p[0])*cos(38*p[1]))))
  B.ell((.16,0,.23),(.19,.23,.15),col,'head')
  for sg,side in ((-1,'L'),(1,'R')):
   B.ell((-.17,sg*.19,.19),(.19,.12,.11),col,'wing_'+side,detail=-1)
   B.sweep([(-.21,sg*.21,.18),(-.33,sg*.29,.075),(-.11,sg*.31,.028)],[.065,.036,.024],lit,'wing_'+side,sides=7)
   B.sweep([(.12,sg*.13,.18),(.10,sg*.23,.07),(.22,sg*.22,.025)],[.035,.022,.012],col,'wing_'+side,sides=6)
   if B.lev>=1:
    for j in range(3):B.sweep([(-.11,sg*.31,.028),(.015+j*.016,sg*(.33+j*.022),.017)],[.012,.003],lit,'wing_'+side,sides=4)
   B.ell((.23,sg*.15,.34),(.065,.056,.055),lit,'head',detail=-2)
   if B.lev>=1:B.ell((.263,sg*.165,.36),(.033,.022,.026),(.019,.014,.008),'head',detail=-4)
def snake(B,kind,col,accent):
 # Python resting heavy ring; cobra upright separate expanded hood and tapering coil.
 cobra=kind=='cobra'
 pts=[];r=[];N=[11,17,30,85][B.lev]
 for j in range(N):
  t=j/(N-1);a=t*2*pi*(1.24 if cobra else 1.43)
  radius=.44*(1-.37*t)
  x=radius*cos(a);y=.62*radius*sin(a)
  z=.09+.015*t
  if cobra and t>.72:
   u=(t-.72)/.28;x=pts[-1][0]*(1-u)+.12*u if pts else .1;y=.10*(1-u);z=.10+.64*u
  elif not cobra and t>.85:
   u=(t-.85)/.15;x=.25*(1-u)+.45*u;y=.02*(1-u);z=.13+.045*u
  pts.append((x,y,z));r.append(.015+.072*sin(pi*(.06+t*.86))**.7)
 def pal(p):return accent if cos(32*p[0]+13*sin(16*p[1]))*cos(25*p[1]+5*p[2])>.10 else col
 B.sweep(pts,r,col,palette=pal,sides=[6,8,12,28][B.lev])
 end=pts[-1]
 B.ell((end[0]+.045,end[1],end[2]+.006),(.105,.067,.045),col,'head',palette=pal)
 if cobra:
  for sg,side in ((-1,'L'),(1,'R')):
   B.membrane([(end[0],0,end[2]+.020),(end[0]-.01,sg*.19,end[2]-.08),(end[0]-.06,sg*.17,end[2]-.28),(end[0]-.04,0,end[2]-.38)],col,'body',lambda p:mix(col,accent,.34+.3*sin(42*p[2])**2))
 for sg in (-1,1):
  if B.lev>=1:B.ell((end[0]+.08,sg*.057+end[1],end[2]+.02),(.017,.011,.015),(.02,.015,.009),'head',detail=-4)
 if B.lev>=2:
  t=(end[0]+.15,end[1],end[2]);B.sweep([t,(t[0]+.045,t[1],t[2]),(t[0]+.075,t[1]+.014,t[2])],[.005,.004,.001],(.54,.24,.18),'head',sides=4)
def rodent(B,kind,col,accent):
 # Discrete adult silhouettes: compact spiny hedgehog, heavily quilled porcupine,
 # subterranean shovel-pawed mole, red tree squirrel and long-tailed settlement rat.
 spec={'hedgehog':(.36,.24,.21,.19,.19,.13),'porcupine':(.42,.26,.26,.23,.21,.15),'mole':(.29,.15,.14,.14,.26,.10),'squirrel':(.28,.17,.21,.26,.22,.15),'rat':(.31,.17,.15,.15,.24,.11)}[kind]
 bx,by,bz,z,hx,hr=spec
 B.ell((-.06,0,z),(bx,by,bz),col,palette=lambda p:mix(col,accent,.3 if p[2]<z-.04 else .03))
 B.sweep([(hx-.08,0,z+.04),(hx+.10,0,z+.03),(hx+.18,0,z-.006)],[hr,hr*.73,.025],col,'head',flatten=.79)
 if kind in ('hedgehog','porcupine'):
  # Actual tapered quill geometry, strategic R0 density; fine color pattern and denser HQ.
  count=[8,18,64,240][B.lev] if kind=='hedgehog' else [6,13,42,175][B.lev]
  for j in range(count):
   a=j*2.399963;zv=.22+.73*((j+.5)/count);r=sqrt(max(0,1-zv*zv));x=-.06+bx*r*cos(a);y=by*r*sin(a);zz=z+bz*zv
   length=.039+.030*(.5+.5*cos(j*9)) if kind=='hedgehog' else .12+.16*(.5+.5*cos(j*9))
   direction=v((-.28+.28*cos(a),.48*sin(a),.6+zv*.4)).normalized()
   B.sweep([(x,y,zz),tuple(v((x,y,zz))+direction*length*.6),tuple(v((x,y,zz))+direction*length)],[.007 if kind=='hedgehog' else .009,.004,.001],accent,'body',sides=4,palette=lambda p:col if int((p[2]-z)*32)%2 else accent)
 for sg,side in ((-1,'L'),(1,'R')):
  for j,x in enumerate((.14,-.22)):
   x*=.9
   if kind=='squirrel' and j==1:B.ell((x,sg*.12,z*.78),(.12,.09,.14),col,'wing_'+side,detail=-2)
   B.sweep([(x,sg*by*.64,z*.74),(x-.045,sg*by*.87,.075),(x+.07,sg*by*.88,.032)],[.05,.032,.022],col,'wing_'+side,sides=6)
   if kind=='mole' and j==0:
    B.membrane([(x+.04,sg*.11,.04),(x+.15,sg*.08,.02),(x+.18,sg*.20,.02),(x+.07,sg*.23,.025)],accent,'wing_'+side)
    if B.lev>=2:
     for t in range(3):B.sweep([(x+.15,sg*(.10+t*.038),.025),(x+.21,sg*(.09+t*.043),.015)],[.01,.001],(.57,.46,.32),'wing_'+side,sides=4)
  if kind!='mole':
   radius=.052 if kind in ('rat','squirrel') else .034
   B.ell((hx,sg*.075,z+hr*.85),(radius,radius*.5,radius*1.2),col,'head',detail=-3)
  if B.lev>=1:B.ell((hx+.085,sg*.073,z+hr*.20),(.017 if kind!='mole' else .007,.010,.013),(.014,.012,.010),'head',detail=-5)
  if B.lev>=2 and kind in ('rat','squirrel'):
   for j in range(2):B.sweep([(hx+.13,sg*.035,z+.015),(hx+.20,sg*.14,z+.02+j*.015)],[.002,.0005],(.58,.52,.43),'head',sides=4)
 B.ell((hx+.18,0,z-.006),(.030,.036,.024),(.13,.095,.077),'head',detail=-3)
 if kind=='squirrel':
  B.sweep([(-.29,0,z+.02),(-.43,0,z+.12),(-.45,0,z+.36),(-.35,0,z+.53),(-.24,0,z+.55)],[.045,.088,.12,.095,.006],col,'tail',palette=lambda p:mix(col,accent,.32+.22*sin(39*p[2])))
 elif kind=='rat':B.sweep([(-.32,0,z),(-.49,.01,.08),(-.68,.08,.05),(-.80,.14,.06)],[.034,.025,.015,.002],accent,'tail',sides=7)
 elif kind=='mole':B.sweep([(-.30,0,.13),(-.41,.03,.08),(-.46,.05,.05)],[.029,.016,.002],accent,'tail',sides=6)
 elif kind=='porcupine':B.sweep([(-.43,0,z+.07),(-.58,0,z+.12),(-.64,0,z+.08)],[.05,.035,.002],col,'tail',sides=6)
def bat(B,col,accent):
 B.ell((-.02,0,.14),(.24,.13,.095),col);B.ell((.20,0,.18),(.092,.092,.075),col,'head',detail=-1)
 for s,side in ((-1,'L'),(1,'R')):
  B.membrane([(.13,s*.065,.17),(.22,s*.27,.23),(.10,s*.61,.19),(-.10,s*.49,.14),(-.18,s*.35,.10),(-.32,s*.22,.09),(-.22,s*.065,.13)],accent,'wing_'+side,center=(.02,s*.29,.17))
  if B.lev>=2:
   for x,y,z in ((.10,.61,.19),(-.10,.49,.14),(-.18,.35,.10),(-.32,.22,.09)):
    B.sweep([(.22,s*.27,.23),(x,s*y,z)],[.009,.003],col,'wing_'+side,sides=4)
  B.sweep([(.21,s*.06,.23),(.20,s*.085,.34),(.16,s*.095,.39)],[.044,.028,.005],col,'head',sides=6)
  if B.lev>=1:B.ell((.265,s*.068,.19),(.018,.010,.016),(.012,.01,.008),'head',detail=-4)
 B.membrane([(-.17,-.08,.13),(-.37,-.11,.09),(-.40,.11,.09),(-.17,.08,.13)],accent,'tail')
def micro(B,kind,col,accent):
 if kind=='worm':
  n=[12,20,38,95][B.lev];pts=[];r=[]
  for j in range(n):
   t=j/(n-1);pts.append((-.48+t*.95,.10*sin(t*8)+.06*sin(t*19),.07+.025*sin(t*pi)));r.append(.032+.012*sin(pi*t)+(.004 if int(j)%2 else -.003))
  B.sweep(pts,r,col,palette=lambda p:accent if -.14<p[0]<-.04 or sin(p[0]*145)>.68 else col)
  return
 if kind=='dragonfly':
  B.sweep([(-.45,0,.15),(-.27,0,.15),(-.06,0,.16),(.15,0,.18),(.23,0,.19)],[.018,.033,.040,.072,.050],col,palette=lambda p:accent if sin(p[0]*50)>.44 else col)
  B.ell((.26,0,.19),(.070,.087,.06),col,'head',detail=-2)
  for sg,side in ((-1,'L'),(1,'R')):
   B.ell((.278,sg*.057,.21),(.049,.041,.040),(.20,.31,.28),'head',detail=-2)
   for x in (.10,-.035):
    B.membrane([(x,sg*.035,.20),(x+.05,sg*.29,.21),(x-.04,sg*.51,.20),(x-.105,sg*.44,.19),(x-.09,sg*.13,.19)],(.64,.62,.51),'wing_'+side)
   if B.lev>=2:
    for j in range(2):B.sweep([(.14-j*.08,sg*.05,.21),(.02-j*.09,sg*.43,.21)],[.003,.001],accent,'wing_'+side,sides=4)
  return
 ant=kind=='ant'
 B.ell((-.23,0,.14),(.17,.10,.086),col)
 if ant:B.ell((-.04,0,.145),(.045,.045,.046),col)
 B.ell((.055,0,.155),(.13,.07,.063),col)
 B.ell((.22,0,.17),(.095 if ant else .112,.086,.073),accent,'head')
 for sg,side in ((-1,'L'),(1,'R')):
  for j in range(3 if B.lev>=1 else 2):
   x=.095-j*.10
   B.sweep([(x,sg*.05,.13),(x-.045,sg*.16,.095),(x+.03,sg*.24,.018)],[.018,.011,.003],col,'wing_'+side,sides=4)
  B.sweep([(.27,sg*.035,.21),(.35,sg*.12,.26),(.42,sg*.19,.24)],[.013,.008,.002],accent,'head',sides=4)
  if B.lev>=1:B.sweep([(.27,sg*.042,.145),(.36,sg*.062,.13),(.37,sg*.020,.14)],[.022,.015,.004],accent,'head',sides=5)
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
  vg=obj.vertex_groups.new(name=b.name);ix=[i for i,w in enumerate(B.w) if (('body' if kind in ('python','cobra','worm') else w)==b.name)]
  if ix:vg.add(ix,1,'REPLACE')
 mod=obj.modifiers.new('Ecological articulation','ARMATURE');mod.object=ao;obj.parent=ao
 for f,t in [(1,0),(12,.32),(24,0)]:
  for name in (('body',) if kind in ('python','cobra','worm') else ('wing_L','wing_R','tail','head')):
   pb=ao.pose.bones[name];pb.rotation_mode='XYZ';pb.rotation_euler=(0,0,t*.2) if name=='body' else (t*.30*(1 if name!='wing_R' else -1),0,0) if name!='tail' else (0,0,t*.25)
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
  if kind=='tortoise':shell(b,'tortoise',base,accent)
  elif kind in ('komodo','frog','salamander'):reptile(b,kind,base,accent)
  elif kind in ('python','cobra'):snake(b,kind,base,accent)
  elif kind in ('hedgehog','porcupine','mole','squirrel','rat'):rodent(b,kind,base,accent)
  elif kind=='bat':bat(b,base,accent)
  else:micro(b,kind,base,accent)
  ob=b.finish(id,name,tier);groups[id][tier]=ob
  if tier in ('R1','R2'):
   target=490 if tier=='R1' else 185;old=len(ob.data.polygons)
   if old>target:
    bpy.context.view_layer.objects.active=ob;mod=ob.modifiers.new('Measured far animal mesh budget','DECIMATE');mod.ratio=target/old*.995;bpy.ops.object.modifier_apply(modifier=mod.name)
  if tier=='R0':rigs[id]=rig(id,ob,b,kind,S)
 rows.append({'id':id,'name':name,'kind':kind,'size_scale_m':S,'triangles':{t:len(o.data.polygons) for t,o in groups[id].items()},'bones':5,'clip':'Simple fin/wing/tail articulation only, no full locomotion or gameplay'})
for id,name,kind,S,_,_ in specs:
 for aid,g in groups.items():
  for tier,o in g.items():o.hide_render=not(aid==id and tier=='R0')
 target=Vector((0,0,.32*S if kind=='cobra' else .22*S))
 loc=(1.8*S,-2.6*S,2.7*S) if kind in ('terrapin','tortoise','pangolin') else (1.8*S,-3.0*S,1.8*S)
 cam.location=loc;cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.clip_start=max(.000001,S*.001);cam.data.clip_end=max(1,S*100);cam.data.ortho_scale=1.65*S if kind!='sail' else 1.85*S
 for lamp,loc,energy,size in [(key,(1*S,-2*S,3*S),95*S*S,1.8*S),(rim,(-1*S,1.5*S,2*S),75*S*S,1.5*S)]:
  lamp.location=loc;lamp.data.energy=energy;lamp.data.size=size;lamp.rotation_euler=(target-lamp.location).to_track_quat('-Z','Y').to_euler()
 scene.render.filepath=os.path.join(OUT,id+'_R0.png');bpy.ops.render.render(write_still=True)
 scene.render.resolution_x=128;scene.render.resolution_y=128;scene.render.filepath=os.path.join(OUT,id+'_icon.png');bpy.ops.render.render(write_still=True);scene.render.resolution_x=420;scene.render.resolution_y=420
for g in groups.values():
 for tier,o in g.items():o.hide_render=False;o.hide_set(tier!='R0')
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'Wildlife_Terrestrial_037_001.blend'),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for id,g in groups.items():
 for tier,o in g.items():
  if tier!='MASTER':o.hide_set(False);o.select_set(True)
 rigs[id].select_set(True)
l.new(tx.outputs['Color'],pbs.inputs['Base Color'])
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,'Wildlife_Terrestrial_037_001.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE',export_animations=True,export_animation_mode='NLA_TRACKS')
json.dump({'primary_count':len(rows),'blender':bpy.app.version_string,'assets':rows},open(os.path.join(OUT,'manifest.json'),'w'),indent=2)
