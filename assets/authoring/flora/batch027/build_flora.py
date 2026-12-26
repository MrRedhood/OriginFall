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
 if alpha:
  nt.links.new(t.outputs['Alpha'],bs.inputs['Alpha']);m.surface_render_method='DITHERED';m.alpha_threshold=.42
  # Glowfern subtle emissive foliage is canonical. A black-everywhere-else
  # shared emission atlas means no other plant emits and no added dynamic light.
  emi=bpy.data.images.load(str(tex/'flora_emission.png'));emi.pack()
  e=nt.nodes.new('ShaderNodeTexImage');e.image=emi;e.interpolation='Linear';nt.links.new(e.outputs['Color'],bs.inputs['Emission Color']);bs.inputs['Emission Strength'].default_value=.30
 return m
MATS=[material('OriginFall Flora Opaque',tex/'flora_bark_fruit.jpg',False),material('OriginFall Flora Cutout',tex/'flora_sprays.png',True)]
# Dimensions representative, source profile common-name archetype, not scientific calibrated stats.
IDS=[283,284,285,286,287,288,289,290,291,292,293]
DATA=[
 ('Ironroot tree',None,'ironroot_tree',13.0,5.0,0,0),
 ('Mistcap reed',None,'mistcap_reed',1.73,.52,1,1),
 ('Starglass cactus',None,'starglass_cactus',2.32,.83,2,2),
 ('Glowfern',None,'glowfern',.71,.58,3,3),
 ('Stormbark cedar',None,'stormbark_cedar',16.2,4.5,4,4),
 ('Deepwater ribbonweed',None,'deepwater_ribbonweed',1.86,.55,5,5),
 ('Amberfruit vine',None,'amberfruit_vine',2.35,.88,12,6),
 ('Ashflower bush',None,'ashflower_bush',.86,.69,12,7),
 ('Frostsilk grass',None,'frostsilk_grass',.75,.37,8,8),
 ('Skyvine',None,'skyvine',3.13,.92,12,9),
 ('Duskberry shrub',None,'duskberry_shrub',1.38,1.05,12,10),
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
# Original fictional exterior anatomy based on canonical names and specified
# harvest/appearance traits; visual representation is provisional, not scientific
# stats or invented mechanics. No night lighting entities besides Glowfern emissive.
def blade(m,root,tip,width,segments,tile,shape='lance',curv=.10):
 root,tip=V(root),V(tip);D=tip-root;lat=D.cross(V((0,0,1)))
 if lat.length<.001:lat=V((1,0,0))
 lat.normalize();norm=lat.cross(D).normalized();L=D.length
 if segments==1:
  c=root+D*.45+V((0,0,L*curv));m.face([root,c-lat*width*.50,tip,c],tile,0,[(.5,0),(0,.45),(.5,1),(.5,.45)]);m.face([root,c,tip,c+lat*width*.50],tile,0,[(.5,0),(.5,.45),(.5,1),(1,.45)]);return
 rows=[]
 for j in range(segments+1):
  t=j/segments;w=max(.001,width*math.sin(PI*t)**(.55 if shape in ('oval','ruffled') else .9))
  if shape=='ruffled':w*=.86+.14*math.cos(j*2.5)
  c=root+D*t+V((0,0,L*curv*math.sin(PI*t)));edge=norm*w*.12
  rows.append((c-lat*w*.5+edge,c,c+lat*w*.5+edge))
 for j in range(segments):
  a,b=rows[j],rows[j+1];t=j/segments;T=(j+1)/segments
  m.face([a[0],b[0],b[1],a[1]],tile,0,[(0,t),(0,T),(.5,T),(.5,t)])
  m.face([a[1],b[1],b[2],a[2]],tile,0,[(.5,t),(.5,T),(1,T),(1,t)])
def ribbon(m,q,t,w,n,phase,tile):
 q,t=V(q),V(t);D=t-q;L=D.length;lat=D.cross(V((0,0,1)))
 if lat.length<.001:lat=V((1,0,0))
 lat.normalize();normal=lat.cross(D).normalized();rows=[]
 if n==1:
  c=q+D*.46+normal*L*.10;m.face([q,c-lat*w*.5,t,c],tile,0,[(.5,0),(0,.46),(.5,1),(.5,.46)]);m.face([q,c,t,c+lat*w*.5],tile,0,[(.5,0),(.5,.46),(.5,1),(1,.46)]);return
 for j in range(n+1):
  u=j/n;W=max(.001,w*math.sin(PI*u)**.64*(1+.18*math.sin(PI*u*5+phase)))
  c=q+D*u+lat*(L*.13*math.sin(PI*u*2+phase)*math.sin(PI*u))+normal*(L*.11*math.sin(PI*u*3+phase)*math.sin(PI*u))
  tilt=.43*math.sin(u*5+phase);side=lat*math.cos(tilt)+normal*math.sin(tilt);rows.append((c-side*W*.5,c,c+side*W*.5))
 for j in range(n):
  a,b=rows[j],rows[j+1];u=j/n;v=(j+1)/n
  m.face([a[0],b[0],b[1],a[1]],tile,0,[(0,u),(0,v),(.5,v),(.5,u)])
  m.face([a[1],b[1],b[2],a[2]],tile,0,[(.5,u),(.5,v),(1,v),(1,u)])
def star_tube(m,ps,rs,tile,n=12,ribs=6):
 ps=[V(p) for p in ps];rings=[]
 for j,p in enumerate(ps):
  axis=(ps[min(len(ps)-1,j+1)]-ps[max(0,j-1)]).normalized();u=axis.cross(V((0,0,1)))
  if u.length<.04:u=axis.cross(V((0,1,0)))
  u.normalize();v=axis.cross(u).normalized();ring=[]
  for k in range(n):
   a=k*TAU/n;r=rs[j]*(1+.23*math.cos(ribs*a));ring.append(p+r*(u*math.cos(a)+v*math.sin(a)))
  rings.append(ring)
 for j in range(len(ps)-1):
  for k in range(n):
   q=(k+1)%n;m.face([rings[j][k],rings[j][q],rings[j+1][q],rings[j+1][k]],tile,0,[(0,j/(len(ps)-1)),(1,j/(len(ps)-1)),(1,(j+1)/(len(ps)-1)),(0,(j+1)/(len(ps)-1))])
 m.face(list(reversed(rings[0])),tile,0);m.face(rings[-1],tile,0)
def flower(m,c,r,tile,n=5):
 c=V(c)
 for j in range(n):
  a=j*TAU/n;u=V((math.cos(a),math.sin(a),0));v=V((-math.sin(a),math.cos(a),0))
  m.face([c+u*r*.09,c+u*r*.52-v*r*.30,c+u*r*.94-v*r*.20+V((0,0,r*.20)),c+u*r,c+u*r*.94+v*r*.20+V((0,0,r*.20)),c+u*r*.52+v*r*.30],tile,0)
def create(i,lod,state='mature'):
 name,resource,shape,H,R,bark,tile=DATA[i];m=Mesh(283027+i*1061);rng=m.r
 master=lod=='MASTER';near=lod=='R0';mid=lod=='R1';far=lod=='R2';juv=state=='seedling';dead=state=='dead';harv=state=='harvested'
 if juv:H*=.22 if i in (0,4) else .30;R*=.28
 mat=14 if dead else i
 def node(z,a=0,r=0):return V((r*math.cos(a),r*math.sin(a),z))
 def tube(ps,rs,t=None,n=None):m.tube(ps,rs,14 if dead else (bark if t is None else t),n or (7 if master else 5 if near else 3))
 def card(c,a,w,h,idx):
  e=rng.uniform(.28,.95);u=V((math.cos(a),math.sin(a),.045));v=V((-math.sin(a)*math.sqrt(1-e*e),math.cos(a)*math.sqrt(1-e*e),e))
  roll=rng.uniform(-.65,.65);u,v=u*math.cos(roll)+v*math.sin(roll),v*math.cos(roll)-u*math.sin(roll)
  m.card(c,u,v,w,h,idx)
 if i in (0,4):
  # Ironroot: chunky fluted buttress and wide hardwood canopy. Stormbark
  # cedar: upright conifer-like trunk, horizontal irregular sprays and deep
  # fissured bark. Visual suggestions only, no physical wood stats.
  tr=H*(.056 if i==0 else .034);h=H*(.10 if harv else .94);a0=i*.79+.45
  ps=[node(.01),node(h*.19,a0,R*.05),node(h*.43,a0,R*.09),node(h*.72,a0,R*.06),node(h,a0,R*.10)]
  if harv:ps=[node(.007),node(h*.55,a0,R*.023),node(h,a0,R*.04)];rs=[tr*1.14,tr*.81,tr*.78]
  else:rs=[tr*1.12,tr*.79,tr*.53,tr*.31,tr*.07]
  tube(ps,rs,i,12 if master else 8 if near else 5 if mid else 4)
  if harv:return m
  if i==0:
   n=12 if master else 5 if near else 3
   for k in range(n):
    a=k*TAU/n+a0;q=node(.016,a,tr*2.05);p=node(H*.12,a,tr*.53);tube([p,q],[tr*.43,tr*.12],0,5 if master else 4 if near else 3)
  n=18 if master else 7 if near else 4 if mid else 3
  if juv:n=3
  for k in range(n):
   a=k*2.399+a0;t=k/max(1,n-1)
   if i==0:
    z=H*(.27+.47*t);p=node(z,a0,R*.07);rr=R*(.90+.27*math.sin(PI*t)-.31*t);tip=node(H*(.53+.42*t),a,rr);q=p.lerp(tip,.53)+node(-H*.03,a,R*.075)
   else:
    z=H*(.25+.66*t);p=node(z,a0,R*.07);rr=R*(.95*(1-t)**.62+.08);tip=node(min(H*.975,z+H*(.04+.035*t)),a,rr);q=p.lerp(tip,.50)+node(-H*.018,a,R*.05)
   rr2=tr*(.32-.17*t)
   tube([p,q,tip] if master or near else [p,tip],[rr2,rr2*.63,rr2*.14] if master or near else [rr2,rr2*.12],i,5 if master or near else 3)
   if dead:continue
   if master:
    for j in range(3):
     b=a+(j-1)*.66;start=q.lerp(tip,.23+.28*j);end=start+node(H*.054,b,rr*.35);tube([start,end],[rr2*.32,rr2*.08],i,5)
   groups=5 if master else 3 if near else 2
   cards=7 if master else 3 if near or mid else 2
   for j in range(groups):
    c=(p if i==4 else q).lerp(tip,.17+.83*j/max(1,groups-1))
    for k2 in range(cards):
     b=a+k2*TAU/cards+j*1.23;w=R*(.88 if i==0 else max(.45,.99*(1-.57*t)));hh=R*(.76 if i==0 else 1.34)
     card(c+node(.008,b,w*.14),b,w*(1.18 if far else 1),hh*(1.18 if far else 1),i if state=='mature' else i+11)
  return m
 if i==1:
  # Wetland reed culms, narrow long blades and pale clustered cap panicles.
  # No mist effect or filtration simulation is created.
  n=24 if master else 6 if near else 3
  if juv:n=4
  if harv:n=3
  for k in range(n):
   a=k*2.399;h=H*(.65+.33*(k%5)/4);q=node(.006,a,R*.075);p=node(h*.46,a,R*.15);top=node(h*.85,a,R*.31)
   if harv:p=node(H*.045,a,R*.12);top=node(H*.09,a,R*.14)
   rr=H*.011;tube([q,p,top],[rr,rr*.66,rr*.35],1,6 if master else 3)
   if dead or harv:continue
   leaves=7 if master else 3 if near else 2
   for j in range(leaves):
    f=.16+.68*j/max(1,leaves-1);root=q.lerp(top,f);b=a+j*2.399;end=root+node(H*.16,b,R*.76)
    blade(m,root,end,R*.11,6 if master else 3 if near else 1,1,'lance',.17)
   if state=='mature':
    n2=7 if master else 2 if near or mid else 1
    for j in range(n2):
     b=a+j*2.399;c=top+node(H*(.07+.02*(j%3)),b,R*.15);tube([top,c],[rr*.37,rr*.14],13,3)
     # Actual compact plume/seed head cluster, pale visual from name only.
     m.fruit(c,R*.054,R*.054,H*.022,13,5 if master else 4)
  return m
 if i==2:
  # Cactus tissue stores water; pale waxy star-ribbed columns and broad
  # ornamental fruit, not inorganic glass, no invented crystal powers.
  n=8 if master else 5 if near else 3 if mid else 2
  if juv:n=2
  if harv:n=3
  for k in range(n):
   a=k*2.399;h=H*(.63+.33*(k%4)/3);q=node(.006,a,R*.11);p=node(h*.46,a,R*.38);t=node(h*.83,a,R*.57);end=node(h,a,R*.61)
   if harv:p=node(H*.055,a,R*.16);t=node(H*.09,a,R*.19);end=node(H*.11,a,R*.21)
   r=R*(.19+.025*(k%3));ps=[q,p,t,end] if master or near else [q,p,end];rs=[r*.86,r,r*.92,r*.21] if master or near else [r*.90,r,r*.22]
   star_tube(m,ps,rs,mat,16 if master else 10 if near else 6 if mid else 5,8 if master else 5 if near else 3 if mid else 2)
   if dead or harv:continue
   if master or near:
    for j in range(15 if master else 6):
     f=.12+.75*j/max(1,(14 if master else 5));b=j*2.399;root=q.lerp(t,f)+node(0,b,r*.96);tip=root+node(r*.46,b,r*.31);v=V((-math.sin(b),math.cos(b),0))*r*.034
     m.face([root-v,root+v,tip],15,0)
   if state=='mature' and k%2==0:
    c=end+node(-H*.036,a,r*.32);m.fruit(c,r*.66,r*.66,r*.78,11,10 if master else 6 if near else 4)
  return m
 if i==3:
  # Glowfern distinct curved tapered fronds; actual faint emissive foliage
  # atlas region only. No dynamic light, no magic actions, no flowers/seeds.
  n=20 if master else 9 if near else 6 if mid else 4
  if juv:n=4
  if harv:n=3
  for k in range(n):
   a=k*2.399;t=k%4/3;q=node(.007,a,R*.06);p=node(H*(.48+.37*t),a,R*.32);end=node(H*(.54+.39*t),a,R*(.88-.22*t))
   if harv:p=node(H*.045,a,R*.12);end=node(H*.09,a,R*.16)
   tube([q,p,end],[H*.016,H*.009,H*.003],3,5 if master else 3)
   if dead or harv:continue
   segments=10 if master else 5 if near else 3 if mid else 2
   v=V((-math.sin(a),math.cos(a),.04));W=R*.65;control=p*2-(q+end)*.5;rows=[]
   for j in range(segments+1):
    f=j/segments;c=q*(1-f)**2+control*(2*f*(1-f))+end*f*f;w=W*(.56+.44*math.sin(PI*f))*(1-.22*f);edge=V((0,0,w*.10));rows.append([c-v*w*.5+edge,c,c+v*w*.5+edge])
   for j in range(segments):
    x,y=rows[j],rows[j+1];f=j/segments;F=(j+1)/segments;idx=3 if state=='mature' else 14
    m.face([x[0],x[1],y[1],y[0]],idx,1,[(0,f),(.5,f),(.5,F),(0,F)]);m.face([x[1],x[2],y[2],y[1]],idx,1,[(.5,f),(1,f),(1,F),(.5,F)])
  return m
 if i==5:
  # Deepwater ribbonweed representative anchored aquatic foliage, free
  # water-column movement implied by actual curved lamina only. No environment mesh.
  n=34 if master else 14 if near else 9 if mid else 6
  if juv:n=4
  if harv:n=4
  for k in range(n):
   a=k*2.399;h=H*(.59+.39*(k%5)/4);q=node(.004,a,R*.08);end=node(h,a,R*(.51+.46*(k%4)/3))
   if harv:end=node(H*.07,a,R*.12)
   if dead:end=node(H*.26,a,R*.84)
   ribbon(m,q,end,R*.15,13 if master else 6 if near else 3 if mid else 2,a,mat)
  return m
 if i in (6,9):
  # Two distinct climbing vines: Amberfruit looping curled stems with
  # amber fleshy fruits; Skyvine longer ascending tendrils and pointed
  # leaf blades, smaller clustered dark blue fruits. Host support external.
  n=5 if master else 2
  if juv:n=1
  for k in range(n):
   segs=13 if master else 8 if near else 6 if mid else 4
   ps=[node(H*j/segs*(.86+.12*(k%3)/2),k*2.399+j*(.83 if i==6 else .58),R*(.21+.09*math.sin(j*1.17))) for j in range(segs+1)]
   if harv:ps=[node(.007),node(H*.09,.5,R*.12)]
   tube(ps,[R*(.034-.018*j/max(1,len(ps)-1)) for j in range(len(ps))],12,5 if master else 4 if near else 3)
   if dead or harv:continue
   leaves=14 if master else 7 if near else 4
   for j in range(leaves):
    f=.10+.84*j/max(1,leaves-1);p=ps[min(segs,int(f*segs))];a=k*2.399+j*2.399;tip=p+node(H*.055 if i==6 else H*.085,a,R*(.68 if i==6 else .78));blade(m,p,tip,R*(.32 if i==6 else .23),6 if master else 3 if near else 2 if mid else 1,i,'oval' if i==6 else 'lance',.12)
    if master or near:
     # visible curling tendril around the absent external climbing support
     if j in (1,4):
      points=[p+node(H*.015*l,a+l*.80,R*.085) for l in range(6 if master else 4)]
      tube(points,[R*.008]*(6 if master else 4),i,3)
    if state=='mature' and j%3==1:
     c=p+node(-H*.055,a,R*.235);tube([p,c],[R*.016,R*.008],i,3)
     nfruit=3 if master else 2 if near else 1
     for l in range(nfruit):
      b=a+l*2.399;fc=c+node(-H*.025*l,b,R*.072);rr=R*(.12 if i==6 else .077)
      m.fruit(fc,rr,rr*(.91 if i==6 else .95),rr*(1.10 if i==6 else 1.23),11 if i==6 else 15,7 if master else 5 if near else 4)
  return m
 if i in (7,10):
  # Low rounded fictional shrubs, Ashflower warm pale clustered flowers
  # on gray-green woody form; Duskberry dark violet berries on deep green-blue
  # low dense foliage. Fire-following nectar is canon, no fire event mechanics.
  n=16 if master else 7 if near else 4 if mid else 3
  if juv:n=3
  if harv:n=3
  for k in range(n):
   a=k*2.399;t=k%4/3;q=node(.006,a,R*.09);p=node(H*.43,a,R*.34);top=node(H*(.68+.30*t),a,R*(.81-.16*t))
   if harv:p=node(H*.05,a,R*.15);top=node(H*.10,a,R*.19)
   tr=H*.031;tube([q,p,top],[tr,tr*.53,tr*.10],12,5 if master or near else 3)
   if dead or harv:continue
   groups=5 if master else 3 if near else 2
   cards=6 if master else 3 if near or mid else 2
   for j in range(groups):
    c=p.lerp(top,.13+.86*j/max(1,groups-1))
    for l in range(cards):
     b=a+l*TAU/cards+j*.80;card(c+node(.003,b,R*.08),b,R*(.53 if i==7 else .61),H*.48,i if state=='mature' else i+11)
   if state=='mature' and k%2==0:
    c=top+node(H*.032,a,R*.04)
    if i==7:
     count=6 if master else 3 if near else 1
     for j in range(count):
      b=j*2.399;p=c+node(H*.01,b,R*.08);flower(m,p,R*.075,11,5 if master else 4)
    else:
     count=8 if master else 3 if near else 1
     for j in range(count):
      b=j*2.399;p=c+node(-H*.052,b,R*.066);m.fruit(p,R*.047,R*.047,R*.054,15,6 if master else 4)
  return m
 # Frostsilk long narrow silvery pale cold-biome grass blades and delicate
 # pale fiber-bearing seed heads. Fiber/insulation property remains not simulated.
 n=28 if master else 12 if near else 8 if mid else 5
 if juv:n=4
 if harv:n=4
 for k in range(n):
  a=k*2.399;t=k%4/3;q=node(.005,a,R*.06);p=node(H*(.44+.36*t),a,R*(.72-.24*t))
  if harv:p=node(H*.075,a,R*.13)
  if dead:p=node(H*.27,a,R*.75)
  blade(m,q,p,R*.085,10 if master else 5 if near else 3 if mid else 2,mat,'lance',.23)
 if state=='mature':
  n=13 if master else 6 if near else 4 if mid else 3
  for k in range(n):
   a=k*2.399;q=node(.006,a,R*.08);p=node(H*(.76+.20*(k%3)/2),a,R*.34);tube([q,p],[H*.014,H*.006],8,4 if master else 3)
   cnt=6 if master else 4 if near else 3 if mid else 2
   for j in range(cnt):
    b=a+j*TAU/cnt;card(p+node(H*.06,b,R*.03),b,R*.23,H*.24,8)
 return m

root=scene.collection;collection=bpy.data.collections.new('OriginFall flora exterior source');root.children.link(collection)
records=[];export_objs=[];masters=[]
for i,(name,resource,shape,H,R,bark,tile) in enumerate(DATA):
 aid=f'PLT-{IDS[i]:06}';col=bpy.data.collections.new(aid+' '+name);collection.children.link(col)
 pos=(i%5*16,i//5*16,0)
 rec={'id':aid,'name':name,'resource_reference':resource,'archetype':shape,'source':'docs/ecology/botany/originfall_plants_trees_crops_ecology_master_catalog_001_PLT_000001_000293.md.gz','source_sha':'0fdc1e4257db5b5e72108b595c32b13d5cc95318','scope':'Representative common-name visual archetype, not calibrated species statistics. Mature primary only. Juvenile, harvested and dead variants visual, not simulated. Fictional canonical representative external art only; exact biological parameters, material yield and biome thresholds pending. Glowfern canon subtle bioluminescence represented by isolated faint emissive texture only, no dynamic lights/gameplay. No fabricated physical, medicinal or magical systems. No host/support, terrain or simulation geometry.','lods':{},'states':{}}
 for lod in ['MASTER','R0','R1','R2']:
  obj=create(i,lod).obj(aid+'_'+lod,col,pos if lod=='MASTER' else (0,0,0));obj['asset_id']=aid;obj['tier']=lod;obj.data.calc_loop_triangles();rec['lods'][lod]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)}
  if lod=='MASTER':masters.append(obj)
  else:export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 for state in ['seedling','harvested','dead']:
  obj=create(i,'R1',state).obj(aid+'_'+state,col,(0,0,0));obj['asset_id']=aid;obj['state']=state;obj.data.calc_loop_triangles();rec['states'][state]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)};export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Fictional_Biome_Flora_027.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
g=out/'Fictional_Biome_Flora_027.glb';bpy.ops.export_scene.gltf(filepath=str(g),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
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
  pt=base+V((0,0,master.dimensions.z*.49));cam.location=pt+V((span*.75,-span,span*(.90 if IDS[i] in (285,286,288,290,291,293) else .48)));aim(cam,pt);cam.data.ortho_scale=max(.35,span*1.35)
  scene.render.resolution_x=420 if label in ['MASTER','R0'] else 256;scene.render.resolution_y=scene.render.resolution_x;scene.cycles.samples=10 if label in ['MASTER','R0'] else 9
  scene.render.filepath=str(out/f'{aid}_{label}.png');bpy.ops.render.render(write_still=True);ob.hide_render=True
  if ob!=master:ob.location=(0,0,0)
(out/'manifest.json').write_text(json.dumps({'pack':'Fictional Biome Flora 027','records':records,'blender':bpy.app.version_string,'notes':'Original exterior botanical architecture, two shared atlases; no gameplay or physical FPS measurement.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ['MASTER','R0','R1','R2']]) for r in records])
