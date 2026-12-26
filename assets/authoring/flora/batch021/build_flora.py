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
IDS=[218,221,222,223,224,225,226,227,228,229]
DATA=[
 ('Sea buckthorn',None,'sea_buckthorn',2.5,1.40,12,0),
 ('Vanilla orchid',None,'vanilla_orchid',1.9,.62,1,1),
 ('Black pepper vine',None,'black_pepper',2.25,.74,2,2),
 ('Cinnamon tree',None,'cinnamon',7.0,2.75,3,3),
 ('Clove tree',None,'clove',8.6,2.80,4,4),
 ('Nutmeg tree',None,'nutmeg',9.1,3.65,5,5),
 ('Cardamom',None,'cardamom',1.85,.74,6,6),
 ('Ginger',None,'ginger',.95,.45,7,7),
 ('Turmeric',None,'turmeric',1.27,.59,8,8),
 ('Saffron crocus',None,'saffron_crocus',.21,.17,9,9),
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
# Exterior botanical forms: curved broadleaf surfaces, woody branches, distinct
# fruit/flower anatomy; growth uses no invisible resource or underground mesh.
def blade(m,root,tip,width,segments,tile,shape='lance',curv=.10):
 root,tip=V(root),V(tip);D=tip-root;lat=D.cross(V((0,0,1)))
 if lat.length<.001:lat=V((1,0,0))
 lat.normalize();norm=lat.cross(D).normalized();L=D.length
 if segments==1:
  c=root+D*.45+V((0,0,L*curv));m.face([root,c-lat*width*.50,tip,c],tile,0,[(.5,0),(0,.45),(.5,1),(.5,.45)]);m.face([root,c,tip,c+lat*width*.50],tile,0,[(.5,0),(.5,.45),(.5,1),(1,.45)]);return
 rows=[]
 for j in range(segments+1):
  t=j/segments;w=max(.001,width*math.sin(PI*t)**(.61 if shape in ('oval','heart') else .92))
  if shape=='heart':w*=1.34-.65*t
  if shape=='wavy':w*=.91+.09*math.cos(j*2.4)
  c=root+D*t+V((0,0,L*curv*math.sin(PI*t)));edge=norm*w*.12
  rows.append((c-lat*w*.5+edge,c,c+lat*w*.5+edge))
 for j in range(segments):
  a,b=rows[j],rows[j+1];t=j/segments;T=(j+1)/segments
  m.face([a[0],b[0],b[1],a[1]],tile,0,[(0,t),(0,T),(.5,T),(.5,t)])
  m.face([a[1],b[1],b[2],a[2]],tile,0,[(.5,t),(.5,T),(1,T),(1,t)])
def petal(m,c,r,a,tile,n=5,cup=.15):
 c=V(c);u=V((math.cos(a),math.sin(a),0));v=V((-math.sin(a),math.cos(a),0))
 # Rounded convex petal/tepal outline with a slightly raised distal edge.
 pts=[c+u*r*.07,c+u*r*.38-v*r*.26,c+u*r*.84-v*r*.31+V((0,0,r*cup)),c+u*r*1.02+V((0,0,r*cup*1.15)),c+u*r*.84+v*r*.31+V((0,0,r*cup)),c+u*r*.38+v*r*.26]
 m.face(pts,tile,0)
def create(i,lod,state='mature'):
 name,resource,shape,H,R,bark,tile=DATA[i];m=Mesh(218021+i*1009);rng=m.r
 master=lod=='MASTER';near=lod=='R0';mid=lod=='R1';far=lod=='R2';juv=state=='seedling';dead=state=='dead';harv=state=='harvested'
 if juv:H*=.27;R*=.28
 mat=14 if dead else i
 def node(z,a=0,r=0):return V((r*math.cos(a),r*math.sin(a),z))
 def tube(ps,rs,t=None,n=None):m.tube(ps,rs,14 if dead else (bark if t is None else t),n or (8 if master else 6 if near else 4 if mid else 3))
 def card(c,a,w,h,idx):
  e=rng.uniform(.40,.94);u=V((math.cos(a),math.sin(a),.05));v=V((-math.sin(a)*math.sqrt(1-e*e),math.cos(a)*math.sqrt(1-e*e),e))
  roll=rng.uniform(-.76,.76);u,v=u*math.cos(roll)+v*math.sin(roll),v*math.cos(roll)-u*math.sin(roll)
  m.card(c,u,v,w,h,idx)
 if i in (0,3,4,5):
  # Buckthorn: open multi-stemmed, thorned silver foliage, orange fruit clusters.
  # Cinnamon: low branched multistem crown and reddish bark; clove: upright
  # oval crown; nutmeg: broad layered tiered lateral scaffold.
  shrub=i==0;tr=H*(.019 if shrub else .031 if i==3 else .026 if i==4 else .034)
  if harv:
   tube([node(.01),node(H*.085),node(H*.12)],[tr,tr*.83,tr*.72],bark,6);return m
  if not shrub:
   tube([node(.01),node(H*.26,.5,R*.035),node(H*.67,1.5,R*.07),node(H*(.97 if i==4 else .90),.5,R*.08)],[tr,tr*.74,tr*.44,tr*.10])
   if i==3 and (master or near):
    tube([node(.01,2.5,R*.06),node(H*.36,2.5,R*.34),node(H*.72,2.5,R*.52)],[tr*.72,tr*.45,tr*.12],3,6 if master else 4)
  n=(17 if master else 7 if near else 4 if mid else 3) if shrub else (14 if master else 7 if near else 4 if mid else 3)
  if juv:n=3
  for k in range(n):
   a=k*2.399+.4;t=k/max(1,n-1)
   if shrub:
    p=node(.012,a,R*.07);rr=R*(.75+.22*(k%3)/2);tip=node(H*(.64+.34*(k%4)/3),a,rr);q=p.lerp(tip,.47)+node(H*.04,a,R*.10)
   elif i==3:
    p=node(H*(.21+.57*t),.5,R*.07);rr=R*(.76+.35*math.sin(PI*t));tip=node(min(H*.98,H*(.44+.51*t)),a,rr);q=p.lerp(tip,.5)+node(-H*.025,a,R*.035)
   elif i==4:
    p=node(H*(.32+.57*t),.5,R*.07);rr=R*(.73-.39*t+.16*math.sin(PI*t));tip=node(min(H*.99,H*(.48+.49*t)),a,rr);q=p.lerp(tip,.52)+node(-H*.02,a,R*.035)
   else:
    p=node(H*(.29+.49*t),.5,R*.06);rr=R*(.96+.20*math.sin(PI*t)-.35*t);tip=node(H*(.48+.45*t),a,rr);q=p.lerp(tip,.56)+node(-H*.035,a,R*.07)
   rr2=tr*(.89 if shrub else .31-.15*t)
   tube([p,q,tip] if master or near else [p,tip],[rr2,rr2*.62,rr2*.10] if master or near else [rr2,rr2*.12],bark,5 if master or near else 3)
   if dead:continue
   if master:
    for j in range(3):
     b=a+(j-1)*.69;start=q.lerp(tip,.18+.29*j);end=start+node(H*.07,b,rr*.35);tube([start,end],[rr2*.31,rr2*.06],bark,5)
   if shrub and (master or near):
    for j in range(4 if master else 2):
     b=a+j*2.399;start=q.lerp(tip,.15+.70*j/(3 if master else 1));side=V((-math.sin(b),math.cos(b),0))
     m.face([start-side*H*.005,start+side*H*.005,start+node(H*.034,b,H*.05)],12,0)
   groups=5 if master else 4 if near or far else 3
   cards=7 if master else 3 if near or mid else 2
   for j in range(groups):
    c=q.lerp(tip,.16+.84*j/max(1,groups-1))
    for k2 in range(cards):
     b=a+k2*TAU/cards+j*.84
     w=R*(.60 if shrub else .79 if i==3 else .76 if i==4 else .87)
     hh=H*(.41 if shrub else .29 if i==3 else .36 if i==4 else .24)
     card(c+node(.007,b,w*.15),b,w*(1.20 if far else 1),hh*(1.15 if far else 1),i if state=='mature' else i+10)
  return m
 if i in (1,2):
  # Climbing plants wrapped around the axis of an external support (not included).
  # Vanilla orchids have thicker elongated leaves and aerial roots, green long pods;
  # pepper vines have heart-shaped glossy leaves, dense pendant peppercorn racemes.
  n=3 if master else 2 if near or i==1 else 1
  if juv:n=1
  for k in range(n):
   segs=12 if master else 8 if near else 6 if mid else 4
   ps=[node(H*j/segs*(.88+.09*k),k*2.399+j*.75,R*(.18+.05*math.sin(j*1.2))) for j in range(segs+1)]
   if harv:ps=[node(.01),node(H*.15,.6,R*.18)]
   tube(ps,[R*(.033-.014*j/max(1,len(ps)-1)) for j in range(len(ps))],i,5 if master else 4 if near else 3)
   if dead or harv:continue
   leaves=12 if master else 7 if near else 5 if mid else 4
   if i==2 and not master and not near:leaves=6
   for j in range(leaves):
    f=.12+.82*j/max(1,leaves-1);pp=ps[min(segs,int(f*segs))];a=k*2.399+j*2.399
    tip=pp+node(H*(.045 if i==1 else .027),a,R*(.82 if i==1 else .86));base=pp.lerp(tip,.18)
    # heart blade basal notch via folded lobed triangles; vanilla leathery oval.
    if i==1:
     blade(m,base,tip,R*.31,5 if master else 3 if near else 2 if mid else 1,i,'oval',.14)
     if master or near:
      rt=pp+node(-H*.09,a+PI*.5,R*.06);tube([pp,rt],[R*.013,R*.005],12,3)
    else:
     u=(tip-base).normalized();v=u.cross(V((0,0,1))).normalized();w=R*.40
     edge=[base,base-u*w*.12-v*w*.27,base+u*w*.22-v*w*.50,base+u*(tip-base).length*.49-v*w*.44,tip,base+u*(tip-base).length*.49+v*w*.44,base+u*w*.22+v*w*.50,base-u*w*.12+v*w*.27];c=(base+tip)*.5+V((0,0,w*.13))
     for l in range(8):m.face([c,edge[l],edge[(l+1)%8]],i,0)
    if state=='mature' and j%3==1 and (not far or i==1 or j==1):
     if i==1:
      # Long hanging vanilla pods, separate waxy orchid flowers.
      for l in range(3 if master else 2 if near else 1):
       root=base+node(.01,a+l*.45,R*.095);end=root+node(-H*.16,a+l*.45,R*.07)
       tube([root,root.lerp(end,.53)+node(.02,a,R*.02),end],[R*.032,R*.026,R*.012],13,5 if master else 3)
      if (master or near) and j%2==1:
       c=base+node(H*.02,a,R*.14)
       for l in range(5):petal(m,c,R*.19,a+l*TAU/5,15,cup=.12)
       petal(m,c,R*.15,a+PI*.5,13,cup=.42)
     else:
      root=base+node(.001,a,R*.06);end=root+node(-H*.16,a,R*.02)
      tube([root,end],[R*.016,R*.010],2,3)
      balls=11 if master else 6 if near else 4 if mid else 3
      for l in range(balls):
       p=root.lerp(end,(l+.5)/balls)+node(0,l*2.399,R*.032)
       # Distinct berry bead chains. Far uses fewer actual beads, not sprite.
       m.fruit(p,R*.041,R*.041,R*.027,13,6 if master else 4)
  return m
 if i in (6,7,8):
  # Leaf sheaths and rhythm differ: cardamom tall broad arching blades with
  # basal flowering panicles; ginger narrow lance leaves on alternating stems;
  # turmeric broad wavy leaves and upright pink/green bract spikes.
  n=(8 if master else 4 if near else 3 if mid else 2) if i!=7 else (9 if master else 5 if near else 3 if mid else 2)
  if far and i in (6,8):n=3
  if juv:n=2
  if harv:n=3
  for k in range(n):
   a=k*2.399;h=H*(.69+.29*(k%4)/3);root=node(.01,a,R*.08);top=node(h,a,R*(.28 if i!=8 else .20))
   if harv:top=node(H*.08,a,R*.12)
   tr=H*(.014 if i==7 else .022)
   tube([root,root.lerp(top,.50),top],[tr,tr*.68,tr*.32],i,6 if master else 4 if near else 3)
   if dead or harv:continue
   leaves=(10 if master else 5 if near else 3 if mid else 3) if i==7 else (8 if master else 4 if near else 3 if mid else 2)
   for j in range(leaves):
    f=.22+.73*j/max(1,leaves-1);p=root.lerp(top,f);aa=a+(-1 if j%2 else 1)*(.55+j*.14)
    LL=R*(1.12 if i==6 else .85 if i==7 else 1.13)*(1-.27*f)
    q=p+node(H*.025,aa,R*.10);tip=q+node(H*(.12-.09*f if i==8 else .10-.08*f),aa,LL)
    tube([p,q],[tr*.40,tr*.25],i,3)
    W=R*(.34 if i==6 else .20 if i==7 else .66)
    blade(m,q,tip,W,7 if master else 4 if near else 2 if mid else 1,i,'wavy' if i==8 else 'lance',.18 if i==8 else .12)
  if state=='mature':
   if i==6:
    # Cardamom capsules on low, ground-level panicles beneath leafy shoots.
    count=5 if master else 3 if near else 2 if mid else 1
    for j in range(count):
     a=j*2.399;r=node(.013,a,R*.06);tip=node(H*.13,a,R*.65);tube([r,tip],[R*.022,R*.01],6,3)
     for k in range(6 if master else 3 if near else 2):
      p=r.lerp(tip,(k+.5)/(6 if master else 3 if near else 2));m.fruit(p,R*.075,R*.06,R*.065,13,6 if master else 4)
   elif i==7:
    # Ginger cone inflorescence, not rhizomes floating above soil.
    count=3 if master else 1
    for j in range(count):
     a=j*2.399;root=node(.01,a,R*.12);p=node(H*.55,a,R*.25);tube([root,p],[R*.025,R*.015],7,4)
     for k in range(9 if master else 5 if near else 3):
      q=p+node(H*.018*k,k*2.399,R*.044);m.fruit(q,R*.086,R*.086,H*.035,13 if k<4 else 10,5 if master else 4)
   else:
    # Turmeric pale green lower bracts with pink upper flower bracts.
    p=node(H*.73,.9,R*.17);tube([node(.01),p],[R*.035,R*.02],8,4)
    n=18 if master else 9 if near else 6 if mid else 4
    for j in range(n):
     a=j*2.399;root=p+node(H*.012*j,a,R*.012);tip=root+node(H*.045,a,R*(.18-.06*j/max(1,n-1)))
     blade(m,root,tip,R*.13,4 if master else 2 if near else 1,0 if j>=n*.56 else 13,'oval',.18)
  return m
 # Saffron: slender grass-like leaves and low purple six-tepal flowers,
 # vivid orange-red three stigmas form the harvestable organ.
 n=24 if master else 13 if near else 9 if mid else 6
 if juv:n=5
 if harv:n=4
 for k in range(n):
  a=k*2.399;root=node(.006,a,R*.05);tip=node(H*(.72+.23*(k%3)/2)*( .10 if harv else 1),a,R*(.36+.50*(k%4)/3))
  blade(m,root,tip,R*.036,7 if master else 3 if near else 2 if mid else 1,mat,'lance',.17)
 if state=='mature':
  flowers=5 if master else 3 if near else 2 if mid else 1
  for j in range(flowers):
   a=j*2.399;root=node(.006,a,R*.10);c=node(H*(.53+.18*(j%2)),a,R*.35);tube([root,c],[R*.025,R*.018],9,4 if master else 3)
   rr=R*.44
   for k in range(6):
    aa=a+k*TAU/6;u=V((math.cos(aa),math.sin(aa),0));v=V((-math.sin(aa),math.cos(aa),0));segments=8 if master else 4 if near else 2 if mid else 1
    # Petal center rises smoothly with a bowl-like folded cross-section.
    # Far one-span retains broad faceted silhouette.
    if segments==1:petal(m,c,rr,aa,10,cup=.80);continue
    rows=[]
    for j2 in range(segments+1):
     t=j2/segments;ww=max(rr*.015,rr*.40*math.sin(PI*t)**.62);q=c+u*rr*(.11+.83*t)+V((0,0,rr*(.20*t+.66*t*t)))
     rows.append([q-v*ww+V((0,0,ww*.21)),q,q+v*ww+V((0,0,ww*.21))])
    for j2 in range(segments):
     p,q=rows[j2],rows[j2+1];t=j2/segments;T=(j2+1)/segments
     m.face([p[0],q[0],q[1],p[1]],10,0,[(0,t),(0,T),(.5,T),(.5,t)])
     m.face([p[1],q[1],q[2],p[2]],10,0,[(.5,t),(.5,T),(1,T),(1,t)])
   for k in range(3):
    aa=a+k*TAU/3;tip=c+node(H*.18,aa,rr*.28);tube([c,tip],[R*.014,R*.010],11,3)
 return m

root=scene.collection;collection=bpy.data.collections.new('OriginFall flora exterior source');root.children.link(collection)
records=[];export_objs=[];masters=[]
for i,(name,resource,shape,H,R,bark,tile) in enumerate(DATA):
 aid=f'PLT-{IDS[i]:06}';col=bpy.data.collections.new(aid+' '+name);collection.children.link(col)
 pos=(i%5*16,i//5*16,0)
 rec={'id':aid,'name':name,'resource_reference':resource,'archetype':shape,'source':'docs/ecology/botany/originfall_plants_trees_crops_ecology_master_catalog_001_PLT_000001_000293.md.gz','source_sha':'0fdc1e4257db5b5e72108b595c32b13d5cc95318','scope':'Representative common-name visual archetype, not calibrated species statistics. Mature primary only. Juvenile, harvested and dead variants visual, not simulated. Distinct coastal shrub, spice tree, climbing vine, rhizomatous herb and crocus visual forms; common-name taxa pending. Climbing support is external, no underground rhizome assets or gameplay.','lods':{},'states':{}}
 for lod in ['MASTER','R0','R1','R2']:
  obj=create(i,lod).obj(aid+'_'+lod,col,pos if lod=='MASTER' else (0,0,0));obj['asset_id']=aid;obj['tier']=lod;obj.data.calc_loop_triangles();rec['lods'][lod]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)}
  if lod=='MASTER':masters.append(obj)
  else:export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 for state in ['seedling','harvested','dead']:
  obj=create(i,'R1',state).obj(aid+'_'+state,col,(0,0,0));obj['asset_id']=aid;obj['state']=state;obj.data.calc_loop_triangles();rec['states'][state]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)};export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Spice_Coastal_Herb_Flora_021.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
g=out/'Spice_Coastal_Herb_Flora_021.glb';bpy.ops.export_scene.gltf(filepath=str(g),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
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
  pt=base+V((0,0,master.dimensions.z*.49));cam.location=pt+V((span*.75,-span,span*(.90 if IDS[i] in (226,227,228,229) else .48)));aim(cam,pt);cam.data.ortho_scale=max(.35,span*1.35)
  scene.render.resolution_x=420 if label in ['MASTER','R0'] else 256;scene.render.resolution_y=scene.render.resolution_x;scene.cycles.samples=10 if label in ['MASTER','R0'] else 9
  scene.render.filepath=str(out/f'{aid}_{label}.png');bpy.ops.render.render(write_still=True);ob.hide_render=True
  if ob!=master:ob.location=(0,0,0)
(out/'manifest.json').write_text(json.dumps({'pack':'Spice, Coastal and Herb Flora 021','records':records,'blender':bpy.app.version_string,'notes':'Original exterior botanical architecture, two shared atlases; no gameplay or physical FPS measurement.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ['MASTER','R0','R1','R2']]) for r in records])
