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
IDS=[203,206,208,209,211,212,217,214,215,216]
DATA=[
 ('Moringa',None,'moringa',6.8,2.75,12,0),
 ('Avocado tree',None,'avocado',9.0,4.2,12,1),
 ('Papaya plant',None,'papaya',4.7,1.42,2,2),
 ('Dragon fruit cactus',None,'dragon_fruit',2.1,1.03,3,3),
 ('Saguaro cactus',None,'saguaro',7.6,1.48,4,4),
 ('Agave',None,'agave',1.3,1.10,5,5),
 ('Gorse',None,'gorse',1.74,1.22,12,6),
 ('Creosote bush',None,'creosote',1.40,1.10,12,7),
 ('Sagebrush',None,'sagebrush',.95,.88,12,8),
 ('Heather',None,'heather',.52,.52,12,9),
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
# Original botanical forms. Thick cactus/succulent meshes are opaque geometry.
def ridged_tube(m,ps,radii,tile,n=12,ribs=6,depth=.18):
 ps=[V(x) for x in ps];rings=[]
 for j,p in enumerate(ps):
  axis=(ps[min(len(ps)-1,j+1)]-ps[max(0,j-1)]).normalized();u=axis.cross(V((0,0,1)))
  if u.length<.04:u=axis.cross(V((0,1,0)))
  u.normalize();v=axis.cross(u).normalized();ring=[]
  for k in range(n):
   a=k*TAU/n;rr=radii[j]*(1+depth*math.cos(a*ribs))
   ring.append(p+rr*(u*math.cos(a)+v*math.sin(a)))
  rings.append(ring)
 for j in range(len(ps)-1):
  for k in range(n):
   q=(k+1)%n;m.face([rings[j][k],rings[j][q],rings[j+1][q],rings[j+1][k]],tile,0,[(0,j/(len(ps)-1)),(1,j/(len(ps)-1)),(1,(j+1)/(len(ps)-1)),(0,(j+1)/(len(ps)-1))])
 m.face(list(reversed(rings[0])),tile,0);m.face(rings[-1],tile,0)
def succulent(m,root,angle,L,W,arch,bend,tile,segments,teeth=False):
 # Solid tapered cross-section. Thick leaf with convex belly, center ridge and
 # distinct curvature/serration. No flat plane substitution.
 root=V(root);u=V((math.cos(angle),math.sin(angle),0));v=V((-math.sin(angle),math.cos(angle),0))
 rows=[]
 for j in range(segments+1):
  t=j/segments;w=max(W*.015,W*(math.sin(PI*(.17+.83*t))**.69))*.5
  c=root+u*L*(t*(.78+(.18 if teeth else .08)*t))+V((0,0,L*(arch*math.sin(PI*t*.78)+bend*t)))
  thick=max(W*.012,W*(.095 if teeth else .073)*(1-t)**.62)
  rows.append([c-v*w,c+V((0,0,thick)),c+v*w,c+V((0,0,-thick*.72))])
 for j in range(segments):
  for k in range(4):
   q=(k+1)%4;m.face([rows[j][k],rows[j][q],rows[j+1][q],rows[j+1][k]],tile,0,[(k/4,j/segments),((k+1)/4,j/segments),((k+1)/4,(j+1)/segments),(k/4,(j+1)/segments)])
 m.face(rows[0],tile,0);m.face(list(reversed(rows[-1])),tile,0)
 if teeth:
  for k in (0,2):
   for j in range(1,segments):
    a=rows[j][k];b=rows[j+1][k];m.face([a,b,a+v*(W*.07 if k==2 else -W*.07)+u*L*.025],13,0)
def create(i,lod,state='mature'):
 name,resource,shape,H,R,bark,tile=DATA[i];m=Mesh(203020+i*1097);rng=m.r
 master=lod=='MASTER';near=lod=='R0';mid=lod=='R1';far=lod=='R2';juv=state=='seedling';dead=state=='dead';harv=state=='harvested'
 if juv:H*=.30;R*=.30
 mat=14 if dead else i
 def node(z,a=0,r=0):return V((r*math.cos(a),r*math.sin(a),z))
 def tube(ps,rs,t=None,n=None):m.tube(ps,rs,14 if dead else (bark if t is None else t),n or (8 if master else 6 if near else 4 if mid else 3))
 def card(c,a,w,h,idx):
  e=rng.uniform(.35,.94);u=V((math.cos(a),math.sin(a),.04));v=V((-math.sin(a)*math.sqrt(1-e*e),math.cos(a)*math.sqrt(1-e*e),e))
  roll=rng.uniform(-.8,.8);u,v=u*math.cos(roll)+v*math.sin(roll),v*math.cos(roll)-u*math.sin(roll)
  m.card(c,u,v,w,h,idx)
 if i in (0,1):
  # Moringa sparse, delicate compound sprays and long thin pods. Avocado
  # heavier spreading scaffold, leathery foliage and pear-form fruits.
  h=H*(.09 if harv else .92);tr=H*(.028 if i==0 else .038)
  p=[node(.008),node(h*.30,.4,R*.06),node(h*.65,1.6,R*.10),node(h,.3,R*.11)]
  tube(p,[tr,tr*.73,tr*.41,tr*.12] if not harv else [tr,tr*.83,tr*.75,tr*.72])
  if harv:return m
  n=13 if master else 6 if near else 4 if mid else 3
  if juv:n=3 if i==0 else 2
  for k in range(n):
   a=k*2.399+.31;t=k/max(1,n-1);z=H*((.37 if i==0 else .29)+(.48 if i==0 else .52)*t);p=node(z,.5,R*.06)
   rr=R*(.55+.44*math.sin(PI*t)*(1-.22*t));q=node(z+H*.07,a,rr*.48);tip=node(min(H*.98,z+H*(.13 if i==0 else .17)),a,rr)
   tr2=tr*(.27-.12*t)
   tube([p,q,tip] if master or near else [p,tip],[tr2,tr2*.6,tr2*.15] if master or near else [tr2,tr2*.12],12,5 if master or near else 3)
   if dead:continue
   groups=5 if master else 4 if near else 3;cards=6 if master else (4 if i==1 else 3) if near else 3 if mid else 2
   if master:
    for j in range(3):
     b=a+(j-1)*.52;s=q.lerp(tip,.25+.18*j);end=s+node(H*.07,b,rr*.35);tube([s,end],[tr2*.30,tr2*.075],12,5)
   for j in range(groups):
    c=q.lerp(tip,.23+.77*j/max(1,groups-1))
    for k2 in range(cards):
     b=a+k2*TAU/cards+j*1.37;w=R*(.77 if i==0 else .91)*(1.35 if far else 1)
     card(c+node(.01,b,w*.15),b,w,R*(1.06 if i==0 else .83),i if state=='mature' else i+10)
  return m
 if i==2:
  # Papaya: unbranched ring-scarred trunk, crown of deeply lobed palmate blades
  # on distinct long hollow petioles, clustered fruits close to the upper trunk.
  h=H*(.12 if harv else .94);tr=R*.092
  tube([node(.01),node(h*.40,.4,R*.025),node(h*.82,.5,R*.06),node(h,.6,R*.06)],[tr*1.08,tr*.91,tr*.71,tr*.58],2,10 if master else 8 if near else 5 if mid else 4)
  if harv or dead:return m
  count=15 if master else 7 if near else 4 if mid else 3
  if juv:count=3
  for k in range(count):
   a=k*2.399;t=k/max(1,count-1);q=node(H*(.80+.12*t),a,R*.055);p=node(H*(.85+.09*t-.065*(k%2)),a,R*(.49+.21*(1-t)))
   tube([q,p],[R*.022,R*.012],11,5 if master else 3)
   # Deeply divided lobes arranged around palmate blade not a generic fan.
   u=V((math.cos(a),math.sin(a),.12));v=V((-math.sin(a),math.cos(a),.06));lobes=9 if master else 7 if near else 5 if mid else 5
   for j in range(lobes):
    b=a-PI*.82+j/(lobes-1)*PI*1.64;w=V((math.cos(b),math.sin(b),.06));lat=V((-math.sin(b),math.cos(b),0))
    LL=R*(.42+.11*math.cos((j/(lobes-1)-.5)*PI));c=p+w*LL*.53+V((0,0,R*.08));end=p+w*LL
    m.face([p,p+w*LL*.31-lat*LL*.24,c,end,p+w*LL*.31+lat*LL*.24],11,0)
  if state=='mature':
   n=14 if master else 6 if near else 3 if mid else 2
   for k in range(n):
    a=k*2.399;c=node(H*(.70+.095*(k%3)/2),a,R*.175)
    m.fruit(c,R*.112,R*.11,R*(.16+.035*(k%2)),13 if k%4==0 else 3,8 if master else 6 if near else 4)
  return m
 if i==3:
  # Dragon fruit cactus: climbing triangular ridged stems and pendulous
  # succulent branch segments, magenta scaly fruit; no fabricated support mesh.
  primary=6 if master else 4 if near else 3 if mid else 2
  if juv:primary=2
  for k in range(primary):
   a=k*2.399+.31;q=node(.005,a,R*.06);h=H*(.84+.13*(k%3)/2)
   p=node(h*.68,a,R*.18);c=node(h,a,R*.38);tip=node(h*.64,a,R*.93)
   if dead:h*=.75
   if harv:c=node(H*.24,a,R*.17);tip=node(H*.16,a,R*.38);p=node(H*.12,a,R*.12)
   ps=[q,q.lerp(p,.53),p,c,c.lerp(tip,.46),tip] if master else [q,p,c,tip] if near else [q,c,tip]
   radii=[R*(.094-.035*j/max(1,len(ps)-1)) for j in range(len(ps))]
   ridged_tube(m,ps,radii,mat,9 if master else 6,3,.34)
   if dead or harv:continue
   if master or near:
    for j in range(2 if master else 1):
     b=a+(-1 if j%2 else 1)*.75;root=p.lerp(c,.63+j*.21);end=root+node(-H*.36,b,R*.57)
     ridged_tube(m,[root,root+node(H*.04,b,R*.31),end],[R*.071,R*.064,R*.035],3,6,3,.34)
   if state=='mature' and (k%2==0 or master):
    fc=tip+V((0,0,-R*.075));m.fruit(fc,R*.150,R*.135,R*.20,10,10 if master else 7 if near else 5)
    if master or near:
     for j in range(5 if master else 3):
      aa=a+j*TAU/(5 if master else 3);u=V((math.cos(aa),math.sin(aa),0));v=V((-math.sin(aa),math.cos(aa),0))
      base=fc+u*R*.13+V((0,0,-R*.04));m.face([base-v*R*.038,base+u*R*.06,base+u*R*.025+V((0,0,R*.15)),base+v*R*.038],11,0)
  return m
 if i==4:
  # Tall ribbed columnar saguaro with elbow arms, no tree-leaf surrogate.
  h=H*(.20 if harv else 1);rr=R*.19
  n=28 if master else 16 if near else 10 if mid else 8;ribs=n//2
  zs=[.01,h*.28,h*.72,h*.93,h] if master or near else [.01,h*.65,h*.93,h]
  ps=[node(z,.4,R*.027*(z/h)) for z in zs];rs=[rr*.88,rr*1.02,rr*.93,rr*.81,rr*.24] if len(zs)==5 else [rr,rr*.96,rr*.75,rr*.22]
  ridged_tube(m,ps,rs,mat,n,ribs,.20)
  if harv or juv:return m
  # arms emerge at alternate heights, upward curving, with rounded ribbed tips.
  arms=4 if master else 3 if near else 2 if mid else 2
  for j in range(arms):
   a=j*2.399+.40;z=H*(.35+.145*j/max(1,arms-1));q=node(z,a,rr*.65);p=node(z+H*.035,a,R*.68);t=node(H*(.73+.10*(j%2)),a,R*.76)
   if dead:t=node(H*(.60+.08*(j%2)),a,R*.77)
   ps=[q,q.lerp(p,.55),p,p.lerp(t,.63),t] if master or near else [q,p,t]
   rr2=rr*(.60-.10*j/max(1,arms-1));rs=[rr2,rr2*.93,rr2*.83,rr2*.76,rr2*.19] if len(ps)==5 else [rr2,rr2*.83,rr2*.17]
   ridged_tube(m,ps,rs,mat,16 if master else 10 if near else 6 if mid else 5,8 if master else 5 if near else 3 if mid else 2,.14)
   if state=='mature' and master:m.fruit(t+V((0,0,rr2*.03)),rr2*.32,rr2*.32,rr2*.42,10,6)
  return m
 if i==5:
  # Agave broad blue-gray lance blades, three-dimensional folded cross-sections with actual thickness.
  teeth=i==6;n=30 if master else 12 if near else 8 if mid else 5
  if juv:n=5
  if harv:n=4
  layers=3
  for k in range(n):
   a=k*2.399;level=k%layers;t=level/2;q=node(.012,a,R*.035)
   L=R*(1.05-.22*t);W=R*((.32 if i==5 else .20)-.055*t)
   if harv:L*=.18
   arch=(.44+.34*t if i==5 else .52+.32*t);bend=(.07+.48*t if i==5 else .04+.26*t)
   if dead:arch*=.35;bend*=.30
   segs=12 if master else 5 if near else 3 if mid else 3
   if teeth:segs=12 if master else 4 if near else 3 if mid else 3
   succulent(m,q,a,L,W,arch,bend,mat,segs,teeth and not dead)
  return m
 # Creosote: widely separated woody branches and paired narrow waxy leaflets;
 # sagebrush is dense silver-gray lobed sprigs, heather low woody evergreen
 # with upright pink-lavender flower spikes at outer branching tips.
 n=15 if master else 7 if near else 4 if mid else 3
 if harv or juv:n=3
 for k in range(n):
  a=k*2.399;z=H*(.61+.35*(k%5)/4);root=node(.012,a,R*.07)
  if i==6:rh=R*(.53+.32*(k%3)/2);q=node(z*.57,a,rh*.30);tip=node(z,a,rh)
  elif i==7:rh=R*(.64+.29*(k%3)/2);q=node(z*.48,a,rh*.34);tip=node(z,a,rh)
  elif i==8:rh=R*(.64+.25*(k%3)/2);q=node(z*.53,a,rh*.45);tip=node(z,a,rh)
  else:rh=R*(.55+.33*(k%3)/2);q=node(z*.45,a,rh*.44);tip=node(z,a,rh)
  if harv:q=node(H*.07,a,R*.12);tip=node(H*.11,a,R*.20)
  tr=H*(.021 if i==7 else .016)
  tube([root,q,tip] if master or near else [root,tip],[tr,tr*.56,tr*.12] if master or near else [tr,tr*.12],12,5 if master or near else 3)
  if harv or dead:continue
  if i==6 and (master or near):
   # Real triangular sharp branch spurs on the exposed woody exterior.
   for j in range(6 if master else 2):
    aa=a+j*2.399;start=q.lerp(tip,.16+.70*j/max(1,(5 if master else 1)));v=V((math.cos(aa),math.sin(aa),.35));side=V((-math.sin(aa),math.cos(aa),0));length=H*.064
    m.face([start-side*H*.008,start+side*H*.008,start+v*length],11,0)
  groups=5 if master else 4 if near else 3
  cards=6 if master else 3
  for j in range(groups):
   c=q.lerp(tip,.12+.88*j/max(1,groups-1))
   for k2 in range(cards):
    b=a+k2*TAU/cards+j*.81
    w=R*(.57 if i==6 else .52 if i==7 else .66 if i==8 else .58);hh=H*(.48 if i==6 else .42 if i==7 else .50 if i==8 else .56)
    card(c+node(.006,b,w*.13),b,w*(1.15 if far else 1),hh*(1.15 if far else 1),i if state=='mature' else i+10)
 return m

root=scene.collection;collection=bpy.data.collections.new('OriginFall flora exterior source');root.children.link(collection)
records=[];export_objs=[];masters=[]
for i,(name,resource,shape,H,R,bark,tile) in enumerate(DATA):
 aid=f'PLT-{IDS[i]:06}';col=bpy.data.collections.new(aid+' '+name);collection.children.link(col)
 pos=(i%5*16,i//5*16,0)
 rec={'id':aid,'name':name,'resource_reference':resource,'archetype':shape,'source':'docs/ecology/botany/originfall_plants_trees_crops_ecology_master_catalog_001_PLT_000001_000293.md.gz','source_sha':'0fdc1e4257db5b5e72108b595c32b13d5cc95318','scope':'Representative common-name visual archetype, not calibrated species statistics. Mature primary only. Juvenile, harvested and dead variants visual, not simulated. Distinct tropical woody, succulent and shrub silhouettes; exact common-name taxa pending. Cactus and succulent forms use actual thick opaque geometry.','lods':{},'states':{}}
 for lod in ['MASTER','R0','R1','R2']:
  obj=create(i,lod).obj(aid+'_'+lod,col,pos if lod=='MASTER' else (0,0,0));obj['asset_id']=aid;obj['tier']=lod;obj.data.calc_loop_triangles();rec['lods'][lod]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)}
  if lod=='MASTER':masters.append(obj)
  else:export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 for state in ['seedling','harvested','dead']:
  obj=create(i,'R1',state).obj(aid+'_'+state,col,(0,0,0));obj['asset_id']=aid;obj['state']=state;obj.data.calc_loop_triangles();rec['states'][state]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)};export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Tropical_Arid_Shrub_Flora_020.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
g=out/'Tropical_Arid_Shrub_Flora_020.glb';bpy.ops.export_scene.gltf(filepath=str(g),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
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
  pt=base+V((0,0,master.dimensions.z*.49));cam.location=pt+V((span*.75,-span,span*(.90 if IDS[i] in (212,216,217) else .48)));aim(cam,pt);cam.data.ortho_scale=max(.35,span*1.35)
  scene.render.resolution_x=420 if label in ['MASTER','R0'] else 256;scene.render.resolution_y=scene.render.resolution_x;scene.cycles.samples=10 if label in ['MASTER','R0'] else 9
  scene.render.filepath=str(out/f'{aid}_{label}.png');bpy.ops.render.render(write_still=True);ob.hide_render=True
  if ob!=master:ob.location=(0,0,0)
(out/'manifest.json').write_text(json.dumps({'pack':'Tropical, Arid and Shrub Flora 020','records':records,'blender':bpy.app.version_string,'notes':'Original exterior botanical architecture, two shared atlases; no gameplay or physical FPS measurement.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ['MASTER','R0','R1','R2']]) for r in records])
