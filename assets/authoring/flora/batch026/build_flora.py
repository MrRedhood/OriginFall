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
IDS=[273,274,275,276,277,278,279,280,281,282]
DATA=[
 ('Fern bracken',None,'bracken_fern',1.04,.81,0,0),
 ('Tree fern',None,'tree_fern',4.8,2.4,12,1),
 ('Horsetail',None,'horsetail',.68,.27,2,2),
 ('Clubmoss',None,'clubmoss',.22,.26,3,3),
 ('Arctic willow',None,'arctic_willow',.22,.48,12,4),
 ('Dwarf birch',None,'dwarf_birch',.57,.52,12,5),
 ('Arctic poppy',None,'arctic_poppy',.24,.16,6,6),
 ('Snow grass',None,'snow_grass',.49,.33,7,7),
 ('Edelweiss',None,'edelweiss',.22,.15,8,8),
 ('Moonleaf shrub',None,'moonleaf_shrub',.72,.62,12,9),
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
# Above-grade natural archetypes. Ferns/horsetail/clubmoss have spores,
# no fabricated flowers or fruit. Moonleaf is fictional; pale foliage only,
# not a gameplay light source or asserted medicinal efficacy.
def blade(m,root,tip,width,segments,tile,shape='lance',curv=.10):
 root,tip=V(root),V(tip);D=tip-root;lat=D.cross(V((0,0,1)))
 if lat.length<.001:lat=V((1,0,0))
 lat.normalize();norm=lat.cross(D).normalized();L=D.length
 if segments==1:
  c=root+D*.45+V((0,0,L*curv));m.face([root,c-lat*width*.50,tip,c],tile,0,[(.5,0),(0,.45),(.5,1),(.5,.45)]);m.face([root,c,tip,c+lat*width*.50],tile,0,[(.5,0),(.5,.45),(.5,1),(1,.45)]);return
 rows=[]
 for j in range(segments+1):
  t=j/segments;w=max(.001,width*math.sin(PI*t)**(.55 if shape in ('oval','ruffled','lobed') else .90))
  if shape=='ruffled':w*=.89+.11*math.cos(j*2.5)
  if shape=='lobed':w*=.65+.35*abs(math.sin(PI*t*4.5))
  c=root+D*t+V((0,0,L*curv*math.sin(PI*t)));edge=norm*w*.12
  rows.append((c-lat*w*.5+edge,c,c+lat*w*.5+edge))
 for j in range(segments):
  a,b=rows[j],rows[j+1];t=j/segments;T=(j+1)/segments
  m.face([a[0],b[0],b[1],a[1]],tile,0,[(0,t),(0,T),(.5,T),(.5,t)])
  m.face([a[1],b[1],b[2],a[2]],tile,0,[(.5,t),(.5,T),(1,T),(1,t)])
def petal(m,c,a,r,tile,n,cup):
 c=V(c);u=V((math.cos(a),math.sin(a),0));v=V((-math.sin(a),math.cos(a),0));rows=[]
 if n==1:
  root=c+u*r*.10;mid=c+u*r*.55+V((0,0,r*cup*.38));tip=c+u*r+V((0,0,r*cup))
  m.face([root,mid-v*r*.40,tip,mid],tile,0);m.face([root,mid,tip,mid+v*r*.40],tile,0);return
 for j in range(n+1):
  t=j/n;w=max(r*.015,r*.43*math.sin(PI*t)**.62)
  q=c+u*r*(.10+.90*t)+V((0,0,r*(.09*t+cup*t*t)))
  rows.append([q-v*w+V((0,0,w*.16)),q,q+v*w+V((0,0,w*.16))])
 for j in range(n):
  p,q=rows[j],rows[j+1];t=j/n;T=(j+1)/n
  m.face([p[0],q[0],q[1],p[1]],tile,0,[(0,t),(0,T),(.5,T),(.5,t)])
  m.face([p[1],q[1],q[2],p[2]],tile,0,[(.5,t),(.5,T),(1,T),(1,t)])
def create(i,lod,state='mature'):
 name,resource,shape,H,R,bark,tile=DATA[i];m=Mesh(273026+i*1043);rng=m.r
 master=lod=='MASTER';near=lod=='R0';mid=lod=='R1';far=lod=='R2';juv=state=='seedling';dead=state=='dead';harv=state=='harvested'
 if juv:H*=.31;R*=.31
 mat=14 if dead else i
 def node(z,a=0,r=0):return V((r*math.cos(a),r*math.sin(a),z))
 def tube(ps,rs,t=None,n=None):m.tube(ps,rs,14 if dead else (bark if t is None else t),n or (6 if master else 4 if near else 3))
 def card(c,a,w,h,idx,e=None,roll=True):
  if e is None:e=rng.uniform(.32,.89)
  u=V((math.cos(a),math.sin(a),.035));v=V((-math.sin(a)*math.sqrt(1-e*e),math.cos(a)*math.sqrt(1-e*e),e))
  if roll:
   ang=rng.uniform(-.55,.55);u,v=u*math.cos(ang)+v*math.sin(ang),v*math.cos(ang)-u*math.sin(ang)
  m.card(c,u,v,w,h,idx)
 if i in (0,1):
  # Bracken broad triangular tripinnate fronds on individual low stems;
  # tree fern tall fibrous caudex and spectacular crown of arching pinnate
  # fronds. Both spore-bearing, not flowering trees.
  if i==1:
   h=H*(.23 if harv else .69);r=R*.085
   tube([node(.008),node(h*.22,.3,R*.025),node(h*.63,.5,R*.037),node(h,.8,R*.04)],[r*1.10,r*.88,r*.76,r*.94 if not harv else r*.76],12,11 if master else 7 if near else 5 if mid else 4)
   root=node(h,.8,R*.04)
   if harv:return m
   if master or near:
    # Retained old stipe bases around trunk crown, fibrous not woody leaves.
    n=28 if master else 9
    for k in range(n):
     a=k*2.399;p=node(h*(.82+.17*(k%3)/2),a,r*.83);tip=p+node(-H*.055,a,r*.62);tube([p,tip],[r*.17,r*.08],12,4 if master else 3)
  else:root=node(.008)
  n=16 if master else 8 if near else 6 if mid else 5
  if juv:n=3
  if harv:n=3
  for k in range(n):
   a=k*2.399;t=k%4/3
   if i==0:
    q=node(.006,a,R*.08);h=H*(.55+.36*t);p=node(h*.72,a,R*.34);end=node(h,a,R*(.91-.21*t))
    if harv:p=node(H*.045,a,R*.12);end=node(H*.09,a,R*.14)
   else:
    q=root+node(.005,a,R*.065);h=H*.30;p=q+node(h*(.65+.22*t),a,R*.45);end=q+node(h*(.35+.40*t),a,R*(1.03-.14*t))
   tr=H*(.013 if i==0 else .006);tube([q,p,end],[tr,tr*.64,tr*.15],12 if i==1 else 0,5 if master or near else 3)
   if dead or harv:continue
   # One curved world-space frond surface on each real rachis, UV v
   # aligned along its growth direction. No tangential disc/clipped cards.
   segments=9 if master else 5 if near else 3 if mid else 2
   v=V((-math.sin(a),math.cos(a),.04));W=R*(.96 if i==0 else .63);control=p*2-(q+end)*.5;rows=[]
   for j in range(segments+1):
    f=j/segments;center=q*(1-f)**2+control*(2*f*(1-f))+end*f*f
    # Broad basal pinnae taper toward apex; texture also cuts exact leaflets.
    width=W*(.72+.28*math.sin(PI*f))*(1-.27*f)
    edge=V((0,0,width*.065))
    rows.append([center-v*width*.50+edge,center,center+v*width*.50+edge])
   for j in range(segments):
    x,y=rows[j],rows[j+1];f=j/segments;F=(j+1)/segments;idx=i if state=='mature' else i+10
    m.face([x[0],x[1],y[1],y[0]],idx,1,[(0,f),(.5,f),(.5,F),(0,F)])
    m.face([x[1],x[2],y[2],y[1]],idx,1,[(.5,f),(1,f),(1,F),(.5,F)])
  return m
 if i==2:
  # Equisetum-like jointed silica-rich culms and radiating whorls,
  # some fertile stems with strobili, never seed flowers.
  n=20 if master else 7 if near else 5 if mid else 3
  if juv:n=3
  if harv:n=3
  for k in range(n):
   a=k*2.399;h=H*(.65+.32*(k%4)/3);q=node(.005,a,R*.07);top=node(h,a,R*(.25+.11*(k%3)));tr=H*.019
   if harv:top=node(H*.08,a,R*.10)
   segments=10 if master else 4 if near or mid else 3
   # Jointed stem with faint pale collars, actual longitudinal bands.
   ps=[q.lerp(top,j/segments) for j in range(segments+1)];rs=[tr*(1-.48*j/segments) for j in range(segments+1)]
   tube(ps,rs,2,6 if master else 4 if near else 3)
   if dead or harv:continue
   whorls=8 if master else 3 if near else 2
   for j in range(whorls):
    t=.23+.66*j/max(1,whorls-1);p=q.lerp(top,t)
    if master or (near and j%2==0):tube([p-node(H*.006),p+node(H*.005)],[tr*(.96-.42*t),tr*(.94-.42*t)],13,6 if master else 4)
    count=13 if master else 4 if near else 3
    for kk in range(count):
     b=a+kk*TAU/count+j*.51;L=R*(.55-.26*t);tip=p+node(H*.04,b,L)
     # Very thin articulated branch; flat folded blade keeps silhouette in lower tier.
     blade(m,p,tip,H*.021,3 if master else 1,2,'lance',.025)
   if state=='mature' and k%4==0:m.fruit(top+node(H*.045),tr*.88,tr*.88,H*.06,13,8 if master else 5 if near else 4)
  return m
 if i==3:
  # Clubmoss creeping forked axes with dense fine microphylls and upright
  # yellow-green spore strobili, not bryophyte or flowering herb.
  n=16 if master else 7 if near else 4 if mid else 3
  if juv:n=3
  if harv:n=3
  for k in range(n):
   a=k*2.399;q=node(.004,a,R*.07);p=node(H*.09,a,R*(.44+.14*(k%3)));top=p+node(H*(.66+.26*(k%3)/2),a,R*.16)
   if harv:p=node(H*.04,a,R*.15);top=p+node(H*.06,a,R*.05)
   tube([q,p,top],[H*.030,H*.019,H*.007],3,5 if master else 3)
   if dead or harv:continue
   branches=12 if master else 5 if near else 3 if mid else 2
   for j in range(branches):
    f=.12+.82*j/max(1,branches-1);c=p.lerp(top,f);b=a+j*2.399;end=c+node(H*.14,b,R*.24)
    if master or near:
     tube([c,end],[H*.013,H*.004],3,3)
    # Small leaflets around fork, source may have additional actual teeth.
    for kk in range(9 if master else 4 if near else 3 if mid else 2):
     frac=(kk+.5)/(9 if master else 4 if near else 3 if mid else 2);q=c.lerp(end,frac);aa=b+(-1 if kk%2 else 1)*.91;tip=q+node(H*.045,aa,R*.06);side=V((-math.sin(aa),math.cos(aa),0))*R*(.025 if master else .036)
     m.face([q-side,q+side,tip],3,0)
   if state=='mature' and k%2==0:m.fruit(top+node(H*.086),H*.042,H*.042,H*.105,13,8 if master else 5 if near else 4)
  return m
 if i in (4,5,9):
  # Arctic willow prostrate ground-hugging shrub with narrow silver
  # oval leaves; dwarf birch compact short woody multi-stems and round
  # serrated foliage; Moonleaf fictional pale crescent leaf low shrub.
  n=15 if master else 7 if near else 4 if mid else 3
  if juv:n=3
  if harv:n=3
  for k in range(n):
   a=k*2.399;t=k%4/3;q=node(.007,a,R*.06)
   p=node(H*(.18 if i==4 else .42),a,R*(.46 if i==4 else .31));top=node(H*(.65+.30*t),a,R*(.84-.15*t if i==4 else .70-.17*t))
   if harv:p=node(H*.045,a,R*.15);top=node(H*.09,a,R*.22)
   tr=H*(.065 if i==4 else .034);tube([q,p,top],[tr,tr*.59,tr*.11],12,5 if master or near else 3)
   if dead or harv:continue
   groups=5 if master else 4 if near else 3
   cards=6 if master else 3 if near or mid else 2
   for j in range(groups):
    c=(q if i==4 else p).lerp(top,.15+.85*j/max(1,groups-1))
    for k2 in range(cards):
     b=a+k2*TAU/cards+j*.83;w=R*(.50 if i==4 else .58 if i==5 else .54);hh=H*(.84 if i==4 else .51 if i==5 else .61)
     card(c+node(.004,b,w*.11),b,w*(1.20 if far else 1),hh,i if state=='mature' else i+10,e=.39 if i==4 else None)
   if master and i in (4,5) and state=='mature' and k%3==0:
    for j in range(3):
     b=a+j*2.399;c=p.lerp(top,.48+.19*j)+node(H*.09,b,R*.061);m.fruit(c,R*.033,R*.033,H*.10,13,6)
  return m
 if i==6:
  # Arctic poppy basal deeply dissected leaves, separate upright slender
  # stems supporting yellow cup-shaped flowers (four rounded petals).
  n=18 if master else 9 if near else 6 if mid else 4
  if juv:n=3
  if harv:n=3
  for k in range(n):
   a=k*2.399;q=node(.005,a,R*.05);p=node(H*(.26+.16*(k%3)/2),a,R*(.62+.18*(k%2)))
   if harv:p=node(H*.055,a,R*.13)
   blade(m,q,p,R*.26,7 if master else 3 if near else 2 if mid else 1,mat,'lobed',.12)
  if state=='mature':
   stems=7 if master else 3 if near else 2 if mid else 1
   for k in range(stems):
    a=k*2.399;q=node(.005,a,R*.11);c=node(H*(.69+.24*(k%3)/2),a,R*.37);tube([q,q.lerp(c,.54),c],[R*.025,R*.019,R*.011],6,4 if master else 3)
    rr=R*.43
    for j in range(4):petal(m,c,a+j*TAU/4,rr,11,8 if master else 4 if near else 3 if mid else 2,.51)
    m.fruit(c+node(rr*.10),rr*.24,rr*.24,rr*.18,13,7 if master else 4)
    if master:
     for j in range(11):
      b=j*TAU/11;p=c+node(rr*.10,b,rr*.25);tip=p+node(rr*.15,b,rr*.07);tube([p,tip],[rr*.020,rr*.014],13,3)
  return m
 if i==7:
  # Alpine snow grass tuft with pale stiff arched narrow blades, sparse
  # golden panicles; no snow/environment mesh.
  n=32 if master else 14 if near else 9 if mid else 6
  if juv:n=5
  if harv:n=4
  for k in range(n):
   a=k*2.399;t=k%5/4;q=node(.004,a,R*.06);p=node(H*(.52+.35*t),a,R*(.58-.29*t))
   if harv:p=node(H*.07,a,R*.12)
   if dead:p=node(H*.27,a,R*.77)
   blade(m,q,p,R*.065,11 if master else 5 if near else 3 if mid else 2,mat,'lance',.22)
  if state=='mature':
   stems=14 if master else 6 if near else 4 if mid else 3
   for k in range(stems):
    a=k*2.399;q=node(.007,a,R*.07);p=node(H*(.79+.18*(k%3)/2),a,R*.23);tube([q,p],[H*.012,H*.007],7,5 if master else 3)
    cnt=8 if master else 4 if near else 2
    for j in range(cnt):
     b=a+j*2.399;f=(j+.5)/cnt;q=p+node(H*.018*j,b,R*.014);tip=q+node(H*.032,b,R*.08);side=V((-math.sin(b),math.cos(b),0))*R*.015
     m.face([q-side,q+side,tip],13,0)
  return m
 # Edelweiss woolly pale star bracts around yellow florets, small alpine
 # herb. Texture sheen and short fine bract edges—not snow or a fluffy sphere.
 n=13 if master else 7 if near else 5 if mid else 4
 if juv:n=3
 if harv:n=3
 for k in range(n):
  a=k*2.399;q=node(.004,a,R*.045);p=node(H*(.37+.27*(k%3)/2),a,R*.60)
  if harv:p=node(H*.075,a,R*.12)
  blade(m,q,p,R*.12,6 if master else 3 if near else 2 if mid else 1,mat,'lance',.12)
 if state=='mature':
  stems=6 if master else 3 if near else 2 if mid else 1
  for k in range(stems):
   a=k*2.399;p=node(H*(.74+.21*(k%3)/2),a,R*.36);tube([node(.006,a,R*.09),p],[R*.020,R*.012],8,4 if master else 3)
   rr=R*.37;nbr=12 if master else 9 if near else 7 if mid else 6
   for j in range(nbr):
    b=j*TAU/nbr;tip=p+node(rr*.12,b,rr*(.88+.12*(j%2)));blade(m,p,tip,rr*.36,5 if master else 2 if near else 1,15,'lance',.09)
   cnt=7 if master else 4 if near else 3 if mid else 2
   for j in range(cnt):
    b=j*2.399;c=p+node(rr*.07,b,rr*.27);m.fruit(c,rr*.155,rr*.155,rr*.10,13,6 if master else 4)
 return m

root=scene.collection;collection=bpy.data.collections.new('OriginFall flora exterior source');root.children.link(collection)
records=[];export_objs=[];masters=[]
for i,(name,resource,shape,H,R,bark,tile) in enumerate(DATA):
 aid=f'PLT-{IDS[i]:06}';col=bpy.data.collections.new(aid+' '+name);collection.children.link(col)
 pos=(i%5*16,i//5*16,0)
 rec={'id':aid,'name':name,'resource_reference':resource,'archetype':shape,'source':'docs/ecology/botany/originfall_plants_trees_crops_ecology_master_catalog_001_PLT_000001_000293.md.gz','source_sha':'0fdc1e4257db5b5e72108b595c32b13d5cc95318','scope':'Representative common-name visual archetype, not calibrated species statistics. Mature primary only. Juvenile, harvested and dead variants visual, not simulated. Distinct fern/spore-bearing, alpine tundra and fictional Moonleaf visual archetypes. Bracken and tree fern separate morphology, prostrate Arctic willow and dwarf birch unlike trees, no flowers on spore plants. Fictional pale Moonleaf foliage is representative art only; no fabricated night-light or herbal effects. No gameplay.','lods':{},'states':{}}
 for lod in ['MASTER','R0','R1','R2']:
  obj=create(i,lod).obj(aid+'_'+lod,col,pos if lod=='MASTER' else (0,0,0));obj['asset_id']=aid;obj['tier']=lod;obj.data.calc_loop_triangles();rec['lods'][lod]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)}
  if lod=='MASTER':masters.append(obj)
  else:export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 for state in ['seedling','harvested','dead']:
  obj=create(i,'R1',state).obj(aid+'_'+state,col,(0,0,0));obj['asset_id']=aid;obj['state']=state;obj.data.calc_loop_triangles();rec['states'][state]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)};export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Fern_Tundra_Moonleaf_Flora_026.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
g=out/'Fern_Tundra_Moonleaf_Flora_026.glb';bpy.ops.export_scene.gltf(filepath=str(g),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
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
  pt=base+V((0,0,master.dimensions.z*.49));cam.location=pt+V((span*.75,-span,span*(.90 if IDS[i] in (273,276,277,278,279,281,282) else .48)));aim(cam,pt);cam.data.ortho_scale=max(.35,span*1.35)
  scene.render.resolution_x=420 if label in ['MASTER','R0'] else 256;scene.render.resolution_y=scene.render.resolution_x;scene.cycles.samples=10 if label in ['MASTER','R0'] else 9
  scene.render.filepath=str(out/f'{aid}_{label}.png');bpy.ops.render.render(write_still=True);ob.hide_render=True
  if ob!=master:ob.location=(0,0,0)
(out/'manifest.json').write_text(json.dumps({'pack':'Fern, Tundra and Moonleaf Flora 026','records':records,'blender':bpy.app.version_string,'notes':'Original exterior botanical architecture, two shared atlases; no gameplay or physical FPS measurement.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ['MASTER','R0','R1','R2']]) for r in records])
