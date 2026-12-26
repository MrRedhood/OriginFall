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
IDS=[230,232,233,234,235,236,237,238,239,240]
DATA=[
 ('Basil',None,'basil',.58,.39,0,0),
 ('Oregano',None,'oregano',.47,.38,1,1),
 ('Coriander',None,'coriander',.63,.39,2,2),
 ('Parsley',None,'parsley',.39,.33,3,3),
 ('Dill',None,'dill',.86,.38,4,4),
 ('Chili pepper',None,'chili_pepper',.72,.43,5,5),
 ('Bell pepper',None,'bell_pepper',.79,.50,6,6),
 ('Broccoli',None,'broccoli',.60,.49,7,7),
 ('Cauliflower',None,'cauliflower',.48,.49,8,8),
 ('Brussels sprouts',None,'brussels_sprouts',.95,.40,9,9),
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
# Original above-grade vegetable and culinary herb geometry. Floret, pepper
# fruit and axillary bud meshes are true closed exteriors, never sprites.
def blade(m,root,tip,width,segments,tile,shape='lance',curv=.10):
 root,tip=V(root),V(tip);D=tip-root;lat=D.cross(V((0,0,1)))
 if lat.length<.001:lat=V((1,0,0))
 lat.normalize();norm=lat.cross(D).normalized();L=D.length
 if segments==1:
  c=root+D*.45+V((0,0,L*curv));m.face([root,c-lat*width*.50,tip,c],tile,0,[(.5,0),(0,.45),(.5,1),(.5,.45)]);m.face([root,c,tip,c+lat*width*.50],tile,0,[(.5,0),(.5,.45),(.5,1),(1,.45)]);return
 rows=[]
 for j in range(segments+1):
  t=j/segments;w=max(.001,width*math.sin(PI*t)**(.55 if shape in ('oval','ruffled') else .90))
  if shape=='ruffled':w*=.86+.14*math.cos(j*2.4)
  c=root+D*t+V((0,0,L*curv*math.sin(PI*t)));edge=norm*w*(.11+.03*math.sin(j*2.1))
  rows.append((c-lat*w*.5+edge,c,c+lat*w*.5+edge))
 for j in range(segments):
  a,b=rows[j],rows[j+1];t=j/segments;T=(j+1)/segments
  m.face([a[0],b[0],b[1],a[1]],tile,0,[(0,t),(0,T),(.5,T),(.5,t)])
  m.face([a[1],b[1],b[2],a[2]],tile,0,[(.5,t),(.5,T),(1,T),(1,t)])
def flower(m,c,r,tile,n=5):
 c=V(c)
 for j in range(n):
  a=j*TAU/n;u=V((math.cos(a),math.sin(a),0));v=V((-math.sin(a),math.cos(a),0))
  m.face([c+u*r*.10,c+u*r*.52-v*r*.26,c+u*r*.94-v*r*.20+V((0,0,r*.16)),c+u*r,c+u*r*.94+v*r*.20+V((0,0,r*.16)),c+u*r*.52+v*r*.26],tile,0)
def pepperfruit(m,c,a,R,H,tile,n,steps,chili):
 c=V(c);u=V((math.cos(a),math.sin(a),0));v=V((-math.sin(a),math.cos(a),0));rings=[]
 for j in range(steps+1):
  t=j/steps
  if chili:
   # Curved pendulous long, pointed pepper pod.
   rr=R*max(.045,(1-t)**.67*(.72+.39*math.sin(PI*t)));cent=c+u*H*(.33*t*t)+V((0,0,-H*t))
   lobes=0;depth=0
  else:
   # Sweet pepper shoulders and broad lobed bottom, thick external fruit wall.
   rr=R*(.63+.44*math.sin(PI*t*.94))*(1-.15*t);cent=c+u*H*.08*t+V((0,0,-H*t))
   lobes=4;depth=.12
  ring=[]
  for k in range(n):
   b=k*TAU/n;r=rr*(1+depth*math.cos(lobes*b));z=(H*.064*math.cos(4*b) if not chili and j==steps else 0)
   ring.append(cent+(u*math.cos(b)+v*math.sin(b))*r+V((0,0,z)))
  rings.append(ring)
 for j in range(steps):
  for k in range(n):
   q=(k+1)%n;m.face([rings[j][k],rings[j][q],rings[j+1][q],rings[j+1][k]],tile,0,[(0,j/steps),(1,j/steps),(1,(j+1)/steps),(0,(j+1)/steps)])
 m.face(list(reversed(rings[0])),tile,0);m.face(rings[-1],tile,0)
def create(i,lod,state='mature'):
 name,resource,shape,H,R,bark,tile=DATA[i];m=Mesh(230022+i*1019);rng=m.r
 master=lod=='MASTER';near=lod=='R0';mid=lod=='R1';far=lod=='R2';juv=state=='seedling';dead=state=='dead';harv=state=='harvested'
 if juv:H*=.31;R*=.30
 mat=14 if dead else i
 def node(z,a=0,r=0):return V((r*math.cos(a),r*math.sin(a),z))
 def tube(ps,rs,t=None,n=None):
  m.tube(ps,rs,14 if dead else (i if t is None else t),n or (6 if master else 4 if near else 3))
 def card(c,a,w,h,idx):
  e=rng.uniform(.36,.95);u=V((math.cos(a),math.sin(a),.08));v=V((-math.sin(a)*math.sqrt(1-e*e),math.cos(a)*math.sqrt(1-e*e),e))
  roll=rng.uniform(-.50,.50);u,v=u*math.cos(roll)+v*math.sin(roll),v*math.cos(roll)-u*math.sin(roll)
  m.card(c,u,v,w,h,idx)
 if i in (0,1):
  # Basil has fleshy broad opposite leaf pairs, oregano lower branching
  # subshrub with smaller oval leaves and scattered mauve inflorescences.
  n=12 if master else 5 if near else 3
  if juv:n=2
  if harv:n=3
  for k in range(n):
   a=k*2.399;h=H*(.67+.30*(k%4)/3);root=node(.007,a,R*.06);tip=node(h,a,R*(.34 if i==0 else .65))
   if harv:tip=node(H*.10,a,R*.14)
   tr=H*(.020 if i==0 else .016);tube([root,root.lerp(tip,.5),tip],[tr,tr*.65,tr*.25],i,5 if master else 3)
   if dead or harv:continue
   nleaf=7 if master else 4 if near else 3
   for j in range(nleaf):
    t=.16+.77*j/max(1,nleaf-1);q=root.lerp(tip,t)
    for side in (-1,1):
     aa=a+j*1.57+side*PI*.5;L=R*(.66 if i==0 else .42)*(1-.33*t)
     end=q+node(H*.055,aa,L)
     blade(m,q,end,R*(.36 if i==0 else .23)*(1-.25*t),5 if master else 4 if near else 2 if mid else 1,i,'oval',.13)
   if state=='mature' and (k%2==0 or master):
    # Basil white flower whorls vs oregano small terminal branching clusters.
    if i==0:
     p=tip+node(H*.09,a,R*.025);tube([tip,p],[tr*.45,tr*.20],i,3)
     count=7 if master else 3 if near else 2 if mid else 1
     for j in range(count):
      c=tip.lerp(p,(j+.5)/count)+node(0,j*2.399,R*.026)
      flower(m,c,R*.05,10,5 if master else 3)
    else:
     for j in range(3 if master else 2 if near else 1):
      aa=a+j*2.399;c=tip+node(H*.03,aa,R*.06);flower(m,c,R*.055,10,5 if master else 4)
  return m
 if i in (2,3,4):
  # Coriander lower lobed and upper threadlike leaves; curly parsley
  # separate compact tripinnate mound, dill sparse wispy filaments and
  # yellow compound umbels. Sprays on genuine 3D stems.
  n=(12 if master else 6 if near else 4 if mid else 3)
  if juv:n=2
  if harv:n=3
  for k in range(n):
   a=k*2.399;h=H*(.64+.32*(k%5)/4);root=node(.008,a,R*.06)
   q=node(h*.57,a,R*(.22 if i!=3 else .41));tip=node(h,a,R*(.67 if i==3 else .35 if i==4 else .51))
   if harv:q=node(H*.045,a,R*.11);tip=node(H*.10,a,R*.16)
   tr=H*(.014 if i!=3 else .02);tube([root,q,tip] if master or near else [root,tip],[tr,tr*.55,tr*.11] if master or near else [tr,tr*.12],i,4 if master or near else 3)
   if dead or harv:continue
   groups=5 if master else 3 if near else 2
   if i==3:groups=6 if master else 4 if near else 3 if mid else 2
   cards=5 if master else 3 if near or mid else 2
   for j in range(groups):
    c=q.lerp(tip,.12+.88*j/max(1,groups-1))
    for k2 in range(cards):
     b=a+k2*TAU/cards+j*.94
     w=R*(.54 if i==2 else .62 if i==3 else .33);hh=H*(.39 if i==2 else .67 if i==3 else .30)
     card(c+node(.005,b,w*.16),b,w*(1.13 if far else 1),hh*(1.15 if far else 1),i if state=='mature' else i+10)
   # Coriander white or cream umbels, dill yellow airy umbels, parsley
   # leaf crop has no mature seed stalk in this representative harvest form.
   if i in (2,4) and state=='mature' and k%2==0:
    count=12 if master else 4 if near else 2
    p=tip+node(H*(.22 if i==4 else .16),a,R*.06);tube([tip,p],[tr*.36,tr*.20],i,3)
    for j in range(count):
     b=j*TAU/count;rr=R*(.29 if i==4 else .19);end=p+node(H*.025,b,rr)
     tube([p,end],[R*.008,R*.004],i,3)
     flower(m,end,R*.053 if i==4 else R*.046,11 if i==4 else 10,5 if master else 3)
  return m
 if i in (5,6):
  # Distinct Capsicum crop groups: pointed pendulous red chili pod vs
  # large blocky sweet-pepper fruit with four lobes and shoulder ribs.
  root=node(.009);h=H*(.12 if harv else .83);tr=H*.029
  tube([root,node(h*.39,.4,R*.035),node(h*.72,.4,R*.07),node(h,.4,R*.09)],[tr,tr*.78,tr*.50,tr*.24],i,7 if master else 5 if near else 3)
  if harv:return m
  n=11 if master else 6 if near else 4 if mid else 3
  if juv:n=2
  for k in range(n):
   a=k*2.399;t=k/max(1,n-1);p=node(H*(.31+.46*t),a,R*.075);q=node(H*(.38+.46*t),a,R*.44);tip=node(H*(.58+.37*t),a,R*(.76-.20*t))
   rr=tr*.37*(1-.45*t)
   tube([p,q,tip] if master or near else [p,tip],[rr,rr*.58,rr*.13] if master or near else [rr,rr*.13],i,4 if master or near else 3)
   if dead:continue
   leaves=5 if master else 4 if near or far else 3
   for j in range(leaves):
    f=.28+.72*j/max(1,leaves-1);base=q.lerp(tip,f);b=a+j*2.399;end=base+node(H*.07,b,R*(.39 if i==5 else .48))
    blade(m,base,end,R*(.22 if i==5 else .32),5 if master else 3 if near else 1,i,'lance' if i==5 else 'oval',.14)
  if state=='mature':
   fruitn=11 if master and i==5 else 7 if master else 5 if near and i==5 else 3 if near else 2
   for k in range(fruitn):
    a=k*2.399;p=node(H*(.45+.28*(k%4)/3),a,R*(.35+.15*(k%2)));fp=p+node(-H*.067,a,R*.10)
    tube([p,fp],[tr*.33,tr*.20],i,3)
    nseg=10 if master and i==5 else 20 if master else 6 if near and i==5 else 12 if near else 5 if mid and i==5 else 6 if mid else 4
    st=7 if master else 4 if near else 2
    pepperfruit(m,fp,a,R*(.090 if i==5 else .19),H*(.28 if i==5 else .24),12 if i==5 else 13,nseg,st,i==5)
  return m
 # Brassica cultivar morphology: edible compact green broccoli flower heads,
 # ivory cauliflower curd inside protective leaves, axillary Brussels buds.
 if i in (7,8):
  h=H*(.09 if harv else .65 if i==7 else .48);tr=H*.064;root=node(.009);p=node(h)
  tube([root,node(h*.55),p],[tr,tr*.83,tr*.65],i,7 if master else 5 if near else 4)
  if harv:return m
  n=18 if master else 9 if near else 5 if mid else 4
  if juv:n=4
  for k in range(n):
   a=k*2.399;t=k%3/2;z=H*(.13+.20*t);q=node(z,a,R*.06)
   if i==7:tip=node(H*(.30+.18*t),a,R*(.82-.21*t));LL=R*.56
   else:tip=node(H*(.32+.39*t),a,R*(.90-.34*t));LL=R*.65
   tube([q,q.lerp(tip,.26)],[R*.026,R*.014],i,3)
   if not dead:blade(m,q.lerp(tip,.18),tip,LL,7 if master else 4 if near else 2 if mid else 1,9,'ruffled',.16 if i==8 else .10)
  if state!='mature':return m
  # Sculpted nested hemisphere of individually lobulated florets. White curd
  # is compact; broccoli has separated taller clustered branches.
  if i==7:
   n=49 if master else 19 if near else 7 if mid else 4
   if not master:m.fruit(node(H*.68),R*.37,R*.40,R*.17,7,8 if near else 5)
   for k in range(n):
    a=k*2.399;r=R*.33*math.sqrt(k/max(1,n-1));z=H*(.80-.13*(r/(R*.34))**2)
    c=node(z,a,r);rr=R*(.12 if master else .139 if near else .19 if mid else .225)
    m.fruit(c,rr,rr,rr*.82,7,7 if master else 5 if near else 4)
    if master:
     for j in range(4):
      aa=a+j*2.399;q=c+node(rr*.56,aa,rr*.58);m.fruit(q,rr*.39,rr*.39,rr*.35,7,5)
  else:
   n=53 if master else 18 if near else 7 if mid else 4
   if not master:m.fruit(node(H*.48),R*.37,R*.39,R*.17,15,8 if near else 5)
   for k in range(n):
    a=k*2.399;r=R*.31*math.sqrt(k/max(1,n-1));z=H*(.61-.08*(r/(R*.32))**2)
    c=node(z,a,r);rr=R*(.112 if master else .141 if near else .19 if mid else .235)
    m.fruit(c,rr,rr,rr*.76,15,7 if master else 5 if near else 4)
    if master:
     for j in range(4):
      aa=a+j*2.399;q=c+node(rr*.48,aa,rr*.48);m.fruit(q,rr*.38,rr*.38,rr*.32,15,5)
  return m
 # Brussels sprouts: tall stalk with real axillary leafy buds, terminal leaves.
 h=H*(.12 if harv else .88);tr=H*.045
 tube([node(.008),node(h*.40,.5,R*.045),node(h*.75,.5,R*.06),node(h,.5,R*.07)],[tr,tr*.84,tr*.71,tr*.48],9,8 if master else 6 if near else 4)
 if harv:return m
 n=18 if master else 8 if near else 5 if mid else 4
 if juv:n=4
 for k in range(n):
  a=k*2.399;t=k/max(1,n-1);p=node(H*(.22+.63*t),a,R*.07);tip=node(H*(.29+.67*t),a,R*(.82-.16*t))
  tube([p,p.lerp(tip,.35)],[R*.026,R*.012],9,3)
  if not dead:blade(m,p.lerp(tip,.25),tip,R*.42,6 if master else 3 if near else 2 if mid else 1,9,'ruffled',.12)
 if state=='mature':
  count=28 if master else 9 if near else 7 if mid else 5
  for k in range(count):
   a=k*2.399;t=k/max(1,count-1);c=node(H*(.20+.58*t),a,R*(.24-.04*t));rr=R*(.15-.027*t)
   m.fruit(c,rr,rr,rr*.92,8,8 if master else 5 if near else 4)
   if master or near:
    for j in range(4 if master else 2):
     aa=a+j*TAU/(4 if master else 2);start=c+node(-rr*.26,aa,rr*.45);tip=c+node(rr*.56,aa,rr*.48);blade(m,start,tip,rr*.65,3 if master else 2,9,'oval',.25)
 return m

root=scene.collection;collection=bpy.data.collections.new('OriginFall flora exterior source');root.children.link(collection)
records=[];export_objs=[];masters=[]
for i,(name,resource,shape,H,R,bark,tile) in enumerate(DATA):
 aid=f'PLT-{IDS[i]:06}';col=bpy.data.collections.new(aid+' '+name);collection.children.link(col)
 pos=(i%5*16,i//5*16,0)
 rec={'id':aid,'name':name,'resource_reference':resource,'archetype':shape,'source':'docs/ecology/botany/originfall_plants_trees_crops_ecology_master_catalog_001_PLT_000001_000293.md.gz','source_sha':'0fdc1e4257db5b5e72108b595c32b13d5cc95318','scope':'Representative common-name visual archetype, not calibrated species statistics. Mature primary only. Juvenile, harvested and dead variants visual, not simulated. Distinct culinary herbs and cultivated vegetable crop forms; common-name taxa or cultivar parameters pending. Fruit, flower heads and Brussels buds are closed or open exterior geometry as botanically applicable; no underground simulation.','lods':{},'states':{}}
 for lod in ['MASTER','R0','R1','R2']:
  obj=create(i,lod).obj(aid+'_'+lod,col,pos if lod=='MASTER' else (0,0,0));obj['asset_id']=aid;obj['tier']=lod;obj.data.calc_loop_triangles();rec['lods'][lod]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)}
  if lod=='MASTER':masters.append(obj)
  else:export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 for state in ['seedling','harvested','dead']:
  obj=create(i,'R1',state).obj(aid+'_'+state,col,(0,0,0));obj['asset_id']=aid;obj['state']=state;obj.data.calc_loop_triangles();rec['states'][state]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)};export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Culinary_Herb_Vegetable_Flora_022.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
g=out/'Culinary_Herb_Vegetable_Flora_022.glb';bpy.ops.export_scene.gltf(filepath=str(g),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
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
  pt=base+V((0,0,master.dimensions.z*.49));cam.location=pt+V((span*.75,-span,span*(.90 if IDS[i] in (230,232,233,234,235,238,239) else .48)));aim(cam,pt);cam.data.ortho_scale=max(.35,span*1.35)
  scene.render.resolution_x=420 if label in ['MASTER','R0'] else 256;scene.render.resolution_y=scene.render.resolution_x;scene.cycles.samples=10 if label in ['MASTER','R0'] else 9
  scene.render.filepath=str(out/f'{aid}_{label}.png');bpy.ops.render.render(write_still=True);ob.hide_render=True
  if ob!=master:ob.location=(0,0,0)
(out/'manifest.json').write_text(json.dumps({'pack':'Culinary Herb and Vegetable Flora 022','records':records,'blender':bpy.app.version_string,'notes':'Original exterior botanical architecture, two shared atlases; no gameplay or physical FPS measurement.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ['MASTER','R0','R1','R2']]) for r in records])
