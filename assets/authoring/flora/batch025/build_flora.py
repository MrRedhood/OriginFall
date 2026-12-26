"""Original Blender source and Android-target exterior flora meshes.
Ten resource-linked plant archetypes. No simulation/growth code, no gameplay.
"""
import bpy,math,random,json,sys,struct,hashlib
from mathutils import Vector
from pathlib import Path
TAU=math.tau;PI=math.pi
args=sys.argv[sys.argv.index('--')+1:];out=Path(args[0]).resolve();out.mkdir(parents=True,exist_ok=True);tex=Path(args[1]).resolve()
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC';scene.cycles.transparent_max_bounces=128
# One opaque and one cutout atlas shared by all plant species and representations.
def material(name,path,alpha):
 m=bpy.data.materials.new(name);m.use_nodes=True;m.use_backface_culling=False
 im=bpy.data.images.load(str(path));im.pack()
 nt=m.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.86
 t=nt.nodes.new('ShaderNodeTexImage');t.image=im;t.interpolation='Linear';nt.links.new(t.outputs['Color'],bs.inputs['Base Color'])
 if alpha:nt.links.new(t.outputs['Alpha'],bs.inputs['Alpha']);m.surface_render_method='DITHERED';m.alpha_threshold=.42
 return m
MATS=[material('OriginFall Flora Opaque',tex/'flora_bark_fruit.jpg',False),material('OriginFall Flora Cutout',tex/'flora_sprays.png',True)]
# Dimensions representative, source profile common-name archetype, not scientific calibrated stats.
IDS=[263,264,265,266,267,268,269,270,271,272]
DATA=[
 ('Wild rice',None,'wild_rice',1.68,.43,0,0),
 ('Pitcher plant',None,'pitcher_plant',.53,.38,1,1),
 ('Venus flytrap',None,'venus_flytrap',.18,.15,2,2),
 ('Sundew',None,'sundew',.095,.095,3,3),
 ('Orchid epiphyte',None,'orchid_epiphyte',.64,.43,4,4),
 ('Bromeliad',None,'bromeliad',.58,.47,5,5),
 ('Air plant',None,'air_plant',.27,.27,6,6),
 ('Moss cushion',None,'moss_cushion',.065,.24,7,7),
 ('Sphagnum moss',None,'sphagnum',.051,.25,8,8),
 ('Liverwort',None,'liverwort',.035,.23,9,9),
]

V=lambda p: Vector(p)
def uvrect(i,cols,rows):
 x=i%cols;y=i//cols
 return ((x+.014)/cols,1-(y+1-.014)/rows,(x+1-.014)/cols,1-(y+.014)/rows)
class Mesh:
 def __init__(self,seed):self.r=random.Random(seed);self.v=[];self.faces=[];self.uv=[];self.mat=[]
 def face(self,ps,tile,kind,coords=None):
  ps=[V(p) for p in ps]
  if len(ps)<3:return
  if sum((ps[i]-ps[0]).cross(ps[i+1]-ps[0]).length for i in range(1,len(ps)-1))<1e-9:return
  start=len(self.v);self.v.extend([tuple(p) for p in ps]);self.faces.append(tuple(range(start,start+len(ps))));self.mat.append(kind)
  x,y,X,Y=uvrect(tile,8 if kind else 4,4)
  if coords is None:coords=[(0,0),(1,0),(1,1),(0,1)] if len(ps)==4 else [(.5+.47*math.cos(i*TAU/len(ps)),.5+.47*math.sin(i*TAU/len(ps))) for i in range(len(ps))]
  self.uv.append([(x+(X-x)*u,y+(Y-y)*v) for u,v in coords])
 def tube(self,positions,radii,tile,sides=5):
  ps=[V(x) for x in positions];rings=[];phase=self.r.random()*TAU
  for j,p in enumerate(ps):
   a=ps[max(0,j-1)];b=ps[min(len(ps)-1,j+1)];axis=(b-a).normalized();u=axis.cross(V((0,0,1)))
   if u.length<.1:u=axis.cross(V((0,1,0)))
   u.normalize();v=axis.cross(u).normalized()
   rings.append([p+(u*math.cos(phase+i*TAU/sides)+v*math.sin(phase+i*TAU/sides))*radii[j]*(1+self.r.uniform(-.055,.055)) for i in range(sides)])
  for j in range(len(ps)-1):
   for i in range(sides):
    k=(i+1)%sides;self.face([rings[j][i],rings[j][k],rings[j+1][k],rings[j+1][i]],tile,0)
  self.face(list(reversed(rings[0])),tile,0);self.face(rings[-1],tile,0)
 def card(self,c,u,v,w,h,tile):
  c,u,v=V(c),V(u).normalized()*w/2,V(v).normalized()*h/2
  # Cut square corners to reduce transparent overdraw. Texture contains tightly packed sprays.
  uv=[(.08,0),(.92,0),(1,.1),(1,.90),(.92,1),(.08,1),(0,.90),(0,.10)]
  points=[c+u*(2*x-1)+v*(2*y-1) for x,y in uv]
  self.face(points,tile,1,uv)
 def fruit(self,c,rx,ry,rz,tile,segments=7):
  c=V(c);rings=[]
  for z,r in [(-.70,.70),(0,1),(.67,.76)]:
   rings.append([c+V((rx*r*math.cos(i*TAU/segments),ry*r*math.sin(i*TAU/segments),rz*z)) for i in range(segments)])
  for j in range(2):
   for i in range(segments):k=(i+1)%segments;self.face([rings[j][i],rings[j][k],rings[j+1][k],rings[j+1][i]],tile,0)
  self.face(rings[-1],tile,0);self.face(list(reversed(rings[0])),tile,0)
 def obj(self,name,col,loc):
  me=bpy.data.meshes.new(name);verts=[];mapping={};remap=[]
  for i,p in enumerate(self.v):
   k=tuple(round(x,8) for x in p)
   if k not in mapping:mapping[k]=len(verts);verts.append(p)
   remap.append(mapping[k])
  me.from_pydata(verts,[],[tuple(remap[v] for v in f) for f in self.faces]);me.update();me.materials.append(MATS[0]);me.materials.append(MATS[1])
  uv=me.uv_layers.new(name='AtlasUV')
  for f,m,c in zip(me.polygons,self.mat,self.uv):
   f.material_index=m;f.use_smooth=(m==0)
   for idx,uvc in zip(f.loop_indices,c):uv.data[idx].uv=uvc
  ob=bpy.data.objects.new(name,me);col.objects.link(ob);ob.location=loc;return ob
# Botanical archetypes: real exterior trap/open-mouth geometry, epiphyte
# floral and leaf morphology, substrate-scale bryophyte colonies.
def blade(m,root,tip,width,segments,tile,shape='lance',curv=.10):
 root,tip=V(root),V(tip);D=tip-root;lat=D.cross(V((0,0,1)))
 if lat.length<.001:lat=V((1,0,0))
 lat.normalize();norm=lat.cross(D).normalized();L=D.length
 if segments==1:
  c=root+D*.45+V((0,0,L*curv));m.face([root,c-lat*width*.50,tip,c],tile,0,[(.5,0),(0,.45),(.5,1),(.5,.45)]);m.face([root,c,tip,c+lat*width*.50],tile,0,[(.5,0),(.5,.45),(.5,1),(1,.45)]);return
 rows=[]
 for j in range(segments+1):
  t=j/segments;w=max(.001,width*math.sin(PI*t)**(.55 if shape in ('oval','ruffled') else .9))
  if shape=='ruffled':w*=.88+.12*math.cos(j*2.5)
  c=root+D*t+V((0,0,L*curv*math.sin(PI*t)));edge=norm*w*.13
  rows.append((c-lat*w*.5+edge,c,c+lat*w*.5+edge))
 for j in range(segments):
  a,b=rows[j],rows[j+1];t=j/segments;T=(j+1)/segments
  m.face([a[0],b[0],b[1],a[1]],tile,0,[(0,t),(0,T),(.5,T),(.5,t)])
  m.face([a[1],b[1],b[2],a[2]],tile,0,[(.5,t),(.5,T),(1,T),(1,t)])
def rosetteblade(m,q,a,L,W,arch,bend,tile,n):
 q=V(q);u=V((math.cos(a),math.sin(a),0));v=V((-math.sin(a),math.cos(a),0));rows=[]
 for j in range(n+1):
  t=j/n;w=max(W*.015,W*math.sin(PI*(.15+.85*t))**.70)*.5
  c=q+u*L*(t*.83+.15*t*t)+V((0,0,L*(arch*math.sin(PI*t*.83)+bend*t)))
  rows.append((c-v*w+V((0,0,w*.23)),c,c+v*w+V((0,0,w*.23))))
 for j in range(n):
  a,b=rows[j],rows[j+1];t=j/n;T=(j+1)/n
  m.face([a[0],b[0],b[1],a[1]],tile,0,[(0,t),(0,T),(.5,T),(.5,t)])
  m.face([a[1],b[1],b[2],a[2]],tile,0,[(.5,t),(.5,T),(1,T),(1,t)])
def pitcher(m,base,a,r,h,tile,n,steps):
 # Genuine open-mouth trap: bulbous lower jug, narrowing waist, flared lip
 # and visible short interior wall, not closed bottle or fake drawing.
 base=V(base);u=V((math.cos(a),math.sin(a),0));v=V((-math.sin(a),math.cos(a),0));rings=[]
 for j in range(steps+1):
  t=j/steps;rr=r*(.48+.58*math.sin(PI*(.10+.81*t))-.13*math.sin(PI*t*2))
  if j==steps:rr=r*.97
  c=base+V((0,0,h*t))+u*r*.15*t
  rings.append([c+u*rr*math.cos(k*TAU/n)+v*rr*.82*math.sin(k*TAU/n) for k in range(n)])
 for j in range(steps):
  for k in range(n):
   m.face([rings[j][k],rings[j][(k+1)%n],rings[j+1][(k+1)%n],rings[j+1][k]],tile,0,[(0,j/steps),(1,j/steps),(1,(j+1)/steps),(0,(j+1)/steps)])
 m.face(list(reversed(rings[0])),tile,0)
 lip=rings[-1];center=base+V((0,0,h))+u*r*.15;inner=[center+(p-center)*.73 for p in lip];deep=[center+(p-center)*.68+V((0,0,-h*.16)) for p in lip]
 for k in range(n):
  l=(k+1)%n;m.face([lip[k],lip[l],inner[l],inner[k]],10,0);m.face([inner[k],inner[l],deep[l],deep[k]],11,0)
 m.face(list(reversed(deep)),11,0)
 # Overhanging hood on the rim; thin curved shield, not sealed lid.
 q=center-u*r*.68+V((0,0,h*.03));tip=q-u*r*.32+V((0,0,h*.38));blade(m,q,tip,r*1.43,max(1,steps),tile,'oval',.13)
def orchid_flower(m,c,a,r,n,tile):
 # Three sepals + two broad petals + sculpted contrasting labellum.
 c=V(c);u=V((math.cos(a),math.sin(a),0));v=V((-math.sin(a),math.cos(a),.12)).normalized();w=V((0,0,1))
 # Orient flower approximately upright toward camera-independent lateral axis.
 for j in range(5):
  theta=j*TAU/5+.20;d=v*math.cos(theta)+w*math.sin(theta);lat=v*(-math.sin(theta))+w*math.cos(theta)
  L=r*(1.1 if j in (1,4) else .86);W=r*(.49 if j in (1,4) else .30)
  root=c+u*r*.01;mid=c+d*L*.56+u*r*.15;tip=c+d*L+u*r*.06
  m.face([root,mid-lat*W,tip,mid],tile,0);m.face([root,mid,tip,mid+lat*W],tile,0)
  if n>1:
   m.face([mid-lat*W,mid+d*L*.25-lat*W*.70,tip],tile,0);m.face([mid+lat*W,tip,mid+d*L*.25+lat*W*.70],tile,0)
 # Labellum cupped center with much smaller purple throat.
 p=c+u*r*.12-w*r*.33;q=p-w*r*.54+u*r*.35
 m.face([p-v*r*.19,p+v*r*.19,q+v*r*.27,q-v*r*.27],11,0)
 m.face([c-v*r*.10,c+v*r*.10,p+v*r*.12,p-v*r*.12],13,0)
def create(i,lod,state='mature'):
 name,resource,shape,H,R,bark,tile=DATA[i];m=Mesh(263025+i*1031);rng=m.r
 master=lod=='MASTER';near=lod=='R0';mid=lod=='R1';far=lod=='R2';juv=state=='seedling';dead=state=='dead';harv=state=='harvested'
 if juv:H*=.29;R*=.30
 mat=14 if dead else i
 def node(z,a=0,r=0):return V((r*math.cos(a),r*math.sin(a),z))
 def tube(ps,rs,t=None,n=None):m.tube(ps,rs,14 if dead else (i if t is None else t),n or (6 if master else 4 if near else 3))
 if i==0:
  # Zizania-like wild wetland rice, taller loose branching panicles and
  # elongated brown-black grains vs previous cultivated rice ear/tuft.
  n=15 if master else 6 if near else 4 if mid else 3
  if juv:n=3
  if harv:n=3
  for k in range(n):
   a=k*2.399;h=H*(.68+.30*(k%5)/4);root=node(.006,a,R*.09);q=node(h*.46,a,R*.16);top=node(h*.81,a,R*.26)
   if harv:q=node(H*.04,a,R*.1);top=node(H*.09,a,R*.14)
   tr=H*.012;tube([root,q,top],[tr,tr*.64,tr*.36],0,5 if master else 3)
   if dead or harv:continue
   leaves=7 if master else 3 if near else 2
   for j in range(leaves):
    p=root.lerp(top,.17+.61*j/max(1,leaves-1));b=a+j*2.399;tip=p+node(H*.125,b,R*.72);blade(m,p,tip,R*.096,6 if master else 3 if near else 1,0,'lance',.15)
   if state!='mature':continue
   cnt=10 if master else 5 if near else 3 if mid else 2
   for j in range(cnt):
    b=a+j*2.399;end=top+node(H*(.085+.09*(j%3)/2),b,R*.54);tube([top,end],[tr*.46,tr*.14],13,3)
    ns=13 if master else 5 if near else 3 if mid else 2
    for l in range(ns):
     f=(l+.45)/ns;c=top.lerp(end,f);aa=b+(l%2)*PI*.8;tip=c+node(H*.030,aa,R*.047);side=V((-math.sin(aa),math.cos(aa),0))*R*.014
     m.face([c-side,c+side,tip],13,0)
  return m
 if i==1:
  # Nepenthes-like representative, elongated leaves with curling tendrils
  # carrying open pitchers. Exact common-name taxon not fixed.
  n=15 if master else 7 if near else 5 if mid else 4
  if juv:n=4
  if harv:n=3
  for k in range(n):
   a=k*2.399;t=k%3/2;q=node(.009,a,R*.055);p=node(H*(.30+.43*t),a,R*(.49+.15*(1-t)))
   if dead:p=node(H*.13,a,R*.58)
   if harv:p=node(H*.08,a,R*.16)
   if harv:tube([q,p],[R*.022,R*.013],1,3);continue
   blade(m,q,p,R*.30,7 if master else 3 if near else 2 if mid else 1,mat,'oval',.19)
   if state=='mature' and k%2==0:
    end=p+node(-H*.23,a,R*.12);end.z=max(H*.09,end.z);tube([p,p.lerp(end,.45)+node(-H*.035,a,R*.07),end],[R*.012,R*.008,R*.005],1,4 if master else 3)
    base=end+node(-H*.065);base.z=max(.003,base.z);pitcher(m,base,a,R*.10,H*.28,1,12 if master else 7 if near else 5 if mid else 4,5 if master else 3 if near else 2)
  return m
 if i==2:
  # Venus flytrap paired convex snapping lobes and marginal teeth, with
  # visible red trap chamber. No prey or animations; static exterior crop.
  n=14 if master else 7 if near else 4 if mid else 3
  if juv:n=4
  if harv:n=3
  for k in range(n):
   a=k*2.399;t=k%3/2;q=node(.004,a,R*.045);p=node(H*(.27+.35*t),a,R*(.62+.13*(1-t)))
   if harv:p=node(H*.10,a,R*.24)
   blade(m,q,p,R*.18,5 if master else 2 if near else 1,mat,'oval',.09)
   if state!='mature':continue
   u=V((math.cos(a),math.sin(a),.11));v=V((-math.sin(a),math.cos(a),0));L=R*.37;w=R*.28;hinge=p+u*L*.20
   closure=.50+.18*(k%3)
   for sn in (-1,1):
    N=15 if master else 9 if near else 6 if mid else 5;edge=[]
    for j in range(N):
     ang=j*PI/(N-1);x=L*.5*math.cos(ang);y=w*math.sin(ang);z=y*closure
     edge.append(hinge+u*x+v*y*sn+V((0,0,z)))
    center=hinge+v*w*.15*sn+V((0,0,w*.14))
    back=V((0,0,-w*.055))
    for j in range(N-1):
     m.face([center,edge[j],edge[j+1]],10,0);m.face([center+back,edge[j+1]+back,edge[j]+back],2,0)
     m.face([edge[j]+back,edge[j+1]+back,edge[j+1],edge[j]],2,0)
    for j in range(1,N-1):
     p0=edge[j];tip=p0-v*sn*w*.18+V((0,0,w*.28));d=u*w*.032;m.face([p0-d,p0+d,tip],2,0)
  return m
 if i==3:
  # Sundew low rosette and spoon-shaped red gland-bearing leaves; tiny
  # raised tentacles/dew are actual geometry with red/pale surface detail.
  n=20 if master else 9 if near else 6 if mid else 4
  if juv:n=5
  if harv:n=3
  for k in range(n):
   a=k*2.399;t=k%4/3;q=node(.003,a,R*.045);p=node(H*(.35+.36*t),a,R*(.47+.17*(1-t)))
   if harv:p=node(H*.10,a,R*.18)
   blade(m,q,p,R*.085,5 if master else 2 if near else 1,14 if dead else 2,'lance',.12)
   if dead or harv:continue
   tip=p+node(H*.11,a,R*.36);blade(m,p,tip,R*.27,6 if master else 3 if near else 2 if mid else 1,3,'oval',.14)
   if state=='mature':
    N=18 if master else 6 if near else 3 if mid else 2
    for j in range(N):
     b=j*2.399;f=.15+.73*j/max(1,N-1);c=p.lerp(tip,f)+node(.002,b,R*.065);end=c+node(R*.065,b,R*.025);side=V((-math.sin(b),math.cos(b),0))*R*.010
     m.face([c-side,c+side,end],10,0)
     if master or near:
      r=R*.014;m.face([end+node(0,b,r),end+node(r*.36,b+PI*.5,r),end+node(0,b+PI,r),end+node(-r*.36,b+PI*1.5,r)],15,0)
  return m
 if i==4:
  # Non-vanilla epiphytic orchid with fan of thick leaves, long aerial roots
  # and upright arching flower racemes. Host trunk is external.
  n=12 if master else 7 if near else 5 if mid else 4
  if juv:n=4
  if harv:n=3
  for k in range(n):
   a=k*2.399;t=k%3/2;q=node(.007,a,R*.055);p=node(H*(.24+.30*t),a,R*(.88-.19*t))
   if harv:p=node(H*.07,a,R*.16)
   blade(m,q,p,R*.32,7 if master else 4 if near else 2 if mid else 1,mat,'oval',.15)
   if dead or harv:continue
   if master or near:
    root=q+node(.008,a,R*.05);end=node(H*.02,a,R*.52);tube([root,root.lerp(end,.52)+node(H*.025,a,R*.07),end],[R*.019,R*.013,R*.007],12,4 if master else 3)
  if state=='mature':
   stems=4 if master else 2 if near else 1
   for k in range(stems):
    a=k*2.399;root=node(.007,a,R*.12);q=node(H*.47,a,R*.27);p=node(H*.81,a,R*.39);end=node(H*.94,a,R*.70);tube([root,q,p,end],[R*.023,R*.017,R*.013,R*.006],4,5 if master else 3)
    cnt=7 if master else 4 if near else 3 if mid else 2
    for j in range(cnt):
     f=(j+.4)/cnt;b=a+j*2.399;c=q.lerp(end,f)+node(H*.018,b,R*.085);orchid_flower(m,c,b,R*.18,2 if master else 1,15)
  return m
 if i in (5,6):
  # Tank bromeliad broad glossy overlapping rosette with colored central
  # bracts vs narrow silver-gray Tillandsia air plant leaf arcs. Host not included.
  n=35 if master else 13 if near else 8 if mid else 5
  if juv:n=5
  if harv:n=4
  for k in range(n):
   a=k*2.399;t=k%4/3;q=node(.006,a,R*.05);L=R*(1.03-.23*t);w=R*((.28 if i==5 else .09)-.018*t)
   if harv:L*=.20
   arch=(.40+.23*t if i==5 else .55+.26*t);bend=(.09+.39*t if i==5 else .05+.18*t)
   if dead:arch*=.45;bend*=.35
   rosetteblade(m,q,a,L,w,arch,bend,mat,12 if master else 5 if near else 3 if mid else 2)
  if state!='mature':return m
  # A representative colorful bract spike, not petal-less duplicate foliage.
  p=node(H*.30);tip=node(H*.95);tube([node(.005),p,tip],[R*.025,R*.020,R*.009],i,5 if master else 3)
  count=(18 if master else 9 if near else 6 if mid else 4) if i==5 else (12 if master else 6 if near else 4 if mid else 3)
  for k in range(count):
    f=k/max(1,count-1);a=k*2.399;q=p.lerp(tip,f);end=q+node(H*.095,a,R*(.21-.07*f if i==5 else .13-.03*f))
    blade(m,q,end,R*(.13 if i==5 else .075),4 if master else 2 if near else 1,10 if i==5 else 11,'oval',.17)
  return m
 if i in (7,8):
  # Bryophytes represent real small colony patches, not giant individuals.
  # Cushion moss: irregular rounded compact dense hummock, texture tiny leaf
  # heads. Sphagnum: shallow moist star-capitulum mat, not a duplicate recolor.
  if i==7:
   # One continuous lobulated moss hummock, NOT green pebbles. Radial
   # surface with leaf-textured relief, small real-scale sporophyte stalks.
   N=72 if master else 30 if near else 16 if mid else 12;layers=9 if master else 5 if near else 3 if mid else 2
   if harv:R*=.50;H*=.33
   def surf(a,t):
    rad=R*t*(.88+.065*math.sin(a*5+.3)+.055*math.cos(a*8))
    h=H*(.09+.68*(1-t*t)**.73+.08*math.cos(a*6+t*12)*math.sin(PI*t)*t+.05*math.sin(a*9-t*8)*math.sin(PI*t)*t)
    return V((rad*math.cos(a),rad*math.sin(a),max(.002,h)))
   center=V((0,0,H*.77));rings=[]
   for j in range(1,layers+1):rings.append([surf(k*TAU/N,j/layers) for k in range(N)])
   def uv(p):return (.50+p.x/(2*R),.50+p.y/(2*R))
   for k in range(N):
    q=rings[0][k];r=rings[0][(k+1)%N];m.face([center,q,r],mat,0,[uv(center),uv(q),uv(r)])
   for j in range(layers-1):
    for k in range(N):
     q=rings[j][k];r=rings[j][(k+1)%N];s=rings[j+1][(k+1)%N];t=rings[j+1][k];m.face([q,t,s,r],mat,0,[uv(q),uv(t),uv(s),uv(r)])
   m.face(list(reversed(rings[-1])),mat,0)
   if dead or harv:return m
   # Real tiny upright moss-leaf tips are visible at grazing angle without
   # modeling each bryophyte shoot at gameplay scale.
   tips=440 if master else 100 if near else 35 if mid else 12
   for j in range(tips):
    a=j*2.399;t=.91*math.sqrt((j+.5)/tips);q=surf(a,t);b=a+j*1.53;root=q+V((0,0,H*.002));end=root+node(H*.09,b,H*.08);side=V((-math.sin(b),math.cos(b),0))*H*.035
    m.face([root-side,root+side,end],7,0)
   if state=='mature':
    cnt=18 if master else 6 if near else 3 if mid else 1
    for j in range(cnt):
     a=j*2.399;t=.12+.63*math.sqrt((j+.5)/cnt);q=surf(a,t);p=q+node(H*(.23+.12*(j%3)/2),a,H*.06)
     tube([q,p],[H*.020,H*.012],13,3)
     m.fruit(p,H*.036,H*.027,H*.066,13,5 if master else 4)
  else:
   # Sphagnum above-bog water line visible capitula; world-space horizontal
   # masked star texture cards, not camera-facing. Tiny bracts vary moisture.
   n=45 if master else 25 if near else 16 if mid else 10
   if juv:n=5
   if harv:n=4
   for k in range(n):
    a=k*2.399;r=R*(.11+.70*math.sqrt(k/max(1,n-1)));c=node(H*(.28+.20*(k%3)/2),a,r);w=R*(.40+.08*(k%3)/2)
    m.card(c,V((math.cos(a),math.sin(a),.06)),V((-math.sin(a),math.cos(a),.08)),w,w*.88,28 if dead else 8 if state=='mature' else 18)
    if master:
     for j in range(7):
      b=a+j*2.399;q=c+node(H*.08,b,w*.21);tube([q,q+node(H*.25,b,w*.09)],[H*.045,H*.019],8,3)
  return m
 # Liverwort thalloid carpet with creeping forked lobes and tiny gemma cups,
 # actual flattened thallus surfaces, never flowers or giant leaves.
 n=18 if master else 8 if near else 5 if mid else 4
 if juv:n=4
 if harv:n=3
 for k in range(n):
  a=k*2.399;q=node(H*.10,a,R*.06);p=node(H*.25,a,R*(.29+.12*(k%3)))
  if harv:p=node(H*.08,a,R*.11)
  blade(m,q,p,R*.21,6 if master else 4 if near else 2,mat,'oval',.04)
  if dead or harv:continue
  for j in range(2):
   b=a+(-1 if j%2 else 1)*.56;tip=p+node(H*.10,b,R*.35);blade(m,p,tip,R*.24,7 if master else 4 if near else 2,9,'ruffled',.07)
   if master:
    for l in range(2):
     aa=b+(-1 if l%2 else 1)*.48;end=tip+node(H*.08,aa,R*.22);blade(m,tip,end,R*.12,4,9,'ruffled',.05)
  if state=='mature' and k%3==0:
   # Tiny open gemma cups on a few thalli: shallow ring not fake flower.
   c=p+node(H*.12,a,R*.05);nr=9 if master else 6 if near else 4;rr=R*.038
   bottom=[c+node(0,k2*TAU/nr,rr*.56) for k2 in range(nr)];lip=[c+node(H*.12,k2*TAU/nr,rr) for k2 in range(nr)];inner=[c+node(H*.11,k2*TAU/nr,rr*.66) for k2 in range(nr)]
   for j in range(nr):
    z=(j+1)%nr;m.face([bottom[j],bottom[z],lip[z],lip[j]],9,0);m.face([lip[j],lip[z],inner[z],inner[j]],9,0)
   m.face(list(reversed(inner)),13,0)
 return m

root=scene.collection;collection=bpy.data.collections.new('OriginFall flora exterior source');root.children.link(collection)
records=[];export_objs=[];masters=[]
for i,(name,resource,shape,H,R,bark,tile) in enumerate(DATA):
 aid=f'PLT-{IDS[i]:06}';col=bpy.data.collections.new(aid+' '+name);collection.children.link(col)
 pos=(i%5*16,i//5*16,0)
 rec={'id':aid,'name':name,'resource_reference':resource,'archetype':shape,'source':'docs/ecology/botany/originfall_plants_trees_crops_ecology_master_catalog_001_PLT_000001_000293.md.gz','source_sha':'0fdc1e4257db5b5e72108b595c32b13d5cc95318','scope':'Representative common-name visual archetype, not calibrated species statistics. Mature primary only. Juvenile, harvested and dead variants visual, not simulated. Distinct wetland crop, carnivorous plant, epiphytic and bryophyte visual archetypes. Wild rice Zizania-like representative differs from cultivated rice; orchid epiphyte and narrow air-plant are separate morphologies. Moss and liverwort are substrate-scale colonies; nominal seedling state means young colony. No gameplay or host/support mesh.','lods':{},'states':{}}
 for lod in ['MASTER','R0','R1','R2']:
  obj=create(i,lod).obj(aid+'_'+lod,col,pos if lod=='MASTER' else (0,0,0));obj['asset_id']=aid;obj['tier']=lod;obj.data.calc_loop_triangles();rec['lods'][lod]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)}
  if lod=='MASTER':masters.append(obj)
  else:export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 for state in ['seedling','harvested','dead']:
  obj=create(i,'R1',state).obj(aid+'_'+state,col,(0,0,0));obj['asset_id']=aid;obj['state']=state;obj.data.calc_loop_triangles();rec['states'][state]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)};export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Wetland_Epiphyte_Bryophyte_Flora_025.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
g=out/'Wetland_Epiphyte_Bryophyte_Flora_025.glb';bpy.ops.export_scene.gltf(filepath=str(g),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
# glTF exporter emits Blender dithered alpha as BLEND; explicitly set masked
# alpha-cutoff for mobile foliage and retain RGBA texture. No game runtime code.
b=g.read_bytes();length=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+length]);rest=b[20+length:]
foliage=next(m for m in j['materials'] if 'Cutout' in m['name']);foliage['alphaMode']='MASK';foliage['alphaCutoff']=.42;foliage['doubleSided']=True
s=json.dumps(j,separators=(',',':')).encode();s+=b' '*((-len(s))%4);g.write_bytes(struct.pack('<4sII',b'glTF',2,20+len(s)+len(rest))+struct.pack('<I4s',len(s),b'JSON')+s+rest)
for o in export_objs:o.select_set(False);o.hide_set(True);o.hide_render=True
# Match the glTF MASK semantics in the source QA render, after saving originals.
nt=MATS[1].node_tree;bs=next(n for n in nt.nodes if n.type=='BSDF_PRINCIPLED');alpha=bs.inputs['Alpha']
src=alpha.links[0].from_socket;nt.links.remove(alpha.links[0]);cmp=nt.nodes.new('ShaderNodeMath');cmp.operation='GREATER_THAN';cmp.inputs[1].default_value=.42;nt.links.new(src,cmp.inputs[0]);nt.links.new(cmp.outputs[0],alpha)
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.54,.66,.78,1);world.node_tree.nodes['Background'].inputs[1].default_value=.85
def aim(o,p):o.rotation_euler=(V(p)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=2;sun.rotation_euler=(.45,-.5,-.65)
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
scene.render.engine='CYCLES';scene.cycles.samples=10;scene.cycles.use_denoising=False;scene.render.resolution_x=420;scene.render.resolution_y=420;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True;scene.view_settings.view_transform='AgX'
for i,master in enumerate(masters):
 aid=f'PLT-{IDS[i]:06}';base=master.location;span=max(master.dimensions)
 for q in masters:q.hide_render=True
 for label in ['MASTER']:
  ob=bpy.data.objects[aid+'_'+label];ob.location=base;ob.hide_set(False);ob.hide_render=False
  pt=base+V((0,0,master.dimensions.z*.49));cam.location=pt+V((span*.75,-span,span*(.90 if IDS[i] in (265,266,268,269,270,271,272) else .48)));aim(cam,pt);cam.data.ortho_scale=max(.35,span*1.35)
  scene.render.resolution_x=420 if label in ['MASTER','R0'] else 256;scene.render.resolution_y=scene.render.resolution_x;scene.cycles.samples=10 if label in ['MASTER','R0'] else 9
  scene.render.filepath=str(out/f'{aid}_{label}.png');bpy.ops.render.render(write_still=True);ob.hide_render=True
  if ob!=master:ob.location=(0,0,0)
(out/'manifest.json').write_text(json.dumps({'pack':'Wetland, Epiphyte and Bryophyte Flora 025','records':records,'blender':bpy.app.version_string,'notes':'Original exterior botanical architecture, two shared atlases; no gameplay or physical FPS measurement.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ['MASTER','R0','R1','R2']]) for r in records])
