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
IDS=[181,182,183,185,186,187,188,189,190,192]
DATA=[
 ('Sea lettuce','sea_lettuce','sea_lettuce',.36,.29,10,0),
 ('Sargassum','sargassum','sargassum',1.18,.57,10,1),
 ('Water chestnut corms','water_chestnut_corms','water_chestnut',1.25,.40,10,2),
 ('Duckweed biomass','duckweed_biomass','duckweed',.032,.14,10,3),
 ('Azolla biomass','azolla_biomass','azolla',.055,.22,10,4),
 ('Marsh mallow roots','marsh_mallow_roots','marsh_mallow',1.44,.60,10,5),
 ('Marsh marigold seeds','marsh_marigold_seeds','marsh_marigold',.42,.41,10,6),
 ('Pickerelweed seeds','pickerelweed_seeds','pickerelweed',1.05,.59,10,7),
 ('Acacia',None,'acacia',6.4,3.50,10,8),
 ('Eucalyptus',None,'eucalyptus',13.4,3.1,11,9),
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
# Botanical phenotype-specific stems and leaves. All geometry exterior above grade.
def blade(m,root,tip,width,segments,tile,shape='lance',curve=.10):
 root,tip=V(root),V(tip);D=tip-root;lat=D.cross(V((0,0,1)))
 if lat.length<.001:lat=V((1,0,0))
 lat.normalize();norm=lat.cross(D).normalized();L=D.length
 rows=[]
 for j in range(segments+1):
  t=j/segments;w=max(.004,width*(math.sin(math.pi*t)**(.65 if shape=='oval' else .9)))
  if shape=='tooth':w*=.68 if j%2 else 1.13
  if shape=='arrow':w*=1.18 if t<.36 else .75
  c=root+D*t+V((0,0,L*curve*math.sin(math.pi*t)));rows.append((c-lat*w*.5+norm*width*.04,c,c+lat*w*.5+norm*width*.04))
 for j in range(segments):
  a,b=rows[j],rows[j+1];t=j/segments;T=(j+1)/segments
  m.face([a[0],b[0],b[1],a[1]],tile,0,[(0,t),(0,T),(.5,T),(.5,t)])
  m.face([a[1],b[1],b[2],a[2]],tile,0,[(.5,t),(.5,T),(1,T),(1,t)])
def broadleaf(m,root,tip,width,segments,tile,shape='oval',curve=.13):
 root,tip=V(root),V(tip);D=tip-root;lat=D.cross(V((0,0,1)))
 if lat.length<.001:lat=V((1,0,0))
 lat.normalize();L=D.length;rows=[]
 # A one-span broadleaf needs an actual width at its centre, not two
 # near-zero width endpoints. Use a folded silhouette without extra tris.
 if segments==1:
  c=root+D*.47+V((0,0,L*curve)); left=c-lat*width*.5;right=c+lat*width*.5
  m.face([root,left,tip,c],tile,0,[(.5,0),(0,.47),(.5,1),(.5,.47)])
  m.face([root,c,tip,right],tile,0,[(.5,0),(.5,.47),(.5,1),(1,.47)])
  return
 for j in range(segments+1):
  t=j/segments;w=max(.001,width*math.sin(PI*t)**.55)
  if shape=='ruffled':w*=.87+.13*math.cos(t*PI*6)
  elif shape=='lobed':w*=.77+.23*math.cos(t*PI*5)
  c=root+D*t+V((0,0,L*curve*math.sin(PI*t)))
  ed=V((0,0,w*(.10+.08*math.sin(j*2.1))))
  rows.append((c-lat*w*.50+ed,c,c+lat*w*.50+ed))
 for j in range(segments):
  a,b=rows[j],rows[j+1];t=j/segments;T=(j+1)/segments
  m.face([a[0],b[0],b[1],a[1]],tile,0,[(0,t),(0,T),(.5,T),(.5,t)])
  m.face([a[1],b[1],b[2],a[2]],tile,0,[(.5,t),(.5,T),(1,T),(1,t)])
def ribbed_fruit(m,c,R,H,tile,n,bands=4,lobes=6,amp=.09):
 c=V(c);rings=[]
 for j in range(bands+1):
  phi=PI*(j+.025)/(bands+.05);r=R*math.sin(phi)
  rings.append([c+V((r*math.cos(k*TAU/n)*(1+amp*math.cos(k*TAU*lobes/n)),r*math.sin(k*TAU/n)*(1+amp*math.cos(k*TAU*lobes/n)),H*math.cos(phi))) for k in range(n)])
 for j in range(bands):
  for k in range(n):
   z=(k+1)%n;m.face([rings[j][k],rings[j+1][k],rings[j+1][z],rings[j][z]],tile,0,[(k/n,j/bands),(k/n,(j+1)/bands),((k+1)/n,(j+1)/bands),((k+1)/n,j/bands)])
 m.face(rings[0],tile,0);m.face(list(reversed(rings[-1])),tile,0)
def cabbage_wrap(m,c,R,H,angle,tile,rows,cols,idx):
 c=V(c);rings=[]
 # Rounded overlapping wrapper leaf on the head; edges irregular and raised.
 for j in range(rows+1):
  t=j/rows;phi=PI*(.79-.69*t);half=1.05*math.sin(PI*t)**.55+.06
  row=[]
  for k in range(cols+1):
   u=k/cols;aa=angle+(u*2-1)*half+.065*math.sin(t*PI*3+idx)
   edge=abs(u*2-1);r=R*(1.015+.025*math.sin(phi*8+idx)+.035*edge*math.cos(j+idx))
   row.append(c+V((r*math.sin(phi)*math.cos(aa),r*math.sin(phi)*math.sin(aa),H*math.cos(phi)+H*.018*math.sin(k*2.2+j))))
  rings.append(row)
 for j in range(rows):
  for k in range(cols):
   m.face([rings[j][k],rings[j][k+1],rings[j+1][k+1],rings[j+1][k]],tile,0,[(k/cols,j/rows),((k+1)/cols,j/rows),((k+1)/cols,(j+1)/rows),(k/cols,(j+1)/rows)])
def flower(m,c,r,d,tile,kind='ray'):
 c=V(c);n=20 if d=='MASTER' else 12 if d=='R0' else 5
 for j in range(n):
  a=j*TAU/n;u=V((math.cos(a),math.sin(a),0));v=V((-math.sin(a),math.cos(a),0))
  if kind=='star':m.face([c+u*r*.1,c+u*r*.94+v*r*.12,c+u*r,c+u*r*.93-v*r*.12],tile,0)
  else:m.face([c+u*r*.20,c+u*r*.93+v*r*.13,c+u*r*1.04-v*r*.13,c+u*r*.35-v*r*.11],tile,0)
 m.fruit(c,r*.26,r*.26,r*.12,tile,5 if d!='MASTER' else 7)
def create(i,lod,state='mature'):
 name,resource,shape,H,R,bark,tile=DATA[i];m=Mesh(181800+i*617);rng=m.r
 master=lod=='MASTER';near=lod=='R0';mid=lod=='R1';far=lod=='R2'
 scale=.29 if state=='seedling' else 1.;H*=scale;R*=scale;dead=state=='dead';harv=state=='harvested';mat=14 if dead else i
 def node(z,a=0,r=0):return V((r*math.cos(a),r*math.sin(a),z))
 def stem(ps,rs,t=None,sides=None):
  m.tube(ps,rs,14 if dead else (i if t is None else t),sides or (7 if master else 5 if near else 3))
 def leaf(q,t,w,n=2,typ='oval',col=None):
  broadleaf(m,q,t,w,n,mat if col is None else col,typ,.09)
 def petalflower(c,r,col,n,cupped=.12):
  c=V(c)
  for j in range(n):
   a=j*TAU/n;u=V((math.cos(a),math.sin(a),0));v=V((-math.sin(a),math.cos(a),0))
   # Five rounded petal lobes, center folds and lifted edges.
   m.face([c+u*r*.12,c+u*r*.54-v*r*.32,c+u*r*.91-v*r*.23+V((0,0,r*cupped)),c+u*r*1.02+V((0,0,r*cupped)),c+u*r*.91+v*r*.23+V((0,0,r*cupped)),c+u*r*.54+v*r*.32],col,0)
  m.fruit(c+V((0,0,r*.10)),r*.20,r*.20,r*.085,13,6 if master else 4)
 def ribbon(q,t,w,n,phase,profile='ruffled'):
  q,t=V(q),V(t);D=t-q;L=D.length;lat=D.cross(V((0,0,1)))
  if lat.length<.001:lat=V((1,0,0))
  lat.normalize();normal=lat.cross(D).normalized();rows=[]
  for j in range(n+1):
   u=j/n;fac=math.sin(PI*u)**(.52 if profile=='ruffled' else .8)
   W=max(.001,w*fac*(1+.22*math.sin(PI*u*(12 if profile=='ruffled' else 7)+phase)))
   C=q+D*u+lat*(L*.08*math.sin(PI*u*2+phase)*math.sin(PI*u))+normal*(L*.10*math.sin(PI*u*4+phase)*math.sin(PI*u))
   twist=.37*math.sin(u*5+phase);side=lat*math.cos(twist)+normal*math.sin(twist)
   rows.append((C-side*W*.5+normal*W*.10*math.cos(j*1.9+phase),C,C+side*W*.5+normal*W*.10*math.sin(j*1.8+phase)))
  for j in range(n):
   a,b=rows[j],rows[j+1];u=j/n;v=(j+1)/n
   m.face([a[0],b[0],b[1],a[1]],mat,0,[(0,u),(0,v),(.5,v),(.5,u)])
   m.face([a[1],b[1],b[2],a[2]],mat,0,[(.5,u),(.5,v),(1,v),(1,u)])
 if shape in ('acacia','eucalyptus'):
  # Acacia: umbrella architecture and fine compound foliage, asymmetric branches.
  # Eucalyptus: tall pale peeling trunks, lofty irregular branch sprays and pendulous narrow leaves.
  h=H*(.15 if harv else 1);acacia=shape=='acacia'
  centerline=[node(.015),node(h*.27,.9,R*.055),node(h*.57,1.8,R*.075),node(h*(.75 if acacia else .96),.8,R*.14)]
  rad=H*(.028 if acacia else .023)
  stem(centerline,[rad,rad*.74,rad*.43,rad*.10],bark)
  if harv:return m
  n=10 if master else 7 if near else 4 if mid else 3
  for k in range(n):
   a=k*2.399+.38;t=k/max(1,n-1)
   if acacia:
    p=node(H*(.46+.13*t),a,R*.025);tip=node(H*(.78+.085*(k%3)/2),a,R*(1.12-.18*t));rr=R*(.98-.14*t)
   else:
    p=node(H*(.40+.37*t),a,R*.07);tip=node(H*(.58+.36*t),a,R*(.80-.29*t));rr=R*(.92-.27*t)
   q=p.lerp(tip,.56)+V((0,0,-H*.025))
   stem([p,q,tip] if master or near else [p,tip],[rad*.36,rad*.20,rad*.045] if master or near else [rad*.32,rad*.045],bark)
   if dead:continue
   groups=5 if master else 3 if near or mid else 2
   cards=8 if master else 4 if near or far else 3
   for j in range(groups):
    c=q.lerp(tip,.20+.80*j/max(1,groups-1))
    for k2 in range(cards):
     aa=a+k2*TAU/cards+j*.73;u=V((math.cos(aa),math.sin(aa),-.12 if not acacia else .02));v=V((-math.sin(aa)*(.88 if acacia else .22),math.cos(aa)*(.88 if acacia else .22),.47 if acacia else .98))
     m.card(c+u*rr*.17,u,v,rr*(1 if acacia else .82),rr*(.47 if acacia else 1.08),i if state=='mature' else i+10)
  return m
 if shape in ('sea_lettuce','sargassum'):
  # True macroalgal exterior, holdfast/fronds only. No terrestrial roots or flowers.
  n=14 if master else 6 if near else 4 if mid else 3
  m.fruit(node(H*.022),R*.10,R*.10,H*.023,14 if dead else 10,6 if master else 4)
  for k in range(n):
   a=k*2.399+.11;root=node(H*.024,a,R*.055);h=H*(.62+.32*((k*7)%n)/max(1,n-1));h*=.48 if dead else 1
   if harv:stem([root,root+V((0,0,H*.07))],[H*.012,H*.006],i,3);continue
   if shape=='sea_lettuce':
    # Ulva-like translucent broad ruffled lamina in natural green; not culinary lettuce.
    tip=root+V((math.cos(a)*R*.86*rng.uniform(.8,1.18),math.sin(a)*R*.86*rng.uniform(.8,1.18),h*rng.uniform(.65,.91)))
    ribbon(root,tip,R*.71,18 if master else 10 if near else 6 if mid else 4,a)
   else:
    # Brown marine branching thallus with side blades and small spherical pneumatocysts.
    p=root+V((math.cos(a)*R*.25,math.sin(a)*R*.25,h*.46));tip=root+V((math.cos(a)*R*.68,math.sin(a)*R*.68,h))
    stem([root,p,tip],[H*.008,H*.006,H*.003],i,4 if master or near else 3)
    branches=7 if master else 3 if near else 2 if mid else 1
    for j in range(branches):
     q=p.lerp(tip,.16+.75*j/max(1,branches-1));b=a+(j%2)*PI+.44*j;t=q+V((math.cos(b)*R*.53,math.sin(b)*R*.53,h*.12))
     stem([q,t],[H*.0035,H*.0014],i,3)
     leaf(t,t+V((math.cos(b)*R*.32,math.sin(b)*R*.32,h*.10)),R*.18,3 if master else 1,'ruffled')
     # Alternating larger lateral laminae keep the branching golden-brown
     # thallus recognizable in the lower-density near and middle meshes.
     for k2 in range(3 if master else 1 if mid else 2):
      start=q.lerp(t,.35+.30*k2);aa=b+(-1 if k2%2 else 1)*.94
      leaf(start,start+V((math.cos(aa)*R*.26,math.sin(aa)*R*.26,h*.10)),R*.14,2 if master else 1,'ruffled')
     if state=='mature' and not dead and j%2==0 and not far:
      m.fruit(q.lerp(t,.82)+V((0,0,R*.025)),R*.038,R*.034,R*.040,1,5 if master else 4)
  return m
 if shape in ('duckweed','azolla'):
  # Biomass patch at real submeter scale: visibly tiny floating individual fronds.
  # Semantic unit is a patch, not a single giant aquatic leaf.
  if harv:
   # A depleted patch retains three tiny scattered viable/debris fronds.
   n=3
  else:n=(46 if master else 32 if near else 25 if mid else 18) if shape=='duckweed' else (42 if master else 18 if near else 12 if mid else 7)
  if shape=='duckweed':
   for j in range(n):
    a=j*2.399+rng.uniform(-.40,.40);rr=R*(.84*math.sqrt((j+.5)/n))*rng.uniform(.84,1.12);C=node(.008*scale+H*(.045*(j%4)),a,rr);rad=R*(.087+.016*math.sin(j*1.7))
    count=3 if master else 2
    for k in range(count):
     b=a+k*2.399;u=V((math.cos(b),math.sin(b),0));v=V((-math.sin(b),math.cos(b),0));c=C+u*rad*.43
     # Elliptical flat rounded frond with short petiolule. Smooth low mound at center.
     nedge=14 if master else 8 if near else 6 if mid else 5;edge=[]
     for l in range(nedge):
      theta=l*TAU/nedge;edge.append(c+u*(rad*math.cos(theta))+v*(rad*.59*math.sin(theta)))
     for l in range(nedge):
      pts=[c+V((0,0,rad*.10)),edge[l],edge[(l+1)%nedge]];m.face(pts,mat,0,[(.5,.5),(.5+.47*math.cos(l*TAU/nedge),.5+.47*math.sin(l*TAU/nedge)),(.5+.47*math.cos((l+1)*TAU/nedge),.5+.47*math.sin((l+1)*TAU/nedge))])
  else:
   # Fern-like Azolla: multiple overlapping tiny scalloped lobes in feathered floating branches.
   # Actual near geometry and a cheap matte frond cutout for middle/far.
   if not master:
    cards=4 if harv else 16 if near else 10 if mid else 6
    for j in range(cards):
     a=j*2.399+rng.uniform(-.30,.30);rr=R*.81*math.sqrt((j+.4)/cards)*rng.uniform(.84,1.12);q=node(H*(.14+.08*(j%3)),a,rr);u=V((math.cos(a),math.sin(a),.03));v=V((-math.sin(a),math.cos(a),.06))
     m.card(q,u,v,R*.60,R*.45,24 if not dead else 28)
    return m
   for j in range(n):
    a=j*2.399+rng.uniform(-.42,.42);rr=R*.78*math.sqrt((j+.4)/n)*rng.uniform(.80,1.14);q=node(H*.22,a,rr)
    for b in range(3):
     aa=a+b*2.399;u=V((math.cos(aa),math.sin(aa),.02));v=V((-math.sin(aa),math.cos(aa),0))
     for k in range(6):
      p=q+u*R*(.025+.023*k)
      for side in (-1,1):
       leaf(p,p+v*R*.051*side,R*.048,3,'ruffled')
  return m
 if shape=='water_chestnut':
  # Eleocharis-like corm crop: cylindrical, mostly leafless upright dark
  # green shoots ending in tiny brown spikelets, unlike Trapa floating rosettes.
  n=16 if master else 8 if near else 6 if mid else 4
  for k in range(n):
   a=k*2.399;root=node(.008,a,R*(.15+.45*(k%4)/3));h=H*(.59+.40*((k*7)%n)/max(1,n-1));h*=.12 if harv else 1
   p=root+V((math.cos(a)*R*.11,math.sin(a)*R*.11,h*.61));tip=root+V((math.cos(a)*R*.27,math.sin(a)*R*.27,h))
   stem([root,p,tip] if master or near else [root,tip],[H*.012,H*.009,H*.0045] if master or near else [H*.012,H*.0045],i,5 if master or near else 3)
   if state=='mature' and not harv:m.fruit(tip,R*.021,R*.021,H*.022,10,4)
  return m
 # Herb-specific architecture: marsh mallow upright softly lobed foliage and
 # five pale pink flowers; marigold low kidney leaves and golden cups;
 # pickerelweed erect fleshy stalks, sagittate blades, compact blue flower spikes.
 if shape=='marsh_mallow':
  n=7 if master else 4 if near else 2
  for k in range(n):
   a=k*2.399;root=node(.009,a,R*.18);h=H*(.73+.25*(k%3)/2);h*=.10 if harv else 1
   top=root+V((math.cos(a)*R*.21,math.sin(a)*R*.21,h))
   stem([root,root.lerp(top,.55),top],[H*.011,H*.008,H*.003],i,5 if master else 3)
   if dead or harv:continue
   leaves=10 if master else 5 if near else 4 if mid else 2
   for j in range(leaves):
    t=.17+.67*j/max(1,leaves-1);p=root.lerp(top,t);b=a+j*2.399;tip=p+V((math.cos(b)*R*.76,math.sin(b)*R*.76,H*.025))
    stem([p,p.lerp(tip,.34)],[H*.004,H*.0015],i,3)
    leaf(p.lerp(tip,.25),tip,R*(.44-.13*t),5 if master else 3 if near else 2 if mid else 1,'lobed')
   if state=='mature':
    for j in range(3 if master else 2 if near else 1):
     b=a+j*2.399;p=top+V((math.cos(b)*R*.15,math.sin(b)*R*.15,-H*.10*j));petalflower(p,R*.13,12,5,.18)
  return m
 if shape=='marsh_marigold':
  n=13 if master else 6 if near else 4 if mid else 3
  for k in range(n):
   a=k*2.399;root=node(.01,a,R*.08);tip=node(H*(.38+.12*k/max(1,n-1)),a,R*(.51+.19*(k%2)))
   if harv:stem([root,root+V((0,0,H*.08))],[H*.012,H*.008],i,3);continue
   base=root.lerp(tip,.40);stem([root,base],[H*.012,H*.007],i,3)
   # Rounded kidney-shaped leaf with shallow basal notch, crenate margin.
   c=base.lerp(tip,.62);r=R*.34;N=20 if master else 13 if near else 9 if mid else 7;opening=.65;phase=a+PI
   edge=[]
   for j in range(N+1):
    theta=phase+opening/2+j/N*(TAU-opening);rr=r*(.94+.05*math.cos(j*2.4));edge.append(c+V((rr*math.cos(theta),rr*math.sin(theta),r*.07*math.sin(theta+1))))
   for j in range(N):m.face([c,edge[j],edge[j+1]],mat,0)
  if state=='mature':
   f=7 if master else 4 if near else 2 if mid else 1
   for k in range(f):
    a=k*2.399;root=node(.01,a,R*.10);p=node(H*(.78+.15*(k%2)),a,R*.47);stem([root,p],[H*.014,H*.007],i,3);petalflower(p,R*.20,13,6 if master else 5,.13)
  return m
 # Pickerelweed broad sagittate heart blades on stout stalks and upright blue/violet racemes.
 n=9 if master else 4 if near else 3 if mid else 2
 for k in range(n):
  a=k*2.399;root=node(.01,a,R*.10);h=H*(.61+.28*(k%3)/2)
  if harv:h*=.09
  p=root+V((math.cos(a)*R*.38,math.sin(a)*R*.38,h));stem([root,p],[H*.013,H*.008],i,4 if master or near else 3)
  if dead or harv:continue
  tip=p+V((math.cos(a)*R*.56,math.sin(a)*R*.56,H*.15))
  # Root-lobed sagittate leaf, not a generic spear.
  u=(tip-p).normalized();v=u.cross(V((0,0,1))).normalized();w=R*.33
  edge=[p,p-u*w*.12-v*w*.33,p+u*w*.20-v*w*.48,p+u*(tip-p).length*.50-v*w*.40,tip,p+u*(tip-p).length*.50+v*w*.40,p+u*w*.20+v*w*.48,p-u*w*.12+v*w*.33]
  c=(p+tip)*.48+V((0,0,w*.07))
  for j in range(len(edge)):m.face([c,edge[j],edge[(j+1)%len(edge)]],mat,0)
 if state=='mature':
  f=4 if master else 2 if near else 1
  for k in range(f):
   a=k*2.399;root=node(.01,a,R*.10);p=node(H*.70,a,R*.16);top=p+V((math.cos(a)*R*.045,math.sin(a)*R*.045,H*.27));stem([root,p,top],[H*.012,H*.008,H*.004],i,3)
   count=18 if master else 8 if near else 6 if mid else 4
   for j in range(count):
    t=(j+.5)/count;q=p.lerp(top,t);b=a+j*2.399;end=q+V((math.cos(b)*R*.09,math.sin(b)*R*.09,0))
    if master:petalflower(end,R*.047,15,6,.05)
    else:m.fruit(end,R*.048,R*.048,H*.018,15,4)
 return m

root=scene.collection;collection=bpy.data.collections.new('OriginFall flora exterior source');root.children.link(collection)
records=[];export_objs=[];masters=[]
for i,(name,resource,shape,H,R,bark,tile) in enumerate(DATA):
 aid=f'PLT-{IDS[i]:06}';col=bpy.data.collections.new(aid+' '+name);collection.children.link(col)
 pos=(i%5*14,i//5*14,0)
 rec={'id':aid,'name':name,'resource_reference':resource,'archetype':shape,'source':'docs/ecology/botany/originfall_plants_trees_crops_ecology_master_catalog_001_PLT_000001_000293.md.gz','source_sha':'0fdc1e4257db5b5e72108b595c32b13d5cc95318','scope':'Representative common-name visual archetype, not calibrated species statistics. Mature primary only. Juvenile, harvested and dead variants visual, not simulated. Marine algae use holdfasts and blades with no terrestrial reproductive organs.','lods':{},'states':{}}
 for lod in ['MASTER','R0','R1','R2']:
  obj=create(i,lod).obj(aid+'_'+lod,col,pos if lod=='MASTER' else (0,0,0));obj['asset_id']=aid;obj['tier']=lod;obj.data.calc_loop_triangles();rec['lods'][lod]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)}
  if lod=='MASTER':masters.append(obj)
  else:export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 for state in ['seedling','harvested','dead']:
  obj=create(i,'R1',state).obj(aid+'_'+state,col,(0,0,0));obj['asset_id']=aid;obj['state']=state;obj.data.calc_loop_triangles();rec['states'][state]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)};export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Aquatic_Woodland_Flora_018.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
g=out/'Aquatic_Woodland_Flora_018.glb';bpy.ops.export_scene.gltf(filepath=str(g),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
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
 for label in ['MASTER']:
  ob=bpy.data.objects[aid+'_'+label];ob.location=base;ob.hide_set(False);ob.hide_render=False
  pt=base+V((0,0,master.dimensions.z*.49));cam.location=pt+V((13,-17,32 if IDS[i] in (185,186) else 10 if IDS[i] in (190,192) else 17));aim(cam,pt);cam.data.ortho_scale=max(.35,span*1.35)
  scene.render.resolution_x=420 if label in ['MASTER','R0'] else 256;scene.render.resolution_y=scene.render.resolution_x;scene.cycles.samples=18 if label in ['MASTER','R0'] else 9
  scene.render.filepath=str(out/f'{aid}_{label}.png');bpy.ops.render.render(write_still=True);ob.hide_render=True
  if ob!=master:ob.location=(0,0,0)
(out/'manifest.json').write_text(json.dumps({'pack':'Aquatic and Woodland Flora 018','records':records,'blender':bpy.app.version_string,'notes':'Original exterior botanical architecture, two shared atlases; no gameplay or physical FPS measurement.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ['MASTER','R0','R1','R2']]) for r in records])
