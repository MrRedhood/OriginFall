import bpy,math,random,json,os,hashlib
from mathutils import Vector
from math import pi,sin,cos,sqrt
OUT=os.path.dirname(os.path.abspath(__file__))
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
# sRGB-ish aesthetically grounded tones stored as linear vertex palette.
PAL={
'grass':(.31,.25,.09),'grasslight':(.51,.43,.21),'bark':(.20,.12,.065),'rawhide':(.38,.23,.12),'tan':(.37,.18,.075),
'leather':(.18,.072,.029),'black':(.037,.031,.027),'rubber':(.045,.055,.048),'gum':(.21,.13,.06),'wood':(.35,.21,.095),
'fur':(.51,.42,.28),'sheep':(.76,.67,.48),'mud':(.24,.14,.065),'metal':(.38,.40,.39),'cream':(.71,.66,.49),
'canvas':(.33,.32,.23),'olive':(.13,.19,.075),'red':(.39,.075,.042),'navy':(.053,.11,.18),'white':(.75,.78,.73),
'orange':(.73,.23,.03),'green':(.05,.15,.08),'gold':(.63,.37,.07),'silver':(.54,.59,.64),'aether':(.13,.43,.49),
'shade':(.07,.045,.03),'stitch':(.63,.52,.31),'gray':(.21,.23,.23),'sand':(.47,.36,.21),'silk':(.24,.08,.12),
'violet':(.16,.11,.23),'linen':(.52,.47,.34)}
mat=bpy.data.materials.new('OriginFall shared footwear vertex material');mat.use_nodes=True
node=mat.node_tree.nodes.new('ShaderNodeVertexColor');node.layer_name='Tint'
p=mat.node_tree.nodes.get('Principled BSDF');mat.node_tree.links.new(node.outputs['Color'],p.inputs['Base Color']);p.inputs['Roughness'].default_value=.83
def shade(c,k=1):return tuple(min(1,max(0,v*k)) for v in (PAL[c] if isinstance(c,str) else c))+(1,)
class Mesh:
 def __init__(self):self.v=[];self.c=[];self.f=[]
 def vtx(self,p,col,k=1):
  self.v.append(tuple(p));self.c.append(shade(col,k));return len(self.v)-1
 def tri(self,a,b,c):self.f.append((a,b,c))
 def quad(self,a,b,c,d):self.tri(a,b,c);self.tri(a,c,d)
 def ring(self,pts,col,rough=.045):
  return [self.vtx(p,col,1+rough*cos(i*2.8)) for i,p in enumerate(pts)]
 def bridge(self,A,B,reverse=False):
  for i in range(len(A)):
   j=(i+1)%len(A)
   if reverse:self.quad(A[j],A[i],B[i],B[j])
   else:self.quad(A[i],A[j],B[j],B[i])
 def cap(self,R,pt,col,reverse=False):
  c=self.vtx(pt,col)
  for i in range(len(R)):
   j=(i+1)%len(R);self.tri(R[j],R[i],c) if reverse else self.tri(R[i],R[j],c)
 def tube(self,pts,r,col,sides=6,flat=1):
  # Parallel framed circular sections; constant consistent material.
  rings=[]
  for i,p in enumerate(pts):
   D=Vector(pts[min(i+1,len(pts)-1)])-Vector(pts[max(i-1,0)])
   if D.length<1e-8:continue
   D.normalize();X=D.cross(Vector((0,0,1)))
   if X.length<.01:X=D.cross(Vector((0,1,0)))
   X.normalize();Y=D.cross(X)
   rings.append(self.ring([Vector(p)+r*(cos(2*pi*j/sides)*X+flat*sin(2*pi*j/sides)*Y) for j in range(sides)],col,0))
  for a,b in zip(rings,rings[1:]):self.bridge(a,b)
  if len(rings)>1:self.cap(rings[0],pts[0],col,True);self.cap(rings[-1],pts[-1],col)
 def box(self,center,sc,col):
  x,y,z=center;a,b,c=sc;vs=[(x+sx*a/2,y+sy*b/2,z+sz*c/2) for sx,sy,sz in [(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]]
  R=self.ring(vs,col,.03)
  for A,B,C,D in [(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]:self.quad(R[A],R[B],R[C],R[D])
 def ell(self,center,radii,col,n=12,l=5):
  rs=[];x,y,z=center;a,b,c=radii
  for k in range(1,l):
   t=pi*k/l
   rs.append(self.ring([(x+a*sin(t)*cos(2*pi*i/n),y+b*sin(t)*sin(2*pi*i/n),z+c*cos(t)) for i in range(n)],col,.035))
  for A,B in zip(rs,rs[1:]):self.bridge(A,B,True)
  self.cap(rs[0],(x,y,z+c),col);self.cap(rs[-1],(x,y,z-c),col,True)
 def create(self,name,mirror=False,offset=0):
  if mirror:self.v=[(-x+offset,y,z) for x,y,z in self.v];self.f=[(a,c,b) for a,b,c in self.f]
  else:self.v=[(x+offset,y,z) for x,y,z in self.v]
  me=bpy.data.meshes.new(name+'_mesh');me.from_pydata(self.v,[],self.f);me.update()
  attr=me.color_attributes.new(name='Tint',type='BYTE_COLOR',domain='POINT')
  for a,c in zip(attr.data,self.c):a.color=c
  me.color_attributes.active_color=attr
  ob=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(ob);ob.data.materials.append(mat)
  for p in me.polygons:p.use_smooth=True
  return ob
def shape(theta,L,W,toe=1,heel=1,last=0):
 # Heel -Y; toe +Y. Wide ball, narrower midfoot/heel, flattened toe for work shoes.
 s=sin(theta);y=s*L/2
 w=(.82+.21*math.exp(-((s-.48)/.38)**2)-.15*math.exp(-((s+.12)/.3)**2)-.17*math.exp(-((s+.72)/.3)**2))
 w*=toe if s>.25 else heel if s<-.5 else 1
 c=cos(theta); x=(1 if c>=0 else -1)*abs(c)**.79*W/2*w+last*.008*s
 return x,y
def shoe(spec,detail):
 L,W,sole,upper,height,C,S,closure,features=spec
 n=[36,16,10,8][detail]; sides=[8,4,3,3][detail]
 m=Mesh();sh=[shape(2*pi*j/n,L,W,features.get('toe',1),features.get('heel',1),.2) for j in range(n)]
 heel=features.get('raised_heel',0)
 def outline(z,scale=1):
  return [(x*scale,y*scale,z+heel*max(0,-y/L)**2) for x,y in sh]
 rs=[m.ring(outline(0,.99),S),m.ring(outline(sole*.35,1.03),S),m.ring(outline(sole*.83,1.025),features.get('midsole',S)),m.ring(outline(sole,1),features.get('midsole',S))]
 if detail>=2:rs=[rs[0],rs[-1]]
 for a,b in zip(rs,rs[1:]):m.bridge(a,b)
 m.cap(rs[0],(0,0,0),S,True)
 # Thick seam around the sole and deliberate tread blocks, removed at far LOD.
 if detail==0 and features.get('tread',False):
  num=features.get('tread_n',6)
  for i in range(num):
   y=-L*.32+i*L*.64/max(1,num-1)
   for side in [-1,1]:
    m.box((side*W*.235,y,sole*.025), (W*.19,L*.075,sole*.18),S)
 if upper=='sandal' or upper=='wrap':
  m.cap(rs[-1],(0,0,sole),C)
  # Cross section strapping geometry with open toe; straps anchored visibly into sole.
  straps=features.get('straps',[(-.25,.45),(.24,.45)])
  for j,(yy,h) in enumerate(straps):
   y=yy*L; xx=W*.34 if abs(yy)>.20 else W*.42
   m.tube([(-xx,y,sole),( -xx*.65,y+L*.018,sole+h*W),(0,y+L*.035,sole+h*W*1.17),(xx*.65,y+L*.018,sole+h*W),(xx,y,sole)],W*features.get('band',.075),C,sides,features.get('flat',.48))
  if features.get('thong'):
   m.tube([(0,L*.36,sole),(-W*.18,L*.22,sole+W*.52),(-W*.44,L*.07,sole)],W*.06,C,sides,.60)
   m.tube([(0,L*.36,sole),(W*.18,L*.22,sole+W*.52),(W*.44,L*.07,sole)],W*.06,C,sides,.60)
  if features.get('ankle'):
   m.tube([(-W*.42,-L*.30,sole),(-W*.33,-L*.42,sole+W*.40),(0,-L*.46,sole+W*.46),(W*.33,-L*.42,sole+W*.40),(W*.42,-L*.30,sole)],W*.055,C,sides,.55)
  if features.get('woven') and detail==0:
   for i in range(7):
    y=-L*.32+i*L*.105
    m.tube([(-W*.42,y,sole+.002),(0,y,sole+.005),(W*.42,y,sole+.002)],W*.019,features.get('highlight','grasslight'),5,.7)
  if features.get('wrap') and detail<2:
   m.tube([(-W*.34,-L*.29,sole+W*.30),(W*.04,0,sole+W*.64),(W*.38,L*.22,sole)],W*.08,features.get('highlight','cream'),sides,.5)
  return m
 # Shoe body: profile elevation rings transitioning from sole to broad instep, then open ankle shaft.
 # Ring near toe lower than rear; boots' ankle collar is planar and open.
 r0=[];r1=[];r2=[];coll=[];inn=[]
 opening=features.get('opening',.25 if upper=='boot' else .34);shaft_y=-L*.24
 cw=W*.42*features.get('shaftwidth',1);cl=L*opening
 for j,(x,y) in enumerate(sh):
  t=2*pi*j/n;s=sin(t)
  z1=sole+max(.015,height*.12)+W*(.20+.10*max(0,-s))
  y1=y*(.94 if s>0 else .98)
  r0.append((x*.95,y,sole+.002))
  r1.append((x*.94,y1,z1))
  z2=sole+max(.019,height*.15)+W*(.28+.30*max(0,-s))
  # Instep is pulled back from toe, but toe keeps closed raised vamp.
  r2.append((x*.74,y*(.70 if s>0 else .91)-L*.014,z2))
  zc=sole+height+W*.10*max(0,-s) if upper in ('boot','clog','shoe','sock') else sole+height
  if upper=='clog':zc=sole+height*.72+W*.18*max(0,s)
  coll.append((cw*cos(t),shaft_y+cl*sin(t),zc))
  inn.append((cw*.76*cos(t),shaft_y+cl*.78*sin(t),zc-.004))
 R=[m.ring(r0,C),m.ring(r1,C),m.ring(r2,C),m.ring(coll,features.get('collar',C)),m.ring(inn,features.get('lining','shade'))]
 if detail>=2:R=[R[j] for j in (0,2,3,4)]
 if detail>=3:R=[R[j] for j in (0,2,3)]
 for a,b in zip(R,R[1:]):m.bridge(a,b)
 # Interior is short opaque cavity visual; no hidden manufactured design.
 bottom=[(x*.78,y, max(sole+.016,z-height*.45)) for x,y,z in inn]
 if detail<2:
  B=m.ring(bottom,features.get('lining','shade'));m.bridge(R[-1],B);m.cap(B,(0,shaft_y,max(sole+.012,sole+height*.50)),features.get('lining','shade'),True)
 else:m.cap(R[-1],(0,shaft_y,sole+height*.60),features.get('lining','shade'),True)
 # Pull loop and shaft edges, heel welt, rounded toe reinforcement and segmented side panels.
 if features.get('toe_cap') and detail<2:
  tpoints=[(-W*.43,L*.17,sole+W*.28),(-W*.36,L*.33,sole+W*.39),(0,L*.46,sole+W*.37),(W*.36,L*.33,sole+W*.39),(W*.43,L*.17,sole+W*.28)]
  m.tube(tpoints,W*.045,features.get('toe_cap'),sides,.8)
 if detail<2 and features.get('panel'):
  for side in [-1,1]:
   x=side*W*.395
   m.tube([(x,L*.11,sole+W*.30),(x,-L*.12,sole+W*.39),(x*.84,-L*.32,sole+height*.70)],W*.035,features['panel'],sides,.7)
 if detail<2 and features.get('pull'):
  m.tube([(0,-L*.42,sole+height*.89),(0,-L*.47,sole+height*1.10),(0,-L*.39,sole+height*1.14),(0,-L*.35,sole+height*.95)],W*.038,features.get('pull'),sides,.85)
 # Project visible decoration onto actual upper mesh surface so hardware does not sink or float.
 def topz(x,y):
  best=sole
  for ia,ib,ic in m.f:
   A=m.v[ia];B=m.v[ib];C=m.v[ic]
   den=(B[1]-C[1])*(A[0]-C[0])+(C[0]-B[0])*(A[1]-C[1])
   if abs(den)<1e-10:continue
   u=((B[1]-C[1])*(x-C[0])+(C[0]-B[0])*(y-C[1]))/den
   v=((C[1]-A[1])*(x-C[0])+(A[0]-C[0])*(y-C[1]))/den
   if u>=-1e-5 and v>=-1e-5 and u+v<=1.00001:best=max(best,u*A[2]+v*B[2]+(1-u-v)*C[2])
  return best
 if closure=='laces' and detail<3:
  count=features.get('lace_n',5) if detail==0 else min(3,features.get('lace_n',5))
  c=count if detail<2 else 2
  # Keep decoration across closed vamp ahead of mouth rim.
  frontrim=shaft_y+cl
  yend=max(-L*.05,frontrim+L*.014)
  for i in range(c):
   y=L*.24+(yend-L*.24)*i/max(1,c-1);x=W*.19; dy=min(L*.043,max(.005,(L*.24-yend)*.28))
   points1=[(-x,y),(0,y-dy*.48),(x,y-dy)]
   points2=[(x,y),(0,y-dy*.48),(-x,y-dy)]
   m.tube([(a,b,topz(a,b)+W*.018) for a,b in points1],W*.019,features.get('lace','stitch'),sides,.86)
   m.tube([(a,b,topz(a,b)+W*.021) for a,b in points2],W*.017,features.get('lace','stitch'),sides,.86)
 elif closure in ('strap','buckle','velcro','wrap') and detail<2:
  for k in range(features.get('strap_count',1)):
   if upper=='boot' and height>.12:
    # Shaft band segment on the front, exterior sculptural strip only.
    z=sole+height*(.58+k*.14);ratio=(z-sole)/height
    Y=shaft_y+cl*(1.10+(.12*(1-ratio))); X=cw*1.02
    arc=[(-X,Y-cl*.5,z),(-X*.68,Y-cl*.13,z),(0,Y,z),(X*.68,Y-cl*.13,z),(X,Y-cl*.5,z)]
    m.tube(arc,W*.06,features.get('strap_color','tan' if C=='leather' else C),sides,.55)
    if closure=='buckle':m.box((X*.58,Y-cl*.10,z),(W*.18,.009,W*.20),'metal')
   else:
    y=shaft_y+cl+L*.04+L*.10*k;xs=[-W*.34,-W*.19,0,W*.19,W*.34]
    m.tube([(x,y,topz(x,y)+W*.025) for x in xs],W*.055,features.get('strap_color',C),sides,.65)
    if closure=='buckle':m.box((W*.19,y,topz(W*.19,y)+.006),(W*.18,W*.24,.008),'metal')
 if features.get('fur') and detail<2:
  # Irregular plush edge represented by rounded cuff segments rather than toy-like acorn tufts.
  A=m.ring([(x*1.07,shaft_y+(y-shaft_y)*1.08,z-W*.017) for x,y,z in coll],features['fur']);B=m.ring([(x*1.03,shaft_y+(y-shaft_y)*1.04,z+W*.022) for x,y,z in coll],features['fur']);m.bridge(A,B)
 if features.get('embroidery') and detail<2:
  for j in range(7):
   y=L*(.10+j*.038);z=sole+W*.48
   m.ell((0,y,z),(.004,.006,.003),'gold',6,4)
   for side in [-1,1]:m.tube([(side*.003,y,z),(side*W*.18,y+.013,z-.005)],W*.012,'gold',sides)
 if features.get('cleats') and detail<2:
  for y in [-.33,-.11,.22,.37]:
   for side in [-1,1]:m.ell((side*W*.28,L*y,0),(.009,.009,.012),S,sides+2,4)
 if features.get('vent') and detail==0:
  # Painted/raised dark vent marks, no physical ventilation assertion.
  for j in range(6):
   m.ell(((-1 if j%2 else 1)*W*.18,L*(.12+j*.041),sole+W*.39),(.005,.004,.002),'shade',6,4)
 if features.get('rib') and detail<2:
  for j in range(2 if detail==1 else 3):
   z=sole+height*(.48+j*.14)
   rr=[(cw*1.04*cos(2*pi*k/n),shaft_y+cl*1.04*sin(2*pi*k/n),z) for k in range(n)]
   # Segment exterior only near upper shaft, one closed path.
   A=m.ring(rr,features['rib']);B=m.ring([(x,y,zz+W*.026) for x,y,zz in rr],features['rib']);m.bridge(A,B)
 return m
