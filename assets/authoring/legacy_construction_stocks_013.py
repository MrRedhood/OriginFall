import bpy, json, os, math, random, hashlib
from math import sin,cos,pi,sqrt
from mathutils import Vector,Quaternion
from pathlib import Path
D=Path(__file__).parent; rows=json.loads((D/'queue.json').read_text())
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
mat=bpy.data.materials.new("OriginFall rock and crystal | baked palette");mat.use_nodes=True
p=mat.node_tree.nodes.get('Principled BSDF');n=mat.node_tree.nodes.new('ShaderNodeVertexColor');n.layer_name='Palette';mat.node_tree.links.new(n.outputs['Color'],p.inputs['Base Color']);p.inputs['Roughness'].default_value=.72;mat.diffuse_color=(.35,.28,.20,1)
def col(c,j):
 return tuple(max(0,min(1,x*j)) for x in c)+(1,)
class Mesh:
 def __init__(self,seed,detail):
  self.v=[];self.f=[];self.c=[];self.r=random.Random(seed);self.d=detail;self.seed=seed
 def point(self,p,c):
  self.v.append(tuple(p));self.c.append(col(c,self.r.uniform(.76,1.18)));return len(self.v)-1
 def face(self,*v):
  if len(v)==4:self.f.extend(((v[0],v[1],v[2]),(v[0],v[2],v[3])))
  else:self.f.append(v)
 def boulder(self,center,scale,c,seed=0,bands=None,theta=0,flat=.65,shape='rough'):
  x,y,z=center; sx,sy,sz=scale;N=[6,8,12,20][self.d];R=[2,3,5,8][self.d];rs=random.Random(seed+777)
  a0=rs.uniform(0,2*pi);rings=[]
  bot=self.point((x,y,z-sz),bands(0,0) if bands else c)
  for j in range(1,R+1):
   t=pi*j/(R+1)
   ring=[]
   for i in range(N):
    a=2*pi*i/N+a0
    wav=1+.12*sin(a*3+seed)+.09*cos(a*5+1.8*t+seed)+.055*sin(j*2+i*1.3)
    rr=sin(t)**flat*wav
    xx=sx*rr*cos(a); yy=sy*rr*sin(a)
    zz=-sz*cos(t)+sz*.065*sin(a*2+seed)*sin(t)
    cc=bands((zz/sz+1)/2,a) if bands else c
    ring.append(self.point((x+xx*cos(theta)-yy*sin(theta),y+xx*sin(theta)+yy*cos(theta),z+zz),cc))
   rings.append(ring)
  top=self.point((x+sx*.075*sin(seed),y+sy*.045*cos(seed),z+sz),bands(1,0) if bands else c)
  for i in range(N):
   ii=(i+1)%N
   self.face(bot,rings[0][ii],rings[0][i])
   for j in range(R-1):self.face(rings[j][i],rings[j][ii],rings[j+1][ii],rings[j+1][i])
   self.face(rings[-1][i],rings[-1][ii],top)
 def crystal(self,base,r,h,c,seed=0,tilt=(0,0),sides=6,flat=False):
  rgen=random.Random(seed+31);N=sides;phi=rgen.uniform(0,2*pi);x,y,z=base
  # local axis rotates away from vertical with a definite mineral-specific habit
  axis=Vector((tilt[0],tilt[1],1)).normalized();q=Vector((0,0,1)).rotation_difference(axis)
  def add(p,cc):return self.point(Vector(base)+q@Vector(p),cc)
  ring1=[];ring2=[]
  for i in range(N):
   a=phi+2*pi*i/N
   rr=r*(.91+rgen.random()*.17)
   ring1.append(add((rr*cos(a),rr*sin(a),0),c))
   ring2.append(add((rr*.82*cos(a),rr*.82*sin(a),h*(.80 if not flat else 1)),c))
  tip=add((0,0,h),tuple(min(1,k*1.25) for k in c)) if not flat else None
  basei=add((0,0,0),c)
  cap=add((0,0,h),c) if flat else tip
  for i in range(N):
   j=(i+1)%N
   self.face(basei,ring1[j],ring1[i]);self.face(ring1[i],ring1[j],ring2[j],ring2[i]);self.face(ring2[i],ring2[j],cap)
 def scatter(self,base,amount,rx,ry,scale,c,seed):
  rr=random.Random(seed)
  for i in range(amount):
   a=rr.random()*2*pi;rad=sqrt(rr.random())
   xx=rx*rad*cos(a);yy=ry*rad*sin(a);r=scale*rr.uniform(.55,1.05)
   self.boulder((base[0]+xx,base[1]+yy,base[2]+r*.5),(r,r*rr.uniform(.60,1.25),r*.50),c,seed+i,theta=a,flat=.85)
 def cluster(self,n,base,span,h,r,c,seed,sides=6,tilt=.45):
  rr=random.Random(seed)
  for i in range(n):
   a=rr.uniform(0,2*pi);rad=rr.random()**.6*span
   self.crystal((base[0]+rad*cos(a),base[1]+rad*sin(a),base[2]+rr.uniform(-.04,.09)),r*rr.uniform(.64,1.25),h*rr.uniform(.55,1.33),c,seed+i,(tilt*cos(a),tilt*sin(a)),sides)
 def shell(self,center,rx,ry,rz,c_in,c_out,seed):
  # Open specimen: hollow geode wall, upright stone rim and contrasting interior.
  N=[8,12,18,28][self.d];R=[2,3,5,7][self.d];cx,cy,cz=center;rr=random.Random(seed);rims=[]
  for outer in [True,False]:
   rs=[]
   for j in range(R):
    t=.12+(pi*.61-.12)*j/(R-1)
    ring=[]
    for i in range(N):
     a=2*pi*i/N;r=1+.075*sin(3*a+seed)+.04*cos(a*5+seed)
     # cavity faces camera (-Y), so rotate bowl to near vertical
     px=rx*sin(t)*cos(a)*r; pz=rz*sin(t)*sin(a)*r; py=ry*cos(t)
     if not outer: px*=.77;pz*=.77;py*=.82
     ring.append(self.point((cx+px,cy+py,cz+pz),c_out if outer else c_in))
    rs.append(ring)
   rims.append(rs)
  for k,rs in enumerate(rims):
   for j in range(R-1):
    for i in range(N):
     a,b,c,d=rs[j][i],rs[j][(i+1)%N],rs[j+1][(i+1)%N],rs[j+1][i]
     if k:self.face(a,d,c,b)
     else:self.face(a,b,c,d)
  for j in [0,R-1]:
   for i in range(N):
    self.face(rims[0][j][i],rims[0][j][(i+1)%N],rims[1][j][(i+1)%N],rims[1][j][i])
 def make(self,id,tier,name):
  mesh=bpy.data.meshes.new(id+'_'+tier+'_mesh');mesh.from_pydata(self.v,[],self.f);mesh.update()
  att=mesh.color_attributes.new('Palette','BYTE_COLOR','POINT')
  for a,c in zip(att.data,self.c):a.color=c
  mesh.color_attributes.active_color=att
  ob=bpy.data.objects.new(id+'_'+tier,mesh);bpy.context.collection.objects.link(ob);mesh.materials.append(mat)
  ob['originfall_asset_id']=id;ob['name']=name;ob['tier']=tier
  for poly in mesh.polygons:poly.use_smooth=False
  return ob
def box_rough(M,center,scale,c,seed=0,theta=0,power=.12):
 x,y,z=center;dx,dy,dz=scale;rr=random.Random(seed);v=[]
 for k in(-1,1):
  for j in(-1,1):
   for i in(-1,1):
    xx=i*dx*(1+rr.uniform(-power,power));yy=j*dy*(1+rr.uniform(-power,power));zz=k*dz*(1+rr.uniform(-power,power))
    v.append(M.point((x+xx*cos(theta)-yy*sin(theta),y+xx*sin(theta)+yy*cos(theta),z+zz),c))
 for f in((0,2,3,1),(4,5,7,6),(0,1,5,4),(2,6,7,3),(0,4,6,2),(1,3,7,5)):M.face(*(v[i]for i in f))
def plate(M,center,rx,ry,h,c,seed,N=None,theta=0,taper=.88,wave=.04):
 N=N or [5,6,8,12][M.d];rr=random.Random(seed);x,y,z=center;bot=[];top=[]
 for k in range(N):
  a=2*pi*k/N+theta;f=rr.uniform(.87,1.12);xx=rx*cos(a)*f;yy=ry*sin(a)*f
  bot.append(M.point((x+xx,y+yy,z-h*.5+wave*h*sin(k*2+seed)),c));top.append(M.point((x+xx*taper,y+yy*taper,z+h*.5+wave*h*cos(k*2+seed)),c))
 b=M.point((x,y,z-h*.5),c);t=M.point((x,y,z+h*.5),c)
 for i in range(N):
  k=(i+1)%N;M.face(b,bot[k],bot[i]);M.face(bot[i],bot[k],top[k],top[i]);M.face(t,top[i],top[k])
def gravel_heap(M,n,rx,ry,h,c,seed,grain=.12,roundness=.85):
 M.boulder((0,0,h*.42),(rx,ry,h*.55),c,seed,flat=.5)
 old=M.d;M.d=max(0,M.d-1)
 q=random.Random(seed)
 for k in range(n):
  a=k*2.399;rad=sqrt((k+.3)/n)*.91;xx=rx*rad*cos(a);yy=ry*rad*sin(a);zz=h*.43+h*.54*sqrt(max(0,1-rad*rad))
  s=grain*q.uniform(.64,1.22)
  M.boulder((xx,yy,zz),(s,s*q.uniform(.70,1.15),s*.58),c,seed*13+k,theta=a,flat=roundness)
 M.d=old
def pore(M,x,y,z,rad,dep,c,seed):
 # Small dark recessed faceted crater on visible rock relief. Art only; not a physical void specification.
 N=[5,6,8,12][M.d];outer=[];inner=[]
 for i in range(N):
  a=2*pi*i/N;rr=rad*(1+.12*sin(i*2+seed));outer.append(M.point((x+rr*cos(a),y+rr*sin(a),z),c));inner.append(M.point((x+rr*.55*cos(a),y+rr*.55*sin(a),z-dep),tuple(v*.32 for v in c)))
 p=M.point((x,y,z-dep),tuple(v*.25 for v in c))
 for i in range(N):k=(i+1)%N;M.face(outer[i],outer[k],inner[k],inner[i]);M.face(p,inner[i],inner[k])
def octa(M,base,r,h,c,seed=0,tilt=0):
 x,y,z=base;a0=tilt;ring=[M.point((x+r*cos(2*pi*i/4+a0),y+r*sin(2*pi*i/4+a0),z+h*.48),c)for i in range(4)];bot=M.point((x,y,z),c);top=M.point((x,y,z+h),c)
 for i in range(4):j=(i+1)%4;M.face(bot,ring[j],ring[i]);M.face(ring[i],ring[j],top)
def prism(M,center,rx,ry,h,c,seed=0,sides=6,theta=0,tilt=(0,0),point=.16):
 x,y,z=center;Q=Vector((0,0,1)).rotation_difference(Vector((tilt[0],tilt[1],1)).normalized());base=Vector(center);bot=[];top=[]
 for i in range(sides):
  a=theta+2*pi*i/sides;bot.append(M.point(base+Q@Vector((rx*cos(a),ry*sin(a),0)),c));top.append(M.point(base+Q@Vector((rx*.89*cos(a),ry*.89*sin(a),h*(1-point))),c))
 t=M.point(base+Q@Vector((0,0,h)),tuple(min(1,k*1.12)for k in c));b=M.point(base,c)
 for i in range(sides):j=(i+1)%sides;M.face(b,bot[j],bot[i]);M.face(bot[i],bot[j],top[j],top[i]);M.face(top[i],top[j],t)
def rod(M,A,B,r,c,seed=0,N=None):
 A=Vector(A);B=Vector(B);axis=(B-A).normalized();Q=Vector((0,0,1)).rotation_difference(axis);N=N or [4,5,6,10][M.d];rs=[]
 for p in(A,B):rs.append([M.point(p+Q@Vector((r*cos(2*pi*i/N),r*sin(2*pi*i/N),0)),c)for i in range(N)])
 b=M.point(A,c);t=M.point(B,c)
 for i in range(N):j=(i+1)%N;M.face(b,rs[0][j],rs[0][i]);M.face(rs[0][i],rs[0][j],rs[1][j],rs[1][i]);M.face(t,rs[1][i],rs[1][j])
def metallic_branch(M,base,scale,c,seed,n):
 q=random.Random(seed);x,y,z=base
 P=Vector((x,y,z));E=Vector((x+.15*scale,y+.08*scale,z+scale))
 rod(M,P,E,.048*scale,c,seed)
 for k in range(n):
  a=k*2.399;h=(k+.4)/n;A=P.lerp(E,h);B=A+Vector((.38*scale*cos(a),.38*scale*sin(a),.23*scale));rod(M,A,B,.034*scale,c,k)
  if M.d>=1:
   C=B+Vector((.22*scale*cos(a+.6),.22*scale*sin(a+.6),.16*scale));rod(M,B,C,.022*scale,c,k+99)
STEM='Legacy_Construction_Stocks_013'
def pipe(M,center,r,length,c,seed=0,w=.045,N=None):
 N=N or [6,8,12,18][M.d];x,y,z=center;rs=[]
 for side in(-1,1):
  for outer in(1,.78):
   rs.append([M.point((x+side*length/2,y+outer*r*cos(i*2*pi/N),z+outer*r*sin(i*2*pi/N)),c)for i in range(N)])
 for i in range(N):
  k=(i+1)%N;M.face(rs[0][i],rs[0][k],rs[2][k],rs[2][i]);M.face(rs[1][i],rs[3][i],rs[3][k],rs[1][k]);M.face(rs[0][i],rs[1][i],rs[1][k],rs[0][k]);M.face(rs[2][i],rs[2][k],rs[3][k],rs[3][i])
def trapezoid(M,center,scale,c,seed=0,theta=0):
 x,y,z=center;dx,dy,dz=scale;v=[]
 for k,s in((-1,1),(1,.74)):
  for yy in(-1,1):
   for xx in(-1,1):
    a=dx*xx*s;b=dy*yy*s;v.append(M.point((x+a*cos(theta)-b*sin(theta),y+a*sin(theta)+b*cos(theta),z+k*dz),c))
 for f in((0,2,3,1),(4,5,7,6),(0,1,5,4),(2,6,7,3),(0,4,6,2),(1,3,7,5)):M.face(*(v[i]for i in f))
def tile(M,x,y,z,w,l,c):
 N=[4,6,9,14][M.d];rs=[]
 for end in(-1,1):
  for h in(0,.02):
   ring=[]
   for j in range(N):
    t=j/(N-1)*2-1;ring.append(M.point((x+t*w,y+end*l,z+.065*(1-t*t)+h),c))
   rs.append(ring)
 for j in range(N-1):
  k=j+1;M.face(rs[0][j],rs[2][j],rs[2][k],rs[0][k]);M.face(rs[1][j],rs[1][k],rs[3][k],rs[3][j]);M.face(rs[0][j],rs[0][k],rs[1][k],rs[1][j]);M.face(rs[2][j],rs[3][j],rs[3][k],rs[2][k])
 for j in(0,N-1):M.face(rs[0][j],rs[1][j],rs[3][j],rs[2][j])
def wood_beam(M,center,scale,c,seed=0,plank=False):
 box_rough(M,center,scale,c,seed,0,.025);x,y,z=center;dx,dy,dz=scale
 if M.d>=1:
  for k in range([0,2,4,6][M.d]):
   Y=y-dy*.8+1.6*dy*k/max(1,[0,2,4,6][M.d]-1);rod(M,(x-dx*.90,Y,z+dz+.003),(x+dx*.91,Y+.003*sin(k),z+dz+.004),.0025 if plank else .0045,tuple(v*.72 for v in c),seed+k,4)
def bag(M,x,y,z,w,l,h,c,seed):
 # Rounded stock bag with folded seam edge; generic closed container.
 M.boulder((x,y,z+h),(w,l,h),c,seed,flat=.22,theta=.04*sin(seed))
 if M.d>=1:rod(M,(x-w*.74,y-l*.89,z+h),(x+w*.74,y-l*.89,z+h),.009,tuple(v*.66 for v in c),seed,4)
def build(i,d):
 M=Mesh(16500+i*67,d);q=M.r
 if i==0:
  for k in range([3,5,8,12][d]):
   x=(k%3-1)*.27;y=((k//3)%2-.5)*.23;z=.06+(k//6)*.13
   box_rough(M,(x,y,z),(.13,.10,.058),(.22,.15,.085),31+k,.07*sin(k),.12)
   if d>=1:rod(M,(x-.10,y-.02,z+.058),(x+.09,y+.06,z+.064),.005,(.39,.27,.14),k,4)
 elif i==1:
  for k in range([2,4,6,10][d]):
   a=k*2.399;r=.39*sqrt(k/6);M.boulder((r*cos(a),r*.75*sin(a),.16),(.25,.18,.16),(.30,.17,.10),64+k,bands=lambda t,A:(.45,.27,.14)if int(t*8+2*sin(A))%3==0 else (.25,.16,.10),theta=a,flat=.40)
 elif i==2:
  for k in range([3,5,9,14][d]):
   a=k*2.4;r=.48*sqrt(k/9);s=.14+.055*sin(k);plate(M,(r*cos(a),r*.78*sin(a),.06+s*.38),s*1.14,s*.83,s*.48,(.075,.082,.09),64+k,N=5,theta=a,taper=.77,wave=.22)
 elif i==3:
  for k in range([3,5,8,12][d]):
   x=(k%3-1)*.25;y=((k//3)%2-.5)*.24;z=.065+(k//6)*.13;trapezoid(M,(x,y,z),(.118,.11,.055),(.66,.31,.125),k,.045*sin(k))
 elif i==4:
  for k in range([3,6,10,16][d]):
   y=(k%5-2)*.055;z=.025+k//5*.055;box_rough(M,(.03*sin(k),y,z),(.49,.025,.024),(.25,.26,.26),k,.012*sin(k),.11)
  for x in(-.27,.27):box_rough(M,(x,0,.086),(.022,.15,.085),(.37,.27,.15),48,0,.02)
 elif i==5:
  gravel_heap(M,[5,12,24,45][d],.52,.41,.25,(.45,.52,.53),72,.078,.62)
  for k in range([1,2,4,8][d]):pore(M,.18*cos(k*2.4),.15*sin(k*2.4),.24,.04,.018,(.45,.50,.52),k)
 elif i==6:
  for k in range([5,9,15,24][d]):
   x=(k%4-1.5)*.22;y=((k//4)%2-.5)*.125;z=.042+k//8*.086
   box_rough(M,(x,y,z),(.105,.057,.042),(.56,.23,.13),k,.02*sin(k),.032)
 elif i==7:
  for k in range([3,5,8,13][d]):
   x=(k%3-1)*.34;y=((k//3)%2-.5)*.40;z=.025+k//6*.08
   tile(M,x,y,z,.16,.20,(.59,.29,.15))
 elif i==8:
  for k in range([2,3,5,8][d]):
   y=(k%3-1)*.27;z=.12+k//3*.24;pipe(M,(0,y,z),.12,.62,(.55,.28,.15),k)
   if d>=1:pipe(M,(.266,y,z),.137,.12,(.59,.30,.17),k,N=[6,8,12,18][d])
 elif i==9:
  for k in range([3,5,8,12][d]):
   x=(k%3-1)*.31;y=((k//3)%2-.5)*.24;z=.09+k//6*.18;box_rough(M,(x,y,z),(.145,.115,.083),(.60,.58,.47),k,.025*sin(k),.055)
 elif i==10:
  for k in range([3,5,8,12][d]):
   box_rough(M,(.012*sin(k),.014*cos(k),.025+k*.041),(.48,.31,.020),(.69,.66,.58),k,.012*sin(k),.012)
   if d>=1:
    for j in range(2 if d>=2 else 1):rod(M,(-.42,-.20+j*.28,.046+k*.041),(.42,.13+j*.07,.047+k*.041),.003,(.43,.44,.41),k,4)
 elif i==11:
  # Independent stacked flat window glass stock. Opaque light tinted art, not transparency requirement.
  for k in range([2,3,5,8][d]):
   x=-.18+k*.065;z=.29+(.015*(k%2));box_rough(M,(x,0,z),(.017,.42,.28),(.28,.53,.56),k,0,.006)
   if d>=1:
    for y in(-.43,.43):box_rough(M,(x,y,z),(.026,.012,.29),(.36,.28,.18),k,0,.005)
    for zz in(.02,.57):box_rough(M,(x,0,zz),(.026,.43,.012),(.36,.28,.18),k,0,.005)
  box_rough(M,(.02,0,.016),(.24,.49,.016),(.38,.25,.12),1,0,.015)
 elif i==12:
  for k in range([4,7,11,16][d]):
   y=(k%4-1.5)*.13;z=.025+k//4*.050;wood_beam(M,(0,y,z),(.62,.062,.023),(.48,.32,.16),k,True)
 elif i==13:
  for k in range([2,4,6,9][d]):
   y=(k%3-1)*.22;z=.102+k//3*.203;wood_beam(M,(.02*sin(k),y,z),(.68,.101,.10),(.40,.25,.12),k)
 elif i==14:
  for k in range([3,5,8,12][d]):
   x=(k%3-1)*.27;y=((k//3)%2-.5)*.20;z=(k//6)*.10;bag(M,x,y,z,.137,.105,.047,(.62,.56,.43),k)
 elif i==15:
  # Closed visual tub perimeter with wet aggregate surface; no mixing instructions.
  box_rough(M,(0,0,.04),(.42,.32,.04),(.25,.28,.29),9,0,.02)
  for x in(-.42,.42):box_rough(M,(x,0,.13),(.028,.32,.11),(.33,.35,.34),7,0,.02)
  for y in(-.32,.32):box_rough(M,(0,y,.13),(.42,.028,.11),(.33,.35,.34),8,0,.02)
  M.boulder((0,0,.12),(.391,.295,.105),(.39,.40,.38),2,flat=.30)
  for k in range([4,8,15,24][d]):
   a=k*2.399;r=.32*sqrt(k/15);M.boulder((r*cos(a),r*.75*sin(a),.205),(.035,.026,.019),(.28,.29,.26),k+40,flat=.55)
 elif i==16:
  # Stock generic precast exterior beam, no engineering structural dimensions or internals.
  for k in range([2,3,5,8][d]):
   y=(k%3-1)*.19;z=.075+k//3*.15;box_rough(M,(0,y,z),(.66,.085,.074),(.52,.53,.50),k,0,.01)
  if d>=2:
   for y in(-.20,0,.20):box_rough(M,(0,y,.16),(.71,.015,.015),(.40,.39,.35),2)
 elif i==17:
  for k in range([3,6,11,18][d]):
   y=(k%5-2)*.045;z=.018+k//5*.045;rod(M,(-.65,y,z),(.65,y+.005*sin(k),z),.017,(.25,.27,.28),k,6 if d>=1 else 4)
   if d>=2 and k%3==0:
    for j in range(5):rod(M,(-.55+j*.23,y-.017,z+.015),(-.52+j*.23,y+.016,z+.016),.0032,(.38,.32,.26),j,4)
  for x in(-.37,.37):box_rough(M,(x,0,.082),(.022,.12,.085),(.23,.17,.10),6,0,.014)
 elif i==18:
  # Distinct stock I-section silhouette only; no structural sizing/performance.
  for k in range([2,3,5,8][d]):
   y=(k%3-1)*.22;z=.105+k//3*.22
   box_rough(M,(0,y,z-.085),(.65,.105,.020),(.25,.28,.29),k,0,.008);box_rough(M,(0,y,z+.085),(.65,.105,.020),(.25,.28,.29),k+40,0,.008);box_rough(M,(0,y,z),(.64,.021,.083),(.22,.24,.25),k+80,0,.008)
 elif i==19:gravel_heap(M,[5,10,22,42][d],.63,.49,.31,(.13,.15,.15),38,.079,.49)
 elif i==20:
  for k in range([3,5,8,14][d]):
   z=.018+k*.026;box_rough(M,(.012*sin(k),.013*cos(k),z),(.53,.34,.013),(.59,.43,.23),k,.009*sin(k),.009)
   if d>=1:box_rough(M,(0,-.342,z),(.52,.003,.003),(.36,.26,.13),k,0,.009)
 elif i==21:
  for k in range([2,3,5,8][d]):
   y=(k%2-.5)*.31;z=.057+k//2*.115;M.boulder((0,y,z),(.52,.155,.064),(.61,.57,.39),k+57,flat=.19)
   if d>=1:
    for j in range(3 if d>=2 else 1):rod(M,(-.39,y-.09+j*.08,z+.063),(.39,y-.05+j*.08,z+.064),.003,(.69,.63,.43),k+j,4)
  if d>=1:
   for x in(-.28,.28):box_rough(M,(x,0,.20),(.020,.30,.009),(.42,.34,.20),k,0,.008)
 return M
groups={};metadata=[]
for row in rows:
 id=row['id'];g=[]
 for d,tier in [(3,'MASTER'),(2,'R0'),(1,'R1'),(0,'R2')]:
  ob=build(row['number'],d).make(id,tier,row['name'])
  if row['old_id'] in ('river_pebble','river_gravel','river_sand','alluvial_clay','peat','pumice','scoria','opal','turquoise','jadeite'):
   for poly in ob.data.polygons:poly.use_smooth=True
  g.append(ob)
 groups[id]=g;metadata.append({**row,'lod_triangles':{o['tier']:len(o.data.polygons) for o in g},'material_count':1,'placement':'Independently addressable art stock or outdoor terrain; collision, exact resource quantity, functional integration and physical Android FPS not verified.'})
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='VERTEX';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.world.color=(.04,.04,.04);scene.render.film_transparent=True;scene.render.resolution_x=360;scene.render.resolution_y=360;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG'
bpy.ops.object.camera_add(location=(3,-5,3));cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
for id,obs in groups.items():
 for a,oo in groups.items():
  for ob in oo:ob.hide_render=not(a==id and ob['tier']=='R0')
 vs=[v.co for v in obs[1].data.vertices];mi=Vector(tuple(min(v[k]for v in vs)for k in range(3)));ma=Vector(tuple(max(v[k]for v in vs)for k in range(3)));cen=(mi+ma)/2
 cam.location=cen+Vector((3,-5,3.5));cam.rotation_euler=(cen-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=max(ma-mi)*1.48
 scene.render.filepath=str(D/(id+'.png'));bpy.ops.render.render(write_still=True)
for obs in groups.values():
 for ob in obs:ob.hide_render=False;ob.hide_set(ob['tier']!='R0')
bpy.ops.wm.save_as_mainfile(filepath=str(D/(STEM+'.blend')),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for ob in obs:
  if ob['tier']!='MASTER':ob.hide_set(False);ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(D/(STEM+'.glb')),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
(D/'manifest.json').write_text(json.dumps({'asset_count':len(metadata),'assets':metadata,'shared_material':'vertex palette; no runtime textures','blender':bpy.app.version_string},indent=2))
