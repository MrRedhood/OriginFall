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
IDS=[241,242,243,244,245,246,247,248,249,250]
DATA=[
 ('Asparagus',None,'asparagus',1.35,.57,0,0),
 ('Artichoke',None,'artichoke',1.05,.68,1,1),
 ('Celery',None,'celery',.61,.37,2,2),
 ('Rhubarb',None,'rhubarb',.75,.63,3,3),
 ('Triticale',None,'triticale',1.15,.27,4,4),
 ('Fonio',None,'fonio',.67,.24,5,5),
 ('Alfalfa',None,'alfalfa',.72,.40,6,6),
 ('Clover red',None,'red_clover',.45,.30,7,7),
 ('Clover white',None,'white_clover',.24,.34,8,8),
 ('Timothy grass',None,'timothy_grass',.83,.24,9,9),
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
# Original botanical exterior morphology, true bud/ear/spear geometry, shared
# materials and fine-leaf sprays only for asparagus/celery foliage.
def blade(m,root,tip,width,segments,tile,shape='lance',curv=.10):
 root,tip=V(root),V(tip);D=tip-root;lat=D.cross(V((0,0,1)))
 if lat.length<.001:lat=V((1,0,0))
 lat.normalize();norm=lat.cross(D).normalized();L=D.length
 if segments==1:
  c=root+D*.45+V((0,0,L*curv));m.face([root,c-lat*width*.50,tip,c],tile,0,[(.5,0),(0,.45),(.5,1),(.5,.45)]);m.face([root,c,tip,c+lat*width*.50],tile,0,[(.5,0),(.5,.45),(.5,1),(1,.45)]);return
 rows=[]
 for j in range(segments+1):
  t=j/segments;w=max(.001,width*math.sin(PI*t)**(.57 if shape in ('oval','ruffled','lobed') else .89))
  if shape=='ruffled':w*=.88+.12*math.cos(j*2.4)
  elif shape=='lobed':w*=.68+.32*abs(math.sin(PI*t*4.5))
  c=root+D*t+V((0,0,L*curv*math.sin(PI*t)));edge=norm*w*.115
  rows.append((c-lat*w*.5+edge,c,c+lat*w*.5+edge))
 for j in range(segments):
  a,b=rows[j],rows[j+1];t=j/segments;T=(j+1)/segments
  m.face([a[0],b[0],b[1],a[1]],tile,0,[(0,t),(0,T),(.5,T),(.5,t)])
  m.face([a[1],b[1],b[2],a[2]],tile,0,[(.5,t),(.5,T),(1,T),(1,t)])
def budbract(m,c,rad,z,a,rr,tile):
 u=V((math.cos(a),math.sin(a),0));v=V((-math.sin(a),math.cos(a),0));base=c+u*rad+V((0,0,z))
 tip=base+u*rr*.27+V((0,0,rr*.86));p=base+u*rr*.19+V((0,0,rr*.38))
 # Convex folded pointed bract. Edges follow overlapping artichoke scale.
 m.face([base-v*rr*.31,p-v*rr*.44,tip,p],tile,0)
 m.face([base,p,tip,p+v*rr*.44,base+v*rr*.31],tile,0)
def sphere_head(m,c,rx,rz,base,flower_tile,master,near,mid):
 # Compact globe of many narrow tubular florets; near/mid retain
 # real volume with a few raised petal lobes over a textured closed head.
 n=12 if master else 7 if near else 5 if mid else 4
 m.fruit(c,rx,rx,rz,base,n)
 count=35 if master else 8 if near else 4 if mid else 3
 for j in range(count):
  a=j*2.399;z=(j+.5)/count*2-1;rr=math.sqrt(max(0,1-z*z));p=c+V((rx*rr*math.cos(a),rx*rr*math.sin(a),rz*z))
  u=V((math.cos(a)*rr,math.sin(a)*rr,z));v=V((-math.sin(a),math.cos(a),0));q=p+u*rx*.27
  m.face([p-v*rx*.15,p+v*rx*.15,q+v*rx*.08,q-v*rx*.08],flower_tile,0)
def create(i,lod,state='mature'):
 name,resource,shape,H,R,bark,tile=DATA[i];m=Mesh(241023+i*1013);rng=m.r
 master=lod=='MASTER';near=lod=='R0';mid=lod=='R1';far=lod=='R2';juv=state=='seedling';dead=state=='dead';harv=state=='harvested'
 if juv:H*=.31;R*=.30
 mat=14 if dead else i
 def node(z,a=0,r=0):return V((r*math.cos(a),r*math.sin(a),z))
 def tube(ps,rs,t=None,n=None):m.tube(ps,rs,14 if dead else (i if t is None else t),n or (6 if master else 4 if near else 3))
 def card(c,a,w,h,idx):
  e=rng.uniform(.38,.92);u=V((math.cos(a),math.sin(a),.08));v=V((-math.sin(a)*math.sqrt(1-e*e),math.cos(a)*math.sqrt(1-e*e),e))
  roll=rng.uniform(-.58,.58);u,v=u*math.cos(roll)+v*math.sin(roll),v*math.cos(roll)-u*math.sin(roll)
  m.card(c,u,v,w,h,idx)
 if i==0:
  # Asparagus: upright young closed scales on spears at the base plus
  # fine, airy adult cladode twigs. Mature fern is not the edible spear.
  shoots=9 if master else 5 if near else 3 if mid or far else 2
  if juv:shoots=3
  for k in range(shoots):
   a=k*2.399;h=H*(.28+.20*(k%3)/2);q=node(.006,a,R*.28);p=node(h,a,R*.45)
   if harv:p=node(H*.035,a,R*.17)
   tr=R*.048
   tube([q,q.lerp(p,.78),p],[tr,tr*.84,tr*.24],0,8 if master else 6 if near else 4)
   if dead or harv:continue
   count=12 if master else 6 if near else 4 if mid else 3
   for j in range(count):
    f=.57+.40*j/max(1,count-1);a2=j*2.399;root=q.lerp(p,f)+node(0,a2,tr*.65);tip=root+node(H*.035,a2,tr*.24);side=V((-math.sin(a2),math.cos(a2),0))*tr*.31
    m.face([root-side,root+side,tip],13,0)
  if harv:return m
  stems=14 if master else 6 if near else 3 if mid or far else 2
  if juv:stems=2
  for k in range(stems):
   a=k*2.399;h=H*(.71+.27*(k%4)/3);q=node(.008,a,R*.10);tip=node(h,a,R*.44)
   tube([q,q.lerp(tip,.52),tip],[H*.014,H*.010,H*.0035],0,4 if master or near else 3)
   if dead:continue
   groups=5 if master else 3 if near else 2
   cards=4 if master else 3 if near else 2
   for j in range(groups):
    c=q.lerp(tip,.32+.67*j/max(1,groups-1))
    for kk in range(cards):
     b=a+kk*TAU/cards+j*.87;card(c+node(.01,b,R*.21),b,R*.54,H*.28,0 if state=='mature' else 10)
  return m
 if i==1:
  # Artichoke: upright large deeply cut silver-green leaf lobes, raised
  # spherical edible flower bud made of overlapping individual bracts.
  root=node(.008);h=H*(.13 if harv else .83);tr=H*.041
  tube([root,node(h*.55),node(h)],[tr,tr*.78,tr*.49],1,8 if master else 5 if near else 4)
  if harv:return m
  n=18 if master else 8 if near else 5 if mid else 4
  if juv:n=5
  for k in range(n):
   a=k*2.399;t=k%3/2;q=node(H*(.06+.22*t),a,R*.05);tip=node(H*(.29+.33*t),a,R*(.91-.20*t))
   tube([q,q.lerp(tip,.28)],[R*.025,R*.014],1,3)
   if not dead:blade(m,q.lerp(tip,.17),tip,R*.54,9 if master else 5 if near else 3 if mid else 1,1,'lobed',.15)
  if state!='mature':return m
  buds=3 if master else 1
  for j in range(buds):
   a=j*2.399;c=node(H*(.79-.09*j),a,R*(.09+.23*j));rr=R*(.24 if j==0 else .18)
   m.fruit(c,rr,rr,rr*.99,1,12 if master else 8 if near else 5 if mid else 4)
   rings=6 if master else 3 if near else 2
   around=13 if master else 8 if near else 5 if mid else 4
   for l in range(rings):
    t=l/max(1,rings-1);z=rr*(-.74+1.33*t);rad=rr*math.sqrt(1-(z/rr)**2)
    for k in range(around):
     b=a+k*TAU/around+l*PI/around;budbract(m,c,rad*.98,z,b,rr*(.54-.14*t),13 if l==rings-1 else 1)
  return m
 if i==2:
  # Celery: many pale upright fleshy ribbed petioles ending in dissected
  # dark leaflets. Harvested state is cut stalk base, not an underground root.
  n=20 if master else 8 if near else 5 if mid else 4
  if juv:n=4
  if harv:n=4
  for k in range(n):
   a=k*2.399;h=H*(.66+.32*(k%4)/3);q=node(.005,a,R*.075);p=node(h*.53,a,R*.18);tip=node(h,a,R*(.48-.14*(k%2)))
   if harv:p=node(H*.06,a,R*.08);tip=node(H*.09,a,R*.12)
   tr=R*.061;ps=[q,p,tip]
   tube(ps,[tr,tr*.81,tr*.38],2,7 if master else 5 if near else 4 if mid else 3)
   if dead or harv:continue
   groups=3 if master else 2 if near or mid else 1
   cards=5 if master else 4 if near else 3 if mid else 2
   for j in range(groups):
    c=p.lerp(tip,.46+.54*j/max(1,groups-1))
    for kk in range(cards):
     b=a+kk*TAU/cards+j*.92;card(c+node(.01,b,R*.17),b,R*.64,H*.38,2 if state=='mature' else 12)
  return m
 if i==3:
  # Rhubarb thick rose-red fleshy petioles and enormous crinkled heart-shaped
  # leaf blades with radial veins, not a celery recolor.
  n=16 if master else 8 if near else 5 if mid else 4
  if juv:n=3
  if harv:n=3
  for k in range(n):
   a=k*2.399;h=H*(.43+.41*(k%4)/3);root=node(.006,a,R*.07);q=node(h*.64,a,R*.25);p=node(h,a,R*(.45+.17*(k%2)))
   if harv:q=node(H*.05,a,R*.10);p=node(H*.09,a,R*.13)
   tr=R*.047;tube([root,q,p],[tr,tr*.82,tr*.64],3,7 if master else 5 if near else 4)
   if dead or harv:continue
   # Palm-like heart leaf, wrinkled edge and surface radial veins.
   u=V((math.cos(a),math.sin(a),.10));v=V((-math.sin(a),math.cos(a),.03));L=R*.78;w=R*.49;center=p+u*L*.37+V((0,0,R*.055))
   N=30 if master else 14 if near else 9 if mid else 7
   edge=[]
   for j in range(N):
    ang=j*TAU/N;rr=1+.08*math.cos(j*2.7)
    X=math.cos(ang)*L*.53;Y=math.sin(ang)*w
    if X<-.12*L:X*=.80
    if abs(math.sin(ang))<.18 and X<0:X*=.53
    edge.append(center+u*X*rr+v*Y*rr+V((0,0,w*.11*math.sin(j*2.1))))
   center+=V((0,0,w*.09))
   for j in range(N):m.face([center,edge[j],edge[(j+1)%N]],12,0,[(.5,.5),(.5+.47*math.cos(j*TAU/N),.5+.47*math.sin(j*TAU/N)),(.5+.47*math.cos((j+1)*TAU/N),.5+.47*math.sin((j+1)*TAU/N))])
  return m
 if i in (4,5,9):
  # Triticale thick tapered wheat-rye hybrid ears with awns; fonio slender
  # fingerlike compound panicle; timothy dense compact cylindrical flower head.
  n=15 if master else 6 if near else 4 if mid else 3
  if juv:n=3
  if harv:n=3
  for k in range(n):
   a=k*2.399;h=H*(.68+.30*(k%5)/4);root=node(.005,a,R*.10);q=node(h*.51,a,R*.17);top=node(h*.85,a,R*(.27 if i!=5 else .34))
   if harv:q=node(H*.048,a,R*.11);top=node(H*.10,a,R*.14)
   tr=H*(.009 if i==5 else .013);tube([root,q,top],[tr,tr*.64,tr*.40],13 if i==4 and state=='mature' else i,5 if master else 3)
   if harv or dead:continue
   leaves=6 if master else 3 if near else 2 if mid or far else 1
   for j in range(leaves):
    t=.18+.69*j/max(1,leaves-1);p=root.lerp(top,t);b=a+j*2.399;tip=p+node(H*(.14-.06*t),b,R*(.61 if i!=5 else .52))
    blade(m,p,tip,R*(.09 if i!=5 else .06),5 if master else 3 if near else 1,13 if i==4 and state=='mature' else i,'lance',.19)
   if state!='mature':continue
   p=top
   if i==4:
    # Triticale elongated spike with overlapping paired spikelets + short awns.
    L=H*.18;end=p+node(L,a,R*.03);tube([p,end],[tr*.57,tr*.39],13,3)
    cnt=15 if master else 7 if near else 4 if mid else 3
    for j in range(cnt):
     t=(j+.5)/cnt;z=p.lerp(end,t);b=a+PI*j;rad=R*.083*(.68+.32*math.sin(PI*t))
     for side in (-1,1):
      aa=b+side*.70;c=z+node(.002,aa,rad*.73);tip=c+node(L*.13,aa,rad*.41)
      blade(m,c,tip,rad*.94,3 if master else 1,13,'oval',.10)
      if master or near:
       endawn=tip+node(L*.15,aa,rad*.40);v=V((-math.sin(aa),math.cos(aa),0))*rad*.08
       m.face([tip-v,tip+v,endawn],13,0)
   elif i==5:
    # Fonio seed head is a spray of 3–5 fingerlike racemes, not a wheat ear.
    branches=6 if master else 4 if near else 3 if mid else 2
    for j in range(branches):
     b=a+j*TAU/branches;q=p+node(H*.115,b,R*.37);tube([p,q],[tr*.51,tr*.23],5,3)
     cnt=13 if master else 5 if near else 3 if mid else 2
     for l in range(cnt):
      f=(l+.35)/cnt;c=p.lerp(q,f);side=V((-math.sin(b),math.cos(b),0));tip=c+node(H*.027,b,R*.021)
      m.face([c-side*R*.017,c+side*R*.017,tip],13,0)
   else:
    # Timothy's cylindrical compact rough green-brown inflorescence (not
    # multi-finger fonio nor broad triticale kernels).
    c=p+node(H*.075,a,R*.018);rr=R*.075;L=H*.15
    tube([p,c,c+node(L*.43)],[rr*.66,rr,rr*.57],13,10 if master else 6 if near else 4)
    if master:
     for j in range(36):
      t=(j+.5)/36;b=j*2.399;q=p+node(L*t,b,rr*.84);tip=q+node(L*.045,b,rr*.34);v=V((-math.sin(b),math.cos(b),0))*rr*.12;m.face([q-v,q+v,tip],13,0)
  return m
 # Forage legumes. Alfalfa upright shoot branches and purple racemes;
 # red clover larger leaflets/pink ovoid heads; white clover creeping
 # stolons, trifoliate chevron leaves and pale rounded heads.
 n=(14 if master else 6 if near else 4 if mid else 3) if i!=8 else (15 if master else 7 if near else 4 if mid else 3)
 if juv:n=3
 if harv:n=3
 for k in range(n):
  a=k*2.399;t=(k%4)/3;h=H*(.60+.37*t)
  if i==8:
   root=node(.009,a,R*.09);runner=node(.012,a,R*(.42+.22*t));tube([root,runner],[R*.018,R*.013],8,3);q=runner;tip=q+node(h,a,R*.08)
  else:
   root=node(.006,a,R*.09);q=node(h*.50,a,R*.24);tip=node(h,a,R*(.45 if i==6 else .36));tube([root,q],[H*.018,H*.011],i,4 if master else 3)
  if harv:tip=q+node(H*.055,a,R*.05)
  tube([q,tip],[H*.014,H*.006],i,5 if master else 3)
  if dead or harv:continue
  leaves=7 if master else (3 if i==7 else 2) if near else 2
  if far and i in (7,8) and k>0:leaves=1
  for j in range(leaves):
   f=.17+.78*j/max(1,leaves-1);p=q.lerp(tip,f);b=a+j*2.399;L=R*(.40 if i==6 else .43 if i==7 else .37);w=R*(.16 if i==6 else .24 if i==7 else .22)
   pet=p+node(H*.025,b,R*.14);tube([p,pet],[R*.014,R*.008],i,3)
   for k2 in range(3):
    aa=b+(k2-1)*1.03;c=pet+node(H*.025,aa,L*(.79 if k2!=1 else 1))
    blade(m,pet,c,w,4 if master else 2 if near else 1,i,'oval',.12)
  if state=='mature' and k%2==0:
   c=tip+node(H*.055,a,R*.03)
   if i==6:
    # Purple alfalfa florets in a short raceme rather than clover sphere.
    cnt=12 if master else 4 if near else 3 if mid else 2
    for j in range(cnt):
     aa=j*2.399;p=c+node(H*.016*j,aa,R*.055)
     if master or near:m.fruit(p,R*.049,R*.045,H*.027,10,5 if master else 4)
     else:
      u=V((math.cos(aa),math.sin(aa),.24));v=V((-math.sin(aa),math.cos(aa),0));rr=R*.06
      m.face([p-v*rr*.5,p+v*rr*.5,p+u*rr+node(H*.02)],10,0);m.face([p,p+v*rr*.6+node(H*.024),p+u*rr],10,0)
   elif i==7:sphere_head(m,c,R*.16,H*.09,11,11,master,near,mid)
   else:sphere_head(m,c,R*.154,H*.13,15,15,master,near,mid)
 return m

root=scene.collection;collection=bpy.data.collections.new('OriginFall flora exterior source');root.children.link(collection)
records=[];export_objs=[];masters=[]
for i,(name,resource,shape,H,R,bark,tile) in enumerate(DATA):
 aid=f'PLT-{IDS[i]:06}';col=bpy.data.collections.new(aid+' '+name);collection.children.link(col)
 pos=(i%5*16,i//5*16,0)
 rec={'id':aid,'name':name,'resource_reference':resource,'archetype':shape,'source':'docs/ecology/botany/originfall_plants_trees_crops_ecology_master_catalog_001_PLT_000001_000293.md.gz','source_sha':'0fdc1e4257db5b5e72108b595c32b13d5cc95318','scope':'Representative common-name visual archetype, not calibrated species statistics. Mature primary only. Juvenile, harvested and dead variants visual, not simulated. Distinct field grains, forage legumes and edible vegetables; common-name taxa/cultivar parameters pending. Actual closed spear, bud, seed head or stalk forms where required; no underground simulation.','lods':{},'states':{}}
 for lod in ['MASTER','R0','R1','R2']:
  obj=create(i,lod).obj(aid+'_'+lod,col,pos if lod=='MASTER' else (0,0,0));obj['asset_id']=aid;obj['tier']=lod;obj.data.calc_loop_triangles();rec['lods'][lod]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)}
  if lod=='MASTER':masters.append(obj)
  else:export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 for state in ['seedling','harvested','dead']:
  obj=create(i,'R1',state).obj(aid+'_'+state,col,(0,0,0));obj['asset_id']=aid;obj['state']=state;obj.data.calc_loop_triangles();rec['states'][state]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)};export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Field_Forage_Vegetable_Flora_023.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
g=out/'Field_Forage_Vegetable_Flora_023.glb';bpy.ops.export_scene.gltf(filepath=str(g),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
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
  pt=base+V((0,0,master.dimensions.z*.49));cam.location=pt+V((span*.75,-span,span*(.90 if IDS[i] in (241,242,243,244,249) else .48)));aim(cam,pt);cam.data.ortho_scale=max(.35,span*1.35)
  scene.render.resolution_x=420 if label in ['MASTER','R0'] else 256;scene.render.resolution_y=scene.render.resolution_x;scene.cycles.samples=10 if label in ['MASTER','R0'] else 9
  scene.render.filepath=str(out/f'{aid}_{label}.png');bpy.ops.render.render(write_still=True);ob.hide_render=True
  if ob!=master:ob.location=(0,0,0)
(out/'manifest.json').write_text(json.dumps({'pack':'Field, Forage and Vegetable Flora 023','records':records,'blender':bpy.app.version_string,'notes':'Original exterior botanical architecture, two shared atlases; no gameplay or physical FPS measurement.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ['MASTER','R0','R1','R2']]) for r in records])
