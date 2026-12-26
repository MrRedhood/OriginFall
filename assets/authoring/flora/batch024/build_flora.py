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
IDS=[251,252,253,254,256,257,258,259,260,262]
DATA=[
 ('Ryegrass',None,'ryegrass',.76,.28,0,0),
 ('Switchgrass',None,'switchgrass',1.43,.49,1,1),
 ('Miscanthus',None,'miscanthus',2.15,.83,2,2),
 ('Jatropha',None,'jatropha',3.35,1.55,3,3),
 ('Eelgrass',None,'eelgrass',.86,.36,4,4),
 ('Kelp giant',None,'giant_kelp',12.5,2.15,5,5),
 ('Spirulina culture',None,'spirulina_culture',.025,.56,6,6),
 ('Hornwort',None,'hornwort',1.08,.41,7,7),
 ('Water hyacinth',None,'water_hyacinth',.49,.39,8,8),
 ('Taro',None,'taro',1.28,.76,9,9),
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
# Botanical visual archetypes with real foliage/ribbon and seed anatomy.
# Spirulina is a visible managed culture biomass surface, NOT a giant organism.
def blade(m,root,tip,width,segments,tile,shape='lance',curv=.10):
 root,tip=V(root),V(tip);D=tip-root;lat=D.cross(V((0,0,1)))
 if lat.length<.001:lat=V((1,0,0))
 lat.normalize();norm=lat.cross(D).normalized();L=D.length
 if segments==1:
  c=root+D*.45+V((0,0,L*curv));m.face([root,c-lat*width*.50,tip,c],tile,0,[(.5,0),(0,.45),(.5,1),(.5,.45)]);m.face([root,c,tip,c+lat*width*.50],tile,0,[(.5,0),(.5,.45),(.5,1),(1,.45)]);return
 rows=[]
 for j in range(segments+1):
  t=j/segments;w=max(.001,width*math.sin(PI*t)**(.58 if shape in ('oval','ruffled') else .86))
  if shape=='ruffled':w*=.87+.13*math.cos(j*2.5)
  c=root+D*t+V((0,0,L*curv*math.sin(PI*t)));edge=norm*w*.11
  rows.append((c-lat*w*.5+edge,c,c+lat*w*.5+edge))
 for j in range(segments):
  a,b=rows[j],rows[j+1];t=j/segments;T=(j+1)/segments
  m.face([a[0],b[0],b[1],a[1]],tile,0,[(0,t),(0,T),(.5,T),(.5,t)])
  m.face([a[1],b[1],b[2],a[2]],tile,0,[(.5,t),(.5,T),(1,T),(1,t)])
def algal_ribbon(m,q,t,w,n,phase,tile):
 q,t=V(q),V(t);D=t-q;L=D.length;lat=D.cross(V((0,0,1)))
 if lat.length<.001:lat=V((1,0,0))
 lat.normalize();normal=lat.cross(D).normalized();rows=[]
 # One-span far macroalgal blade must keep its real broad lamina.
 if n==1:
  c=q+D*.46+normal*L*.07
  m.face([q,c-lat*w*.5,t,c],tile,0,[(.5,0),(0,.46),(.5,1),(.5,.46)])
  m.face([q,c,t,c+lat*w*.5],tile,0,[(.5,0),(.5,.46),(.5,1),(1,.46)])
  return
 for j in range(n+1):
  u=j/n;W=max(.001,w*math.sin(PI*u)**.63*(1+.16*math.sin(PI*u*5+phase)))
  c=q+D*u+lat*(L*.09*math.sin(PI*u*2+phase)*math.sin(PI*u))+normal*(L*.07*math.sin(PI*u*3+phase)*math.sin(PI*u))
  tilt=.35*math.sin(u*5+phase);side=lat*math.cos(tilt)+normal*math.sin(tilt);rows.append((c-side*W*.5,c,c+side*W*.5))
 for j in range(n):
  a,b=rows[j],rows[j+1];u=j/n;v=(j+1)/n
  m.face([a[0],b[0],b[1],a[1]],tile,0,[(0,u),(0,v),(.5,v),(.5,u)])
  m.face([a[1],b[1],b[2],a[2]],tile,0,[(.5,u),(.5,v),(1,v),(1,u)])
def create(i,lod,state='mature'):
 name,resource,shape,H,R,bark,tile=DATA[i];m=Mesh(251024+i*1021);rng=m.r
 master=lod=='MASTER';near=lod=='R0';mid=lod=='R1';far=lod=='R2';juv=state=='seedling';dead=state=='dead';harv=state=='harvested'
 if juv:H*=.31;R*=.31
 mat=14 if dead else i
 def node(z,a=0,r=0):return V((r*math.cos(a),r*math.sin(a),z))
 def tube(ps,rs,t=None,n=None):m.tube(ps,rs,14 if dead else (i if t is None else t),n or (6 if master else 4 if near else 3))
 def card(c,a,w,h,idx,e=None):
  if e is None:e=rng.uniform(.40,.94)
  u=V((math.cos(a),math.sin(a),.035));v=V((-math.sin(a)*math.sqrt(1-e*e),math.cos(a)*math.sqrt(1-e*e),e))
  m.card(c,u,v,w,h,idx)
 if i in (0,1,2):
  # Ryegrass slim flattened alternate spikelets, switchgrass airy multi-
  # branched seed panicles, Miscanthus long arching blades and feathery plume.
  n=16 if master else 6 if near else 4 if mid else 3
  if juv:n=3
  if harv:n=3
  for k in range(n):
   a=k*2.399;h=H*(.68+.30*(k%5)/4);root=node(.006,a,R*.10);q=node(h*.47,a,R*.17);top=node(h*.82,a,R*(.26 if i!=2 else .40))
   if harv:q=node(H*.035,a,R*.10);top=node(H*.08,a,R*.15)
   tr=H*(.008 if i==0 else .011 if i==1 else .013);tube([root,q,top],[tr,tr*.67,tr*.40],i,5 if master else 3)
   if harv or dead:continue
   leaves=8 if master else 4 if near else 2
   for j in range(leaves):
    t=.14+.61*j/max(1,leaves-1);p=root.lerp(top,t);b=a+j*2.399
    if i==2:tip=p+node(H*(.12-.08*t),b,R*(.92-.23*t))
    elif i==1:tip=p+node(H*(.14-.06*t),b,R*(.69-.17*t))
    else:tip=p+node(H*.11,b,R*.59)
    blade(m,p,tip,R*(.075 if i==0 else .084 if i==1 else .115),6 if master else 3 if near else 2 if mid else 1,i,'lance',.22 if i==2 else .13)
   if state!='mature':continue
   p=top
   if i==0:
    L=H*.18;end=p+node(L,a,R*.025);tube([p,end],[tr*.48,tr*.25],13,3)
    count=17 if master else 7 if near else 4 if mid else 3
    for j in range(count):
     f=(j+.5)/count;root=p.lerp(end,f);b=a+(j%2)*PI;tip=root+node(L*.12,b,R*.079);blade(m,root,tip,R*.062,3 if master else 1,13,'oval',.045)
   elif i==1:
    # Open switchgrass panicle, small seedlets on numerous slender branches.
    branches=10 if master else 5 if near else 3 if mid else 2
    for j in range(branches):
     b=a+j*2.399;q=p+node(H*(.10+.068*(j%3)/2),b,R*(.27+.12*(j%2)));tube([p,q],[tr*.43,tr*.13],1,3)
     cnt=11 if master else 5 if near else 3 if mid else 2
     for l in range(cnt):
      f=(l+.45)/cnt;c=p.lerp(q,f);aa=b+(l%2)*PI*.75;tip=c+node(H*.018,aa,R*.046);v=V((-math.sin(aa),math.cos(aa),0))*R*.016
      m.face([c-v,c+v,tip],13,0)
   else:
    # Upright feathery Miscanthus flower plumes, detailed fine alpha world
    # space cards on actual stems; no camera-oriented sprites.
    c=p+node(H*.115,a,R*.08);tube([p,c],[tr*.56,tr*.28],13,4 if master else 3)
    cards=6 if master else 4 if near else 3 if mid else 2
    for j in range(cards):card(c,a+j*TAU/cards,R*.32,H*.30,2, e=.97)
  return m
 if i==3:
  # Jatropha has palmate broad lobed leaves, woody branching shrub and
  # rounded three-lobed green seed capsules. Non-food toxic oilseed.
  tr=H*.035;h=H*(.13 if harv else .90);root=node(.008)
  tube([root,node(h*.31,.4,R*.05),node(h*.70,1.2,R*.09),node(h,.4,R*.11)],[tr,tr*.78,tr*.43,tr*.12],12,8 if master else 6 if near else 4)
  if harv:return m
  n=15 if master else 6 if near else 4 if mid else 3
  if juv:n=3
  for k in range(n):
   a=k*2.399;t=k/max(1,n-1);p=node(H*(.27+.52*t),a,R*.07);q=node(H*(.40+.45*t),a,R*.40);tip=node(H*(.55+.41*t),a,R*(.86-.20*t));rr=tr*(.30-.14*t)
   tube([p,q,tip] if master or near else [p,tip],[rr,rr*.60,rr*.10] if master or near else [rr,rr*.13],12,5 if master or near else 3)
   if dead:continue
   leaves=10 if master else 5 if near else 3 if mid else 2
   for j in range(leaves):
    f=.18+.82*j/max(1,leaves-1);c=q.lerp(tip,f);b=a+j*2.399;rr=R*.26
    center=c+node(H*.04,b,R*.21);tube([c,center],[R*.013,R*.007],3,3)
    u=V((math.cos(b),math.sin(b),.08));v=V((-math.sin(b),math.cos(b),.09));N=20 if master else 11 if near else 7 if mid else 6
    edge=[]
    for l in range(N):
     ang=l*TAU/N;rad=rr*(.73+.27*math.cos(5*(ang-.25)));edge.append(center+u*rad*math.cos(ang)+v*rad*math.sin(ang)+V((0,0,rr*.09*math.sin(l*2))))
    center+=V((0,0,rr*.07))
    for l in range(N):m.face([center,edge[l],edge[(l+1)%N]],3,0)
   if state=='mature' and k%2==0:
    c=tip+node(-H*.045,a,R*.05)
    for j in range(5 if master else 2 if near else 1):
     b=a+j*2.399;fc=c+node(H*.012*j,b,R*.07);m.fruit(fc,R*.055,R*.052,R*.045,13,6 if master else 4)
  return m
 if i==4:
  # True marine flowering eelgrass: slender submerged ribbon leaves arising
  # from basal runners; no aerial grass seed heads, no terrestrial fronds.
  n=30 if master else 13 if near else 9 if mid else 6
  if juv:n=5
  if harv:n=4
  for k in range(n):
   a=k*2.399;h=H*(.58+.40*(k%5)/4);q=node(.003,a,R*.08);t=node(h,a,R*(.44+.48*(k%4)/3))
   if harv:t=node(H*.06,a,R*.12)
   if dead:t=node(H*.25,a,R*.85)
   algal_ribbon(m,q,t,R*.075,12 if master else 5 if near else 3 if mid else 2,a,mat)
  return m
 if i==5:
  # Tall giant-kelp forest-style representative (Macrocystis-like) differs
  # visibly from prior generic broad ribbon kelp: long curling stipes, small
  # individual buoyancy bladders and multiple lateral blades up the stipe.
  n=6 if master else 3 if near else 2
  if juv:n=2
  m.fruit(node(H*.006),R*.12,R*.12,H*.008,14 if dead else 12,6 if master else 4)
  for k in range(n):
   a=k*2.399;h=H*(.84+.15*(k%3)/2);q=node(H*.007,a,R*.05);p=node(h*.37,a,R*.105);t=node(h*.71,a,R*.23);end=node(h,a,R*.56)
   if harv:p=node(H*.045,a,R*.12);t=node(H*.07,a,R*.18);end=node(H*.09,a,R*.21)
   if dead:p=node(H*.22,a,R*.24);t=node(H*.38,a,R*.75);end=node(H*.33,a,R*.92)
   tr=H*.006;tube([q,p,t,end],[tr,tr*.77,tr*.54,tr*.22],5,6 if master else 4 if near else 3)
   if dead or harv:continue
   leaves=18 if master else 7 if near else 6 if mid else 4
   for j in range(leaves):
    f=.15+.80*j/max(1,leaves-1)
    start=(q.lerp(p,f/.34) if f<.34 else p.lerp(t,(f-.34)/.35) if f<.69 else t.lerp(end,(f-.69)/.31));b=a+j*2.399
    pneu=start+node(.006,b,R*.04);rr=R*.045
    if master or near or j%2==0:m.fruit(pneu,rr,rr,rr*1.48,13,6 if master else 4)
    tip=pneu+node(H*(.085+.09*(j%3)/2)*(1.12 if mid or far else 1),b,R*(.99+.25*(j%2)))
    algal_ribbon(m,pneu,tip,R*(.27 if master else .36 if near else .40 if mid else .46),9 if master else 4 if near else 2 if mid else 1,b,5)
  return m
 if i==6:
  # Cyanobacteria culture concentration layer at real metre-scale. Not
  # an isolated, huge filament or living plant. Low horizontal gently
  # corrugated film patch with photographic-style procedural microtexture.
  # Do not add a tank or waterbody; place as overlay on managed culture surface.
  grid=8 if master else 5 if near else 3 if mid else 2
  size=R*(.93 if not harv else .44);tile=26 if dead else 6 if state=='mature' else 16
  rows=[]
  for j in range(grid):
   row=[]
   for k in range(grid):
    u=k/(grid-1);v=j/(grid-1);x=(u*2-1)*size;y=(v*2-1)*size*.82
    z=H*(.32+.10*math.sin(u*TAU+.6)*math.cos(v*TAU+.4))
    row.append(V((x,y,z)))
   rows.append(row)
  for j in range(grid-1):
   for k in range(grid-1):
    u=k/(grid-1);U=(k+1)/(grid-1);v=j/(grid-1);V0=(j+1)/(grid-1)
    m.face([rows[j][k],rows[j][k+1],rows[j+1][k+1],rows[j+1][k]],tile,1,[(u,v),(U,v),(U,V0),(u,V0)])
  return m
 if i==7:
  # Hornwort: submerged fork-branched whorls of fine stiff needlelike leaves,
  # free water-column plant, no large rooted terrestrial silhouette.
  n=13 if master else 5 if near else 4 if mid else 3
  if juv:n=3
  for k in range(n):
   a=k*2.399;h=H*(.66+.30*(k%4)/3);q=node(.008,a,R*.10);p=node(h*.5,a,R*.23);tip=node(h,a,R*.40)
   if harv:p=node(H*.05,a,R*.13);tip=node(H*.10,a,R*.16)
   tube([q,p,tip],[H*.014,H*.009,H*.003],7,5 if master else 3)
   if dead or harv:continue
   groups=10 if master else 4 if near else 3 if mid else 2
   for j in range(groups):
    f=.13+.84*j/max(1,groups-1);c=q.lerp(tip,f);leaves=11 if master else 4 if near or mid else 3
    for k2 in range(leaves):
     b=a+k2*TAU/leaves+j*.67;end=c+node(H*.056,b,R*.37);alg=node(H*.045,b+.42,R*.21)
     # Two diverging needle leaf forks.
     blade(m,c,end,R*(.055 if master else .068 if near else .082),3 if master else 1,7,'lance',.04)
     if master or near:blade(m,c.lerp(end,.40),end+alg,R*.034,2 if master else 1,7,'lance',.04)
  return m
 if i==8:
  # Floating hyacinth glossy broad round leaves with swollen air-filled
  # petiole bulbs; violet/lilac flower racemes above waterline, no water mesh.
  n=20 if master else 9 if near else 5 if mid else 4
  if juv:n=4
  if harv:n=3
  for k in range(n):
   a=k*2.399;t=k%3/2;q=node(.006,a,R*.09);p=node(H*(.22+.27*t),a,R*.47)
   if harv:p=node(H*.06,a,R*.13)
   bulb=q.lerp(p,.58);rr=R*(.105+.025*t)
   m.fruit(bulb,rr,rr,H*.15,8 if not dead else 14,7 if master else 5 if near else 4)
   tube([q,p],[rr*.36,rr*.23],8,4 if master else 3)
   if dead or harv:continue
   tip=p+node(H*.11,a,R*.54);blade(m,p,tip,R*.52,8 if master else 3 if near else 2 if mid else 1,8,'oval',.21)
  if state=='mature':
   stems=4 if master else 2 if near else 1
   for k in range(stems):
    a=k*2.399;p=node(H*.48,a,R*.11);end=node(H*.96,a,R*.14);tube([node(.005,a,R*.10),p,end],[R*.025,R*.019,R*.009],8,4)
    cnt=13 if master else 6 if near else 4 if mid else 2
    for j in range(cnt):
     f=(j+.5)/cnt;b=a+j*2.399;c=p.lerp(end,f)+node(0,b,R*.095)
     if master or near or mid:
      for l in range(6):
       aa=l*TAU/6;u=V((math.cos(aa),math.sin(aa),.12));v=V((-math.sin(aa),math.cos(aa),0));r=R*.073
       m.face([c+u*r*.16,c+u*r*.55-v*r*.25,c+u*r,c+u*r*.55+v*r*.25],10,0)
      r=R*.021;m.face([c+node(H*.005,0,r),c+node(H*.005,PI*.5,r),c+node(H*.005,PI,r),c+node(H*.005,PI*1.5,r)],11,0)
     else:m.fruit(c,R*.057,R*.057,H*.020,10,4)
  return m
 # Taro tall thick petioles and immense peltate arrow/heart-shaped leaves,
 # distinct from previous water lilies and rhubarb. Underground corm omitted.
 n=15 if master else 8 if near else 5 if mid else 4
 if juv:n=3
 if harv:n=3
 for k in range(n):
  a=k*2.399;t=k%3/2;root=node(.008,a,R*.065);q=node(H*(.32+.27*t),a,R*.23);p=node(H*(.55+.39*t),a,R*(.46+.15*(k%2)))
  if harv:q=node(H*.05,a,R*.11);p=node(H*.10,a,R*.14)
  rr=R*.043;tube([root,q,p],[rr,rr*.78,rr*.54],9,7 if master else 5 if near else 4)
  if dead or harv:continue
  u=V((math.cos(a),math.sin(a),.06));v=V((-math.sin(a),math.cos(a),.12));L=R*.82;w=R*.48;c=p+u*L*.16
  N=30 if master else 15 if near else 10 if mid else 8;edge=[]
  for j in range(N):
   b=j*TAU/N;r=1+.045*math.sin(j*2.3);X=L*.57*math.cos(b);Y=w*math.sin(b)
   if X<0:X*=.72
   if X<0 and abs(math.sin(b))<.23:X*=.50
   edge.append(c+u*X*r+v*Y*r+V((0,0,w*.09*math.sin(j*1.8))))
  c+=V((0,0,w*.10))
  for j in range(N):m.face([c,edge[j],edge[(j+1)%N]],9,0,[(.5,.5),(.5+.47*math.cos(j*TAU/N),.5+.47*math.sin(j*TAU/N)),(.5+.47*math.cos((j+1)*TAU/N),.5+.47*math.sin((j+1)*TAU/N))])
 return m

root=scene.collection;collection=bpy.data.collections.new('OriginFall flora exterior source');root.children.link(collection)
records=[];export_objs=[];masters=[]
for i,(name,resource,shape,H,R,bark,tile) in enumerate(DATA):
 aid=f'PLT-{IDS[i]:06}';col=bpy.data.collections.new(aid+' '+name);collection.children.link(col)
 pos=(i%5*16,i//5*16,0)
 rec={'id':aid,'name':name,'resource_reference':resource,'archetype':shape,'source':'docs/ecology/botany/originfall_plants_trees_crops_ecology_master_catalog_001_PLT_000001_000293.md.gz','source_sha':'0fdc1e4257db5b5e72108b595c32b13d5cc95318','scope':'Representative common-name visual archetype, not calibrated species statistics. Mature primary only. Juvenile, harvested and dead variants visual, not simulated. Original energy/forage crop and aquatic forms; common-name taxa pending. Giant kelp forest-like Macrocystis representative differs from generic broad kelp ribbons; Spirulina represents real-scale managed culture surface film (not an individual organism), nominal seedling state means young culture. No gameplay, no manufactured tank, no underground geometry.','lods':{},'states':{}}
 for lod in ['MASTER','R0','R1','R2']:
  obj=create(i,lod).obj(aid+'_'+lod,col,pos if lod=='MASTER' else (0,0,0));obj['asset_id']=aid;obj['tier']=lod;obj.data.calc_loop_triangles();rec['lods'][lod]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)}
  if lod=='MASTER':masters.append(obj)
  else:export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 for state in ['seedling','harvested','dead']:
  obj=create(i,'R1',state).obj(aid+'_'+state,col,(0,0,0));obj['asset_id']=aid;obj['state']=state;obj.data.calc_loop_triangles();rec['states'][state]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)};export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Energy_Aquatic_Flora_024.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
g=out/'Energy_Aquatic_Flora_024.glb';bpy.ops.export_scene.gltf(filepath=str(g),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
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
  pt=base+V((0,0,master.dimensions.z*.49));cam.location=pt+V((span*.75,-span,span*(.90 if IDS[i] in (258,260,262) else .48)));aim(cam,pt);cam.data.ortho_scale=max(.35,span*1.35)
  scene.render.resolution_x=420 if label in ['MASTER','R0'] else 256;scene.render.resolution_y=scene.render.resolution_x;scene.cycles.samples=10 if label in ['MASTER','R0'] else 9
  scene.render.filepath=str(out/f'{aid}_{label}.png');bpy.ops.render.render(write_still=True);ob.hide_render=True
  if ob!=master:ob.location=(0,0,0)
(out/'manifest.json').write_text(json.dumps({'pack':'Energy Crop and Aquatic Flora 024','records':records,'blender':bpy.app.version_string,'notes':'Original exterior botanical architecture, two shared atlases; no gameplay or physical FPS measurement.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ['MASTER','R0','R1','R2']]) for r in records])
