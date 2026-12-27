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
STEM='Legacy_Minerals_Gems_012'
def rhombic(M,base,r,c,theta):
 x,y,z=base;axes={};corners={}
 for k in range(3):
  for s in(-1,1):
   p=[0,0,0];p[k]=2*s;xx,yy,zz=p;axes[(k,s)]=M.point((x+r*(xx*cos(theta)-yy*sin(theta)),y+r*(xx*sin(theta)+yy*cos(theta)),z+r*zz),c)
 for a in(-1,1):
  for b in(-1,1):
   for s in(-1,1):corners[(a,b,s)]=M.point((x+r*(a*cos(theta)-b*sin(theta)),y+r*(a*sin(theta)+b*cos(theta)),z+r*s),c)
 for i,j in((0,1),(0,2),(1,2)):
  k=3-i-j
  for si in(-1,1):
   for sj in(-1,1):
    a=[0,0,0];a[i]=si;a[j]=sj;a[k]=1;b=a.copy();b[k]=-1
    M.face(axes[(i,si)],corners[tuple(a)],axes[(j,sj)],corners[tuple(b)])
def build(i,d):
 M=Mesh(14000+i*71,d)
 def host(c=(.36,.33,.28),s=.52):M.boulder((0,0,.18),(s,s*.72,.20),c,20+i*3,flat=.46)
 if i==0:
  host((.43,.39,.32),.64)
  M.crystal((.05,0,.32),.20,.83,(.78,.76,.69),48,(.08,.03),6)
  for k in range([2,3,6,9][d]):
   a=k*2.4;r=.45*sqrt(k/6);M.crystal((r*cos(a),r*.78*sin(a),.29),.13,.38+.16*sin(k),(.64,.65,.60),k,(.44*cos(a),.44*sin(a)),6)
 elif i==1:
  host((.48,.43,.35),.49)
  for k in range([2,4,6,10][d]):
   a=k*2.4;r=.36*sqrt(k/6);prism(M,(r*cos(a),r*.77*sin(a),.30),.18,.16,.27+.10*sin(k),(.73,.69,.52),k,4,a,(.50*cos(a),.35*sin(a)),.08)
 elif i==2:
  host((.35,.34,.31),.54)
  for k in range([2,4,6,9][d]):
   a=k*2.4;r=.36*sqrt(k/6);s=.19+.035*sin(k);box_rough(M,(r*cos(a),r*.75*sin(a),.30+s*.8),(s,s*.91,s*.88),[(.36,.53,.47),(.48,.40,.62),(.49,.59,.48)][k%3],43+k,a,.026)
 elif i==3:
  for k in range([2,4,6,10][d]):
   a=k*2.4;r=.40*sqrt(k/6);box_rough(M,(r*cos(a),r*.72*sin(a),.10+k*.014),(.24,.15,.10),(.61,.50,.42),54+k,a,.16)
 elif i==4:
  for k in range([4,6,10,17][d]):
   a=.29*k;plate(M,(.13*sin(k*.44),.09*cos(k*.40),.014+k*.019),.34,.20,.022,(.52,.43,.29),49+k,N=7,theta=a,taper=.98,wave=.04)
 elif i==5:
  # White salt crust supporting tiny cubic crystals and larger chipped chunks.
  M.boulder((0,0,.07),(.52,.43,.08),(.72,.68,.54),37,flat=.39)
  for k in range([3,5,9,14][d]):
   a=k*2.4;r=.44*sqrt(k/9);s=.08+.045*sin(k);box_rough(M,(r*cos(a),r*.76*sin(a),.08+s*.60),(s,s*.91,s*.74),(.83,.80,.64),k+31,a,.04)
 elif i==6:
  host((.38,.33,.21),.50)
  for k in range([3,5,8,11][d]):
   a=k*2.4;r=.36*sqrt(k/8);octa(M,(r*cos(a),r*.74*sin(a),.28),.16,.22+.08*sin(k),(.78,.66,.09),k,a+.2)
 elif i==7:
  # Graphite lamella with dark reflective sheet cleavage, attached rough fragments.
  for k in range([3,5,8,13][d]):
   a=.16*k;plate(M,(.078*sin(k),.045*cos(k),.04+k*.041),.32,.21,.049,(.14,.16,.17),44+k,N=7,theta=a,taper=.86,wave=.14)
  M.scatter((0,0,.02),[1,2,4,6][d],.44,.35,.09,(.16,.18,.19),47)
 elif i==8:
  host((.40,.35,.28),.47)
  for k in range([2,3,5,8][d]):
   a=k*2.4;r=.32*sqrt(k/5);rhombic(M,(r*cos(a),r*.7*sin(a),.34+.03*sin(k)),.082,(.48,.22,.18),a)
 elif i==9:
  # Loose rough diamond, octahedral crystal geometry with few companion fragments; no cut jewel variant.
  octa(M,(0,0,.015),.30,.56,(.72,.82,.83),38,.35)
  for k in range([1,2,3,5][d]):
   a=k*2.4;octa(M,(.37*cos(a),.37*sin(a),.015),.11,.17,(.64,.76,.78),k,a)
 elif i==10:
  host((.48,.43,.34),.48)
  prism(M,(0,0,.32),.24,.20,.38,(.53,.12,.18),2,6,.18,(.17,.1),.06)
  for k in range([1,2,3,5][d]):
   a=k*2.4;prism(M,(.34*cos(a),.27*sin(a),.28),.12,.10,.20,(.49,.14,.20),k,6,a,(.35*cos(a),.30*sin(a)),.10)
 elif i==11:
  host((.28,.30,.24),.53)
  prism(M,(.04,.0,.31),.18,.16,.64,(.15,.54,.33),5,6,.37,(.10,.04),.08)
  for k in range([1,3,5,8][d]):
   a=k*2.4;r=.35*sqrt(k/5);prism(M,(r*cos(a),r*.75*sin(a),.29),.13,.11,.37+.12*sin(k),(.19,.49,.31),k,6,a,(.28*cos(a),.28*sin(a)),.07)
 elif i==12:
  # Smooth opal-like nodules with variegated iridescent colored surface patches (opaque baked palette).
  M.shell((0,.02,.36),.56,.40,.35,(.55,.68,.68),(.54,.53,.43),42)
  for k in range([2,3,5,8][d]):
   a=k*2.4;r=.26*sqrt(k/5);M.boulder((r*cos(a),-.24+r*.2*sin(a),.30+.065*sin(a)),(.14,.12,.13),(.69,.70,.63),39+k,bands=lambda t,A: (.46,.65,.69)if int(15*t+3*sin(A*3))%5==0 else (.69,.58,.54)if int(11*t+2*cos(A))%4==0 else (.74,.73,.63),theta=a,flat=.78)
 elif i==13:
  M.boulder((0,0,.19),(.48,.33,.20),(.23,.20,.15),52,flat=.49)
  for k in range([2,3,5,8][d]):
   a=k*2.399;r=.31*sqrt(k/5);M.boulder((r*cos(a),r*.73*sin(a),.34-.08*r/.32),(.18,.14,.15),(.22,.47,.47),55+k,bands=lambda t,A:(.25,.20,.15)if abs(t-(.49+.2*sin(A*2)))<.07 else (.28,.52,.51),theta=a,flat=.73)
 elif i==14:
  host((.41,.40,.34),.50)
  for k in range([2,4,6,9][d]):
   a=k*2.4;r=.38*sqrt(k/6);prism(M,(r*cos(a),r*.76*sin(a),.29),.13,.10,.67+.18*sin(k),[(.14,.20,.20),(.25,.43,.27),(.38,.22,.33)][k%3],k,3,a,(.44*cos(a),.40*sin(a)),.19)
 elif i==15:
  for k in range([2,3,5,8][d]):
   a=k*2.399;r=.39*sqrt(k/5);M.boulder((r*cos(a),r*.74*sin(a),.15),(.28,.18,.15),(.15,.25,.48),55+k,bands=lambda t,A:(.73,.52,.19)if int(t*21+int(A*7))%9==0 else (.20,.30,.51),theta=a,flat=.24)
 elif i==16:
  for k in range([2,3,5,8][d]):
   a=k*2.4;r=.39*sqrt(k/5);M.boulder((r*cos(a),r*.78*sin(a),.13),(.24,.16,.14),(.35,.55,.37),30+k,bands=lambda t,A:(.57,.65,.49)if .34+.08*sin(A)<t<.57+.06*sin(A)else (.32,.50,.34),theta=a,flat=.88)
 elif i==17:
  # Thin broad blades radiating from a mineral rosette, distinctive blade habit.
  host((.45,.39,.30),.43)
  for k in range([3,5,8,12][d]):
   a=k*2.399;r=.19*sqrt(k/8);prism(M,(r*cos(a),r*sin(a),.24),.24,.052,.42+.13*sin(k),(.73,.66,.49),k,4,a,(.64*cos(a),.55*sin(a)),.08)
 elif i==18:
  gravel_heap(M,[6,12,25,48][d],.52,.43,.25,(.74,.73,.66),39,.061,.94)
 elif i==19:
  for k in range([5,8,14,24][d]):
   a=k*2.4;r=.42*sqrt(k/14);plate(M,(r*cos(a),r*.75*sin(a),.02+.014*(k%5)),.13,.095,.018,(.59,.50,.31),31+k,N=5,theta=a,taper=.95,wave=.12)
 elif i==20:
  host((.26,.29,.24),.53)
  for k in range([2,4,7,11][d]):
   a=k*2.399;r=.43*sqrt(k/7);s=.15+.045*sin(k);box_rough(M,(r*cos(a),r*.74*sin(a),.34+s*.68),(s,s*.9,s*.80),(.64,.49,.17),k+51,a,.02)
   if d>=1:plate(M,(r*cos(a),r*.74*sin(a),.34+s*1.48),s*.81,s*.55,.013,(.72,.56,.24),41+k,N=4,theta=a+.78,taper=1)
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
