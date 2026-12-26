"""Original Blender source and Android-target exterior flora meshes.
Ten resource-linked plant archetypes. No simulation/growth code, no gameplay.
"""
import bpy,math,random,json,sys,struct,hashlib
from mathutils import Vector
from pathlib import Path
TAU=math.tau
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
IDS=[31,32,33,35,36,37,38,39,40,41] # PLT34 is a shared beech harvest, not a duplicate mesh.
DATA=[
 ('Pine nut','pine_nut','tree_stone_pine',15.0,5.9,0,0),
 ('Hickory nut','hickory_nut','tree_hickory',16.2,4.0,2,1),
 ('Pecan','pecan','tree_pecan',17.3,6.0,1,2),
 ('Coconut','coconut','palm',12.1,3.3,3,3),
 ('Brazil nut','brazil_nut','tree_brazil',23.0,7.0,0,4),
 ('Cashew nut','cashew_nut','tree_cashew',7.2,3.8,1,5),
 ('Macadamia nut','macadamia_nut','tree_macadamia',8.7,3.3,2,6),
 ('Shea nut','shea_nut','tree_shea',10.2,5.1,0,7),
 ('Kola nut','kola_nut','tree_kola',10.4,3.5,1,8),
 ('Dandelion leaf','dandelion_leaf','dandelion',.34,.19,2,9),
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
  me=bpy.data.meshes.new(name);me.from_pydata(self.v,[],self.faces);me.update();me.materials.append(MATS[0]);me.materials.append(MATS[1])
  uv=me.uv_layers.new(name='AtlasUV')
  for f,m,c in zip(me.polygons,self.mat,self.uv):
   f.material_index=m;f.use_smooth=(m==0)
   for idx,uvc in zip(f.loop_indices,c):uv.data[idx].uv=uvc
  ob=bpy.data.objects.new(name,me);col.objects.link(ob);ob.location=loc;return ob
# Return botanical major branching and spray endpoints. One seeded architecture for all LOD.
def architecture(i,state='mature'):
 name,resource,shape,H,R,bark,tile=DATA[i];r=random.Random(52017+i*487);branches=[];clusters=[]
 def branch(ps,rs):branches.append((ps,rs))
 def add_cluster(p,scale,baseangle):
  clusters.append((V(p),scale,baseangle))
 if shape.startswith('tree'):
  trunks=2 if shape in ('tree_cashew','tree_shea') else 1
  for t in range(trunks):
   a=t*TAU/trunks+.3;off=V((math.cos(a)*.18 if trunks>1 else 0,math.sin(a)*.18 if trunks>1 else 0,0))
   trunkrad=H*(.115 if shape=='tree_baobab' else .050 if shape=='tree_oak' else .043 if trunks==1 else .026);tip=V((math.cos(a)*R*(.46 if shape=='tree_oak' else .27 if shape=='tree_chestnut' else .15 if shape=='tree_beech' else .25),math.sin(a)*R*(.46 if shape=='tree_oak' else .27 if shape=='tree_chestnut' else .15 if shape=='tree_beech' else .25),H*(.78 if shape=='tree_oak' else .94 if shape=='tree_beech' else .88)))
   mids=[off,off+V((.05,0,H*.25)),off+V((-.04,.08,H*.52)),tip]
   if shape=='tree_baobab':mids=[off,off+V((.05,0,H*.18)),off+V((-.13,.09,H*.46)),off+V((.14,-.12,H*.67)),tip]
   branch(mids,[trunkrad*.90,trunkrad*1.12,trunkrad*.85,trunkrad*.42,trunkrad*.07] if shape=='tree_baobab' else [trunkrad,trunkrad*.72,trunkrad*.43,trunkrad*.10])
   n=8 if shape=='tree_stone_pine' else 7 if shape in ('tree_brazil','tree_pecan') else 6 if trunks==1 else 3
   for j in range(n):
    ang=(j%4)*TAU/4+(j//4)*.55+r.uniform(-.19,.19) if shape in ('tree_column','tree_mango','tree_beech','tree_jackfruit') else j*TAU/n+t*1.13+r.uniform(-.20,.20)
    zz=H*(.33+(j//3)*.18+r.uniform(-.025,.025)) if shape!='tree_column' else H*(.32+(j//4)*.27+r.uniform(-.022,.022))
    if trunks>1:zz=H*(.30+j*.14)
    reach=R*(.85+r.uniform(-.14,.09))
    if shape=='tree_stone_pine':zz=H*(.61+j*.027);reach*=1.15
    if shape=='tree_hickory':zz=H*(.42+j*.072);reach*=.85-zz/H*.27
    if shape=='tree_pecan':zz=H*(.24+(j//4)*.26);reach*=1.18 if j<4 else .78
    if shape=='tree_brazil':zz=H*(.64+j*.026);reach*=1.17
    if shape=='tree_cashew':zz=H*(.32+j*.15);reach*=1.15
    if shape=='tree_macadamia':zz=H*(.27+j*.096);reach*=.79
    if shape=='tree_shea':zz=H*(.33+j*.13);reach*=1.20
    if shape=='tree_kola':zz=H*(.27+j*.109);reach*=1.21-zz/H*.67
    if shape in ('tree_column','tree_beech','tree_jackfruit'): reach*=1-(zz/H)*.62
    if shape=='tree_baobab':zz=H*(.57+j*.037);reach*=.88
    if shape=='tree_savanna':zz=H*(.43+(j//3)*.13);reach*=1.16
    if shape=='tree_tamarind':zz=H*(.40+(j//4)*.13);reach*=1.17
    if shape=='tree_mango':zz=H*(.36+(j//4)*.21);reach*=1.14-(zz/H)*.15
    if shape=='tree_breadfruit':zz=H*(.36+(j//4)*.20);reach*=1.10
    if shape=='tree_oak':zz=H*(.27+j*.11);reach*=1.28
    if shape=='tree_chestnut':zz=H*(.34+j*.145);reach*=.90
    if shape=='tree_walnut':zz=H*(.41+(j//4)*.16);reach*=1.25 if j<4 else .89
    if shape=='tree_irregular':reach*=r.uniform(.64,1.18);zz+=H*.035*math.sin(j*2.7)
    start=off+V((.05,-.04,zz));mid=start+V((math.cos(ang)*reach*.52,math.sin(ang)*reach*.52,H*(.045 if shape=='tree_oak' else .16 if shape=='tree_chestnut' else .10)))
    end=V((math.cos(ang)*reach,math.sin(ang)*reach,min(H*.93,zz+H*(.075 if shape in ('tree_stone_pine','tree_brazil','tree_cashew','tree_shea') else .19))))
    branch([start,mid,end],[trunkrad*(.25 if shape=='tree_baobab' else .43),trunkrad*(.13 if shape=='tree_baobab' else .24),trunkrad*.052])
    for k in (-1,1) if shape=='tree_baobab' else (-1,0,1):
     aa=ang+k*.64;tip2=end+V((math.cos(aa)*R*.27,math.sin(aa)*R*.27,H*(.07+r.uniform(-.035,.05))))
     branch([mid.lerp(end,.60),tip2],[trunkrad*.105,trunkrad*.025]);add_cluster(tip2,R*(1.05 if shape=='tree_stone_pine' else .95 if shape=='tree_macadamia' else .79),aa)
   add_cluster(tip,R*.91,a)
 elif shape=='vine':
  branch([V((0,0,0)),V((-.08,.02,H*.55)),V((.09,0,H))],[.13,.10,.07])
  for j in range(3):
   a=j*TAU/3;ps=[V((.19*math.cos(a+t*1.2),.19*math.sin(a+t*1.2),H*t/5)) for t in range(6)]
   branch(ps,[.026,.022,.019,.015,.012,.009])
   for k in range(1,6):
    q=ps[k];aa=a+k*1.42;end=q+V((math.cos(aa)*R*(.50+k*.06),math.sin(aa)*R*(.50+k*.06),-.19-.12*(k%2)))
    branch([q,q.lerp(end,.5)+V((0,0,.14)),end],[.012,.008,.003]);add_cluster(end,R*.56,aa)
 elif shape=='herb_cloudberry':
  # Upright herb stems with alternate palmate leaves and terminal berry. Underground rhizomes not modeled.
  for j in range(3):
   a=j*TAU/3+.3;start=V((.035*math.cos(a),.035*math.sin(a),0));h=H*(.80+.10*j);tip=start+V((.035*math.cos(a),.035*math.sin(a),h))
   branch([start,start.lerp(tip,.5),tip],[.006,.004,.002])
   for k in range(2):
    aa=a+k*2.5;at=start.lerp(tip,.38+k*.30);end=at+V((math.cos(aa)*R*.33,math.sin(aa)*R*.33,H*.07));branch([at,end],[.003,.0015]);add_cluster(end,R*.66,aa)
   add_cluster(tip,R*.44,a)
 elif shape=='rosette':
  # Low trifoliate rosette, visible runners and fruit near ground, not a tree or fluffy bush.
  for j in range(7):
   a=j*TAU/7+.2;mid=V((math.cos(a)*R*.37,math.sin(a)*R*.37,H*.44))
   tip=V((math.cos(a)*R*.71,math.sin(a)*R*.71,H*(.70+r.uniform(-.12,.15))))
   branch([V((0,0,.018)),mid,tip],[.006,.004,.002]);add_cluster(tip,R*.94,a)
  branch([V((0,0,.018)),V((R*.72,-R*.10,.024)),V((R*1.25,-R*.35,.021))],[.004,.003,.002]);add_cluster(V((R*1.19,-R*.34,.05)),R*.50,-.25)
 else:
  stems={'cane_arch':7,'cane_upright':7,'bush_round':8,'bush_vase':7,'bush_thorn':8,'bush_prostrate':6}[shape]
  for j in range(stems):
   a=j*TAU/stems+r.uniform(-.18,.18)
   rad=R*(.13 if shape=='bush_vase' else .20);start=V((math.cos(a)*rad,math.sin(a)*rad,0))
   h=H*r.uniform(.73,.99)
   if shape=='cane_arch':
    mid=V((math.cos(a)*R*.57,math.sin(a)*R*.57,h));end=V((math.cos(a)*R*.96,math.sin(a)*R*.96,h*.60))
   elif shape=='bush_prostrate':
    mid=V((math.cos(a)*R*.55,math.sin(a)*R*.55,h*.24));end=V((math.cos(a)*R*.88,math.sin(a)*R*.88,h*.65))
   elif shape=='cane_upright':
    mid=V((math.cos(a)*R*.36,math.sin(a)*R*.36,h*.52));end=V((math.cos(a)*R*.56,math.sin(a)*R*.56,h))
   else:
    mid=V((math.cos(a)*R*.44,math.sin(a)*R*.44,h*.48));end=V((math.cos(a)*R*.78,math.sin(a)*R*.78,h))
   rad0=H*(.023 if shape=='bush_vase' else .017)
   branch([start,mid,end],[rad0,rad0*.60,rad0*.25])
   for k in (-1,1):
    aa=a+k*.77;tip=end+V((math.cos(aa)*R*.24,math.sin(aa)*R*.24,H*.035))
    branch([mid.lerp(end,.45),tip],[rad0*.38,rad0*.08]);add_cluster(tip,R*(.88 if shape=='bush_round' else .72),aa)
   add_cluster(mid,R*.69,a)
 if state=='seedling':
  branches=[];clusters=[];h=H*(.18 if shape.startswith('tree') else .32);rr=R*.23
  if shape in ('rosette','herb_cloudberry'):h=H*.42;rr=R*.45
  branch([V((0,0,0)),V((.015,0,h*.54)),V((.02,0,h))],[max(.004,h*.025),max(.002,h*.012),.002])
  for j in range(4):
   a=j*TAU/4+.2;start=V((.01,0,h*(.30+j*.13)));end=start+V((math.cos(a)*rr*.55,math.sin(a)*rr*.55,h*.13))
   branch([start,end],[max(.002,h*.007),.001]);add_cluster(end,rr*.9,a)
  add_cluster(V((.02,0,h)),rr*.85,.2)
 return branches,clusters
def create(i,lod,state='mature'):
 name,resource,shape,H,R,bark,tile=DATA[i]
 if shape=='palm':
  m=Mesh(6031);master=lod=='MASTER';near=lod=='R0';slow=lod=='R1'
  h=H if state!='seedling' else 1.15;rr=R if state!='seedling' else .57
  rad=.19 if state!='seedling' else .065
  positions=[V((.45*(t/h)**2 if h>2 else .03*(t/h),.12*(t/h)**2,t)) for t in [0,h*.22,h*.47,h*.72,h]]
  m.tube(positions,[rad*.94,rad,rad*.9,rad*.83,rad*.90],14 if state=='dead' else bark,12 if master else 6 if near else 4)
  apex=positions[-1]
  if state=='dead':return m
  count=14 if master else 12 if near else 8 if slow else 5
  for k in range(count):
   a=k*TAU/count+.17;u=V((math.cos(a),math.sin(a),0));v=V((-math.sin(a),math.cos(a),0))
   pts=[apex+u*(rr*t)+V((0,0,rr*(.35*math.sin(math.pi*t)-.34*t*t))) for t in [0,.25,.5,.75,1]]
   if master:
    m.tube(pts,[.032,.026,.020,.012,.005],bark,5)
    for j in range(1,14):
     t=j/14;root=apex+u*(rr*t)+V((0,0,rr*(.35*math.sin(math.pi*t)-.34*t*t)))
     l=rr*.31*(math.sin(math.pi*t)**.55)
     for side in [-1,1]:
      tip=root+v*l*side+u*l*.24+V((0,0,-l*.17));d=tip-root;z=V((0,0,1));width=d.cross(z).normalized()*(.046 if state!='seedling' else .018)
      m.face([root,(root+tip)/2+width,tip,(root+tip)/2-width],15,0)
   else:
    # each gently arched radial frond is a connected strip; full UV per strip.
    for j in range(4):
     l0=rr*max(.012,.30*math.sin(math.pi*j/4));l1=rr*max(.012,.30*math.sin(math.pi*(j+1)/4))
     p0,p1=pts[j],pts[j+1];m.face([p0-v*l0,p1-v*l1,p1+v*l1,p0+v*l0],i+20,1,[(j/4,0),((j+1)/4,0),((j+1)/4,1),(j/4,1)])
  if state=='mature':
   for k in range(8 if master else 4 if near else 2):
    a=k*TAU/6;c=apex+V((.23*math.cos(a),.23*math.sin(a),-.28-.10*(k%2)))
    m.fruit(c,.13,.13,.17,4+i,9 if master else 6 if near else 5)
  return m
 if shape=='dandelion':
  m=Mesh(6041);master=lod=='MASTER';near=lod=='R0';h=H if state!='seedling' else .09;rr=R if state!='seedling' else .065
  if state=='dead':
   for k in range(4):
    a=k*TAU/4;m.tube([V((0,0,.008)),V((rr*.8*math.cos(a),rr*.8*math.sin(a),.026))],[.003,.001],14,3)
   return m
  count=13 if master else 9 if near else 6
  for k in range(count):
   a=k*TAU/count+.14;u=V((math.cos(a),math.sin(a),0));v=V((-math.sin(a),math.cos(a),0))
   cuts=8 if master else 6 if near else 4
   for j in range(cuts):
    t0=j/cuts;t1=(j+1)/cuts
    a0=.025+.07*math.sin(math.pi*t0);a1=.025+.07*math.sin(math.pi*t1)
    z0=rr*(.06+.24*math.sin(math.pi*t0));z1=rr*(.06+.24*math.sin(math.pi*t1))
    w0=rr*max(.008,.16*math.sin(math.pi*t0)*(.66 if j%2 else 1));w1=rr*max(.008,.16*math.sin(math.pi*t1)*(.66 if (j+1)%2 else 1))
    p0=u*(rr*t0)+V((0,0,z0));p1=u*(rr*t1)+V((0,0,z1))
    m.face([p0-v*w0,p1-v*w1,p1+v*w1,p0+v*w0],15,0)
  if state=='mature':
   for k in range(3 if master else 2):
    a=k*TAU/3;zc=h*(.76+.09*k);c=V((rr*.18*math.cos(a),rr*.18*math.sin(a),zc));m.tube([V((0,0,.025)),c],[.0027,.0017],bark,5 if master else 3)
    for j in range(24 if master else 12 if near else 7):
     aa=j*TAU/(24 if master else 12 if near else 7);u=V((math.cos(aa),math.sin(aa),0));v=V((-math.sin(aa),math.cos(aa),0))
     m.face([c,c+u*.031+v*.003,c+u*.032-v*.003,c+u*.015-v*.002],4+i,0)
    m.fruit(c,.011,.011,.006,4+i,6)
  return m
 m=Mesh(2839+i*907);rng=m.r;branches,clusters=architecture(i,state)
 master=lod=='MASTER';near=lod=='R0';middle=lod=='R1'
 # R1/R2 keep original branch hierarchy rather than a periodic subset that
 # could leave floating branch fragments or unsupported foliage.
 def crossed(a,b,r,tile):
  a,b=V(a),V(b);d=(b-a)
  if d.length<1e-5:return
  d.normalize();u=d.cross(V((0,0,1)))
  if u.length<.1:u=d.cross(V((0,1,0)))
  u.normalize();v=d.cross(u).normalized()
  for x in [u,v]:m.face([a-x*r,a+x*r,b+x*r*.65,b-x*r*.65],tile,0)
 for j,(ps,rs) in enumerate(branches):
  if master or near:
   if near and len(ps)==2 and j%2:continue
   if near and shape in ('tree_brazil','tree_pecan') and len(ps)==2:continue
   m.tube(ps,rs,bark,12 if shape=='tree_baobab' and len(ps)>=4 and master else 8 if shape=='tree_baobab' and len(ps)>=4 else 7 if master else 4)
  else:
   # Keep every branch attached, use two very cheap strips per segment on
   # fine branches, and retained actual tube on trunk/main stem.
   tile_bark=14 if state=='dead' else bark
   if (len(ps)>=4 and shape!='vine') or (shape!='vine' and not shape.startswith('tree') and shape not in ('rosette','herb_cloudberry') and len(ps)>=3):
    m.tube(ps,rs,tile_bark,3)
   elif len(ps)>=3 or state=='dead' or (middle and j%2==0):
    for k in range(len(ps)-1):crossed(ps[k],ps[k+1],rs[k],tile_bark)
 if state=='dead':return m
 fruiting=state=='mature';leafindex=i+20
 if master and shape=='herb_cloudberry':
  # Upright palmate leaves remain attached to their actual slender stalks.
  # Terminal amber fruit is placed only on the three stem tips.
  for idx,(c,scale,a) in enumerate(clusters):
   u=V((math.cos(a),math.sin(a),.12));v=V((-math.sin(a),math.cos(a),.19))
   if idx%3==2:
    m.fruit(c+V((0,0,.012)),.017,.017,.015,4+i,8)
   else:
    tip=c+u.normalized()*scale*.22;m.tube([c,tip],[.0016,.001],bark,4)
    m.card(tip+u.normalized()*scale*.12,u,v,scale*.86,scale*.75,leafindex)
  return m
 if master:
  # Visibly discrete botanical leaves: bent, oriented lance/oval/lobed leaf geometry and small fruit bodies.
  for c,s,a in clusters:
   for j in range(220 if shape=='tree_stone_pine' else 160 if shape.startswith('tree') else 5 if shape in ('rosette','herb_cloudberry') else 90):
    aa=a+rng.uniform(-math.pi,math.pi);rr=s*rng.uniform(.15,.69);p=c+V((math.cos(aa)*rr,math.sin(aa)*rr,rng.uniform(-s*.43,s*.43)))
    # detailed leaf length and orientation; individual leaf texture atlas rather than a solid canopy
    if shape in ('rosette','herb_cloudberry'):L=s*rng.uniform(.53,.72)
    else:L=s*rng.uniform(.15,.22) if shape=='tree_stone_pine' else s*rng.uniform(.11,.19) if shape=='tree_macadamia' else s*rng.uniform(.095,.175) if shape.startswith('tree') else s*rng.uniform(.14,.25)
    u=V((math.cos(aa),math.sin(aa),rng.uniform(-.20,.40)));v=V((-math.sin(aa)*.58,math.cos(aa)*.58,rng.uniform(.45,.94)))
    m.card(p,u,v,L,L*.67,leafindex)
    if fruiting and j%(37 if shape.startswith('tree') else 24 if shape not in ('rosette','herb_cloudberry') else 5)==0:
     size=min(.10,H*.006)*(1.25 if i==4 else 1)
     m.fruit(p+V((0,0,-L*.18)),size,size,size*(1.2 if i in (0,2,8) else 1),4+i,7)
  if False:
   for j in range(5):
    aa=j*2.21;z=H*(.29+j*.105);m.fruit(V((.40*math.cos(aa),.40*math.sin(aa),z)),.14,.14,.26,5,12)
 else:
  step=1 if near else 3 if middle else 4
  for j,(c,s,a) in enumerate(clusters):
   if j%step:continue
   # Tight, multi-angle sprays share one masked foliage atlas. Keep air gaps and branch silhouette.
   count=2 if near else 1 if middle and j%2==0 else 2 if middle else 1
   size=s*(1.45 if near else 1.90 if middle else 2.22)
   for k in range(count):
    yaw=a+k*math.pi/count
    u=V((math.cos(yaw),math.sin(yaw),rng.uniform(-.11,.13)))
    v=V((-math.sin(yaw)*.34,math.cos(yaw)*.34,.94))
    if shape in ('rosette','herb_cloudberry'):v=V((-math.sin(yaw),math.cos(yaw),.16));u=V((math.cos(yaw),math.sin(yaw),.12))
    m.card(c,u,v,size,size*.86,i if fruiting else i+10)
 if False:
  for j in range(3):
   aa=j*2.21;z=H*(.33+j*.15);m.fruit(V((.35*math.cos(aa),.35*math.sin(aa),z)),.14,.14,.26,5,6)
 if state=='harvested':pass # Fruitless outer foliage, no gameplay or harvesting effects.
 return m
root=scene.collection;collection=bpy.data.collections.new('OriginFall flora exterior source');root.children.link(collection)
records=[];export_objs=[];masters=[]
for i,(name,resource,shape,H,R,bark,tile) in enumerate(DATA):
 aid=f'PLT-{IDS[i]:06}';col=bpy.data.collections.new(aid+' '+name);collection.children.link(col)
 pos=(i%5*30,i//5*30,0)
 rec={'id':aid,'name':name,'resource_reference':resource,'archetype':shape,'source':'docs/ecology/botany/originfall_plants_trees_crops_ecology_master_catalog_001_PLT_000001_000293.md.gz','source_sha':'0fdc1e4257db5b5e72108b595c32b13d5cc95318','scope':'Representative common-name visual archetype, not calibrated species statistics; mature fruiting primary only. Seedling, fruitless and dead variants visual, not simulated.','lods':{},'states':{}}
 for lod in ['MASTER','R0','R1','R2']:
  obj=create(i,lod).obj(aid+'_'+lod,col,pos if lod=='MASTER' else (0,0,0));obj['asset_id']=aid;obj['tier']=lod;obj.data.calc_loop_triangles();rec['lods'][lod]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)}
  if lod=='MASTER':masters.append(obj)
  else:export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 for state in ['seedling','harvested','dead']:
  obj=create(i,'R1',state).obj(aid+'_'+state,col,(0,0,0));obj['asset_id']=aid;obj['state']=state;obj.data.calc_loop_triangles();rec['states'][state]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)};export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Nut_Trees_Flora_004.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
g=out/'Nut_Trees_Flora_004.glb';bpy.ops.export_scene.gltf(filepath=str(g),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
# glTF exporter emits Blender dithered alpha as BLEND; explicitly set masked
# alpha-cutoff for mobile foliage and retain RGBA texture. No game runtime code.
b=g.read_bytes();length=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+length]);rest=b[20+length:]
foliage=next(m for m in j['materials'] if 'Cutout' in m['name']);foliage['alphaMode']='MASK';foliage['alphaCutoff']=.42;foliage['doubleSided']=True
s=json.dumps(j,separators=(',',':')).encode();s+=b' '*((-len(s))%4);g.write_bytes(struct.pack('<4sII',b'glTF',2,20+len(s)+len(rest))+struct.pack('<I4s',len(s),b'JSON')+s+rest)
for o in export_objs:o.select_set(False);o.hide_set(True);o.hide_render=True
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.54,.66,.78,1);world.node_tree.nodes['Background'].inputs[1].default_value=.85
def aim(o,p):o.rotation_euler=(V(p)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=2;sun.rotation_euler=(.45,-.5,-.65)
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
scene.render.engine='CYCLES';scene.cycles.samples=18;scene.cycles.use_denoising=False;scene.render.resolution_x=420;scene.render.resolution_y=420;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True;scene.view_settings.view_transform='AgX'
for i,master in enumerate(masters):
 aid=f'PLT-{IDS[i]:06}';base=master.location;span=max(master.dimensions)
 for q in masters:q.hide_render=True
 for label in ['MASTER','R0','R1','R2','seedling','harvested','dead']:
  ob=bpy.data.objects[aid+'_'+label];ob.location=base;ob.hide_set(False);ob.hide_render=False
  pt=base+V((0,0,master.dimensions.z*.49));cam.location=pt+V((13,-17,8));aim(cam,pt);cam.data.ortho_scale=max(.35,span*1.35)
  scene.render.resolution_x=420 if label in ['MASTER','R0'] else 256;scene.render.resolution_y=scene.render.resolution_x;scene.cycles.samples=18 if label in ['MASTER','R0'] else 9
  scene.render.filepath=str(out/f'{aid}_{label}.png');bpy.ops.render.render(write_still=True);ob.hide_render=True
  if ob!=master:ob.location=(0,0,0)
(out/'manifest.json').write_text(json.dumps({'pack':'Nut Trees Flora 004','records':records,'blender':bpy.app.version_string,'notes':'Original exterior botanical architecture, two shared atlases; no gameplay or physical FPS measurement.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ['MASTER','R0','R1','R2']]) for r in records])
