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
IDS=[170,171,173,174,175,176,177,178,179,180]
DATA=[
 ('Sandalwood','sandalwood_heartwood','sandalwood',5.8,2.3,10,0),
 ('Common reed','common_reed','reed',2.4,.53,15,1),
 ('Papyrus','papyrus_stalk','papyrus',2.7,.75,15,2),
 ('Bulrush','bulrush_stem','bulrush',1.8,.54,15,3),
 ('Sedge','sedge_fiber','sedge',.90,.44,15,4),
 ('Water lily','water_lily_seed','water_lily',.64,1.02,15,5),
 ('Lotus','lotus_rhizome','lotus',1.32,1.12,15,6),
 ('Kelp','kelp','kelp',2.7,.70,15,7),
 ('Nori seaweed','nori_seaweed','nori',.36,.27,15,8),
 ('Dulse seaweed','dulse_seaweed','dulse',.55,.33,15,9),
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
 name,resource,shape,H,R,bark,tile=DATA[i];m=Mesh(181700+i*617);rng=m.r
 master=lod=='MASTER';near=lod=='R0';mid=lod=='R1';far=lod=='R2'
 scale=.29 if state=='seedling' else 1.;H*=scale;R*=scale;dead=state=='dead';harv=state=='harvested';mat=14 if dead else i
 def node(z,a=0,r=0):return V((r*math.cos(a),r*math.sin(a),z))
 def stem(ps,rs,t=15,sides=None):m.tube(ps,rs,14 if dead else t,sides or (7 if master else 5 if near else 3))
 def strap(q,tip,w,segments=3,t=mat,cur=.10):blade(m,q,tip,w,segments,t,'lance',cur)
 def flatleaf(q,tip,w,segments=4,t=mat,shape='ruffled'):broadleaf(m,q,tip,w,segments,t,shape,.055)
 if shape=='sandalwood':
  # Small rounded evergreen crown; sinuous branches, dark drupes in mature sprays.
  height=H*(.17 if harv else 1)
  trunk=[node(.015),node(height*.29,.6,R*.025),node(height*.58,1.8,R*.06),node(height*.92,.9,R*.08)]
  stem(trunk,[H*.035,H*.026,H*.014,H*.003],10)
  if harv:return m
  n=10 if master else 7 if near else 4 if mid else 3
  for k in range(n):
   a=k*2.399+.53;t=k/max(1,n-1);z=H*(.30+.41*t);p=node(z,a,R*.05);q=node(H*(.65+.27*t),a,R*(.99-.32*t))
   stem([p,p.lerp(q,.55)+V((0,0,-H*.025)),q] if near or master else [p,q],[H*.011,H*.005,H*.001] if near or master else [H*.011,H*.001],10)
   if dead:continue
   groups=5 if master else 3 if near or mid else 2
   cards=9 if master else 4 if near or far else 3
   for j in range(groups):
    c=p.lerp(q,.58+.40*j/max(1,groups-1))
    for k2 in range(cards):
     yaw=a+k2*TAU/cards+j*.53;u=V((math.cos(yaw),math.sin(yaw),.04));v=V((-math.sin(yaw)*.44,math.cos(yaw)*.44,.90));rr=R*(.82-.21*t)
     m.card(c+u*rr*.18,u,v,rr,rr*.95,0 if state=='mature' else 10)
  return m
 if shape in ('reed','papyrus','bulrush','sedge'):
  # Different wetland architecture: articulated reed culms and airy panicle,
  # leafless tall papyrus with umbrella, rounded bulrush shoots/lateral nutlets,
  # and low sedge tussock with triangular stems and segmented hanging spikelets.
  n=12 if master else 5 if near else (3 if shape=='papyrus' else 4) if mid else (3 if shape=='papyrus' else 4)
  for k in range(n):
   a=k*2.399+.12;rr=R*(.12+.43*(k%4)/3);q=node(.012,a,rr);h=H*(.74+.26*((k*7)%n)/max(1,n-1))
   top=q+V((math.cos(a)*R*.20,math.sin(a)*R*.20,h))
   if harv:
    stem([q,q+V((0,0,H*.095))],[H*.010,H*.009],15);continue
   w=H*(.006 if shape=='reed' else .014 if shape=='papyrus' else .012 if shape=='bulrush' else .006)
   sides=3 if shape=='sedge' else 5 if master or near else 3
   steps=5 if master and shape=='reed' else 3 if near and shape=='reed' else 2 if master else 1
   ps=[q.lerp(top,j/steps) for j in range(steps+1)]
   stem(ps,[w*(1-.4*j/steps) for j in range(steps+1)],15,sides)
   if dead:
    if shape=='papyrus':
     for k2 in range(5 if master else 3):
      b=a+k2*TAU/5;stem([top,top+V((math.cos(b)*R*.2,math.sin(b)*R*.2,-H*.08))],[w*.28,w*.07],14,3)
    continue
   if shape=='reed':
    leaves=6 if master else 3 if near else 2 if mid else 1
    for j in range(leaves):
     t=.20+.59*j/max(1,leaves-1);p=q.lerp(top,t);b=a+(j%2)*PI+.28*j;tip=p+V((math.cos(b)*R*.95,math.sin(b)*R*.95,H*(.08-.13*t)))
     strap(p,tip,R*.115,5 if master else 3 if near else 2 if mid else 1)
    if state=='mature':
     # Plume is irregular tawny feather-like panicle, not the cattail cylinder.
     crown=top+V((0,0,H*.045));branches=13 if master else 5 if near else 3 if mid else 2
     for j in range(branches):
      b=a+j*2.399;p=top.lerp(crown,(j+1)/(branches+1));tip=p+V((math.cos(b)*R*.18,math.sin(b)*R*.18,H*.075*(1-j/(branches*1.75))))
      stem([p,tip],[w*.33,w*.08],11,3);m.card(p.lerp(tip,.64),tip-p,V((math.cos(b),math.sin(b),.2)),H*.092,R*.18,1)
   elif shape=='papyrus':
    # Terminal rays diverge into a characteristic broad green umbrella.
    rays=22 if master else 9 if near else 7 if mid else 5
    for j in range(rays):
     b=a+j*TAU/rays;length=R*(.53+.19*math.sin(j*2.6));p=top+V((math.cos(b)*length*.57,math.sin(b)*length*.57,H*.035));tip=top+V((math.cos(b)*length,math.sin(b)*length,-H*.045))
     if master:
      stem([top,p,tip],[w*.20,w*.10,w*.035],2,3)
      strap(p,tip+V((math.cos(b)*R*.12,math.sin(b)*R*.12,-H*.01)),R*.045,2,2)
      if state=='mature' and j%3==0:m.fruit(tip,R*.026,R*.026,H*.012,11,4)
     else:
      strap(top,tip,R*.046,3 if near else 2 if mid else 1,2,.18)
      if near and state=='mature' and (j%5==0):m.fruit(tip,R*.026,R*.026,H*.012,11,3)
   elif shape=='bulrush':
    # Bare rounded upright culms have several basal foliage straps and distinct
    # brown lateral clusters beneath a tall continuing bract.
    for j in range(5 if master else 3 if mid else 2 if near or far else 1):
     b=a+j*2.399;strap(q,q+V((math.cos(b)*R*.70,math.sin(b)*R*.70,h*.60)),R*.075,4 if master else 2 if near else 1)
    if state=='mature':
     p=q.lerp(top,.83);b=a+.8;tip=p+V((math.cos(b)*R*.22,math.sin(b)*R*.22,h*.025))
     stem([p,tip],[w*.30,w*.10],11,3)
     for j in range(7 if master else 3 if near else 1):m.fruit(tip+V((math.cos(j*2.399)*R*.057,math.sin(j*2.399)*R*.057,h*.012*j)),R*.052,R*.052,h*.022,11,4)
   else:
    # Basal sedge tuft fans outward rather than a line of tall bare stalks.
    for j in range(6 if master else 3 if near or mid else 2):
     b=a+j*2.399;strap(q,q+V((math.cos(b)*R*.88,math.sin(b)*R*.88,h*(.48+.08*j))),R*.058,4 if master else 2 if near else 1)
    if state=='mature':
     for j in range(5 if master else 3 if near else 2 if mid else 1):
      p=top+V((math.cos(a)*R*.055,math.sin(a)*R*.055,-h*.038*j))
      m.fruit(p,R*.032,R*.032,h*.035,11,4)
  return m
 if shape in ('water_lily','lotus'):
  # Floating lily pads are notched/flat. Lotus leaves are peltate, round,
  # raised on stalks with cupped surfaces and elevated pink flowers/seed heads.
  count=12 if master else 5 if near else 4 if mid else 3
  for k in range(count):
   a=k*2.399;rad=R*(.27+.46*(k%3)/2);z=H*(.015+.04*(k%2)) if shape=='water_lily' else H*(.37+.24*((k*7)%count)/max(1,count-1))
   if harv:z=H*.035
   c=node(z,a,rad);q=node(.005,a,rad*.13);r=R*(.34+.08*math.sin(k*2.1))
   stem([q,c],[max(.004,H*.016),max(.003,H*.008)],15,3 if not master else 5)
   if harv:continue
   n=24 if master else 16 if near else 10 if mid else 7
   opening=.42 if shape=='water_lily' else 0
   phase=a+.5;edge=[];inner=[]
   for j in range(n+(1 if opening else 0)):
    theta=phase+opening*.5+j/(n if opening else n)*(TAU-opening);rr=r*(.94+.045*math.sin(theta*7+k))
    edge.append(c+V((rr*math.cos(theta),rr*math.sin(theta),(r*.095 if shape=='lotus' else r*.013)*(1+.3*math.sin(theta*4)))))
    inner.append(c+V((rr*.47*math.cos(theta),rr*.47*math.sin(theta),0)))
   # Center fan (no duplicated endpoint or degenerate triangles); preserve notch.
   if near or master:
    for j in range(n):
     z2=(j+1)%len(edge)
     def pad_uv(pt):return (.5+(pt.x-c.x)/r*.48,.5+(pt.y-c.y)/r*.48)
     ps=[c,inner[j],inner[z2]];m.face(ps,mat,0,[pad_uv(pt) for pt in ps])
     ps=[inner[j],edge[j],edge[z2],inner[z2]];m.face(ps,mat,0,[pad_uv(pt) for pt in ps])
   else:
    for j in range(n):
     z2=(j+1)%len(edge);ps=[c,edge[j],edge[z2]]
     m.face(ps,mat,0,[(.5+(pt.x-c.x)/r*.48,.5+(pt.y-c.y)/r*.48) for pt in ps])
  if state=='mature':
   flowers=3 if master else 2 if near else 1
   for j in range(flowers):
    a=j*2.399+.7;pt=node(H*(.14 if shape=='water_lily' else .92),a,R*.36);stem([node(.005,a,R*.10),pt],[max(.003,H*.014),max(.002,H*.007)],15,3)
    petals=20 if master else 11 if near else 7 if mid else 5
    radius=R*(.18 if shape=='water_lily' else .22)
    bands=3 if master else 2 if near else 1
    for band in range(bands):
     for k in range(petals):
      b=k*TAU/petals+band*.22;u=V((math.cos(b),math.sin(b),0));v=V((-math.sin(b),math.cos(b),0));c=pt+V((0,0,band*radius*.08));r=radius*(1-.22*band)
      # Cupped petals with central fold and natural tapered tips.
      m.face([c+u*r*.10,c+u*r*.55-v*r*.20+V((0,0,r*.13)),c+u*r+V((0,0,r*((.47 if shape=='lotus' else .29)+.19*band))),c+u*r*.55+v*r*.20+V((0,0,r*.13))],12 if shape=='water_lily' else 13,0)
    m.fruit(pt+V((0,0,radius*.12)),radius*.23,radius*.23,radius*.17,15,5 if near else 4)
  return m
 # Algal exterior: holfast anchors living thallus; no terrestrial organs.
 def ribbon(root,tip,width,n,phase,profile):
  root,tip=V(root),V(tip);D=tip-root;L=D.length;lat=D.cross(V((0,0,1)))
  if lat.length<.001:lat=V((1,0,0))
  lat.normalize();normal=lat.cross(D).normalized();rows=[]
  for j in range(n+1):
   t=j/n;fac=math.sin(PI*t)**(.55 if profile=='broad' else .84)
   fac*=1+.13*math.sin(9*PI*t+phase) if profile!='kelp' else 1+.20*math.sin(7*PI*t+phase)
   W=max(.002,width*fac)
   C=root+D*t+lat*(L*.059*math.sin(PI*t*2.2+phase)*math.sin(PI*t))+normal*(L*.075*math.sin(PI*t*3+phase)*math.sin(PI*t))
   twist=.31*math.sin(t*4+phase);side=lat*math.cos(twist)+normal*math.sin(twist)
   rows.append((C-side*W*.5+normal*W*.055*math.cos(j*1.9+phase),C,C+side*W*.5+normal*W*.055*math.sin(j*1.8+phase)))
  for j in range(n):
   a,b=rows[j],rows[j+1];t=j/n;T=(j+1)/n
   m.face([a[0],b[0],b[1],a[1]],mat,0,[(0,t),(0,T),(.5,T),(.5,t)])
   m.face([a[1],b[1],b[2],a[2]],mat,0,[(.5,t),(.5,T),(1,T),(1,t)])
 n=10 if master else 5 if near else 4 if mid else 3
 m.fruit(node(H*.025),R*.105,R*.105,H*.028,14 if dead else 11,5 if not master else 9)
 for k in range(n):
  a=k*2.399+.12;h=H*(.66+.31*((k*7)%n)/max(1,n-1));root=node(H*.035,a,R*.035)
  if harv:
   m.tube([root,root+V((0,0,H*.075))],[H*.012,H*.006],mat,3);continue
  if dead:h*=.42
  if shape=='kelp':
   upper=root+V((math.cos(a)*R*.33,math.sin(a)*R*.33,h*.30))
   stem([root,root.lerp(upper,.5),upper],[H*.009,H*.007,H*.004],mat,4 if master or near else 3)
   for j in range(4 if master else 2 if near or mid else 1):
    b=a+j*1.5;start=upper.lerp(root,.12*j);tip=start+V((math.cos(b)*R*(.64+.15*j),math.sin(b)*R*(.64+.15*j),h*(.69-.11*j)))
    ribbon(start,tip,R*(.38-.05*j),14 if master else 7 if near else 4 if mid else 3,b,'kelp')
  elif shape=='nori':
   tip=root+V((math.cos(a)*R*.96,math.sin(a)*R*.96,h*.74))
   ribbon(root,tip,R*.62,16 if master else 9 if near else 5 if mid else 3,a,'broad')
  else:
   center=root+V((math.cos(a)*R*.38,math.sin(a)*R*.38,h*.49))
   ribbon(root,center,R*.18,10 if master else 4 if near else 2,a,'lobe')
   for j in range(4 if master else 3 if near or mid else 2):
    b=a+(j-1)*.95;tip=center+V((math.cos(b)*R*.54,math.sin(b)*R*.54,h*(.42-.06*j)))
    ribbon(center,tip,R*.24,12 if master else 6 if near else 3 if mid else 2,b,'lobe')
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
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Wetland_Marine_Flora_017.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
g=out/'Wetland_Marine_Flora_017.glb';bpy.ops.export_scene.gltf(filepath=str(g),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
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
  pt=base+V((0,0,master.dimensions.z*.49));cam.location=pt+V((13,-17,17));aim(cam,pt);cam.data.ortho_scale=max(.35,span*1.35)
  scene.render.resolution_x=420 if label in ['MASTER','R0'] else 256;scene.render.resolution_y=scene.render.resolution_x;scene.cycles.samples=18 if label in ['MASTER','R0'] else 9
  scene.render.filepath=str(out/f'{aid}_{label}.png');bpy.ops.render.render(write_still=True);ob.hide_render=True
  if ob!=master:ob.location=(0,0,0)
(out/'manifest.json').write_text(json.dumps({'pack':'Wetland and Marine Flora 017','records':records,'blender':bpy.app.version_string,'notes':'Original exterior botanical architecture, two shared atlases; no gameplay or physical FPS measurement.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ['MASTER','R0','R1','R2']]) for r in records])
