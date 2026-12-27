import bpy,math,random,sys,os,json,hashlib
from math import sin,cos,pi
from mathutils import Vector
from pathlib import Path
OUT=Path(__file__).resolve().parent
# recipe primitives: all scales are meters, desired shapes author-specific.
PAL={'ceramic':(0.72,.71,.63),'brass':(.43,.27,.09),'darkplate':(.10,.12,.11),'steel':(.49,.52,.52),'bread':(.54,.28,.08),'fried':(.62,.23,.035),'rice':(.91,.85,.65),'yellowrice':(.81,.53,.075),'brownrice':(.43,.25,.08),'kidney':(.30,.052,.033),'chickpea':(.63,.43,.17),'blacklentil':(.07,.032,.020),'yellowdal':(.66,.34,.045),'darkcurry':(.19,.055,.020),'redcurry':(.47,.095,.026),'orange':(.70,.23,.054),'green':(.12,.21,.032),'lightgreen':(.29,.40,.11),'paneer':(.91,.86,.67),'potato':(.77,.54,.22),'cauliflower':(.75,.70,.43),'mooli':(.83,.86,.68),'cream':(.94,.83,.54),'leaf':(.07,.30,.047),'char':(.092,.045,.020),'chicken':(.60,.19,.059),'meat':(.27,.085,.043),'eggplant':(.17,.071,.088),'onion':(.60,.31,.27),'carrot':(.78,.19,.025),'nut':(.56,.35,.15),'white':(.94,.93,.83),'syrup':(.52,.18,.042),'coconut':(.83,.77,.60),'tomato':(.68,.13,.026),'peas':(.22,.44,.052),'fish':(.48,.42,.34),'fishskin':(.17,.25,.23),'shrimp':(.78,.32,.19),'pink':(.72,.34,.29),'yogurt':(.89,.86,.73),'chocolate':(.17,.063,.025),'pastry':(.58,.28,.08),'darkbread':(.31,.18,.11),'gold':(.83,.50,.09),'sugar':(.92,.88,.76),'mustard':(.50,.33,.057)}
mat=None
GLOBAL_BUDGET={ 'MASTER': (24,12,1.8), 'R0':(16,8,.72), 'R1':(10,4,.27), 'R2':(7,3,.09)}
class Mesh:
 def __init__(self,tier,seed):
  self.v=[];self.f=[];self.colors=[];self.components=[];self.n,self.r,self.d=GLOBAL_BUDGET[tier];self.rng=random.Random(seed);self.seed=seed
 def append(self,vs,fs,c,jitter=.10):
  base=len(self.v); self.components.append((base,len(vs),len(self.f),len(fs))); self.v.extend(vs); self.f.extend(tuple(base+i for i in f) for f in fs)
  col=PAL[c] if isinstance(c,str) else c
  self.colors.extend([tuple(max(.003,min(.99,i*(1+self.rng.uniform(-jitter,jitter)))) for i in col)+(1,) for _ in vs])
 def lathe(self,x,y,rings,c,n=None,irr=0,ell=1,angle=0,spot=0):
  n=n or self.n; vs=[]; fs=[]
  for j,(radius,z) in enumerate(rings):
   if radius<=1e-7: vs.append((x,y,z))
   else:
    for i in range(n):
     t=2*pi*i/n;ra=radius*(1+irr*(.61*sin(3*t+self.seed)+.34*cos(7*t+self.seed*.5)))
     xx=ra*cos(t); yy=ra*sin(t)*ell
     vs.append((x+xx*cos(angle)-yy*sin(angle),y+xx*sin(angle)+yy*cos(angle),z+irr*radius*.24*sin(5*t+j)))
  offset=0
  for j in range(len(rings)-1):
   m=1 if rings[j][0]<=1e-7 else n;m2=1 if rings[j+1][0]<=1e-7 else n
   if m==1: fs.extend([(offset,offset+1+(i+1)%n,offset+1+i) for i in range(n)])
   elif m2==1: fs.extend([(offset+i,offset+(i+1)%n,offset+n) for i in range(n)])
   else: fs.extend([(offset+i,offset+(i+1)%n,offset+n+(i+1)%n,offset+n+i) for i in range(n)])
   offset+=m
  start=len(self.v);self.append(vs,fs,c,.12 if irr else .025)
  if spot:
   col=PAL['char']
   for k,v in enumerate(vs):
    if v[2]>rings[len(rings)//2][1] and self.rng.random()<spot:
      self.colors[start+k]=tuple(a*.9 for a in col)+(1,)
 def ball(self,x,y,z,sx,sy,sz,c,angle=0,n=None,r=None,irr=.11):
  n=n or max(6,self.n//2);r=r or max(3,self.r//2);
  if self.d<.3:n=5 if self.d>.1 else 4;r=2
  vs=[(x,y,z-sz)];fs=[]
  for j in range(1,r):
   t=pi*j/r-pi/2
   for i in range(n):
    a=2*pi*i/n;mag=1+irr*self.rng.uniform(-1,1)
    xx=sx*cos(t)*cos(a)*mag; yy=sy*cos(t)*sin(a)*mag
    vs.append((x+xx*cos(angle)-yy*sin(angle),y+xx*sin(angle)+yy*cos(angle),z+sz*sin(t)*mag))
  vs.append((x,y,z+sz));last=len(vs)-1
  for i in range(n):
   fs.append((0,1+(i+1)%n,1+i))
   for j in range(r-2):
    k=1+j*n;fs.append((k+i,k+(i+1)%n,k+n+(i+1)%n,k+n+i))
   k=last-n;fs.append((k+i,k+(i+1)%n,last))
  self.append(vs,fs,c,.14)
 def box(self,x,y,z,sx,sy,sz,c,ang=0,bevel=.12):
  # truncated corners softly bevel outline, actual distinct chunk cross-sections
  k=1-bevel;pts=[(-k,-1),(k,-1),(1,-k),(1,k),(k,1),(-k,1),(-1,k),(-1,-k)] if self.n>=14 else ([(-.80,-1),(.80,-1),(1,0),(.80,1),(-.80,1),(-1,0)] if self.n>=10 else [(-1,-1),(1,-1),(1,1),(-1,1)])
  v=[];f=[];n=len(pts)
  for dz,rad in [(-sz,.92),(sz,1)]:
   for px,py in pts:
    a=px*sx*rad;b=py*sy*rad;v.append((x+a*cos(ang)-b*sin(ang),y+a*sin(ang)+b*cos(ang),z+dz))
  f.append(tuple(reversed(range(n))));f.append(tuple(range(n,2*n)))
  f +=[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
  self.append(v,f,c,.09)
 def torus(self,x,y,z,rad,tube,c,ell=1,angle=0,segments=None):
  n=segments or self.n;r=max(4,self.r//2+1);vs=[];fs=[]
  for i in range(n):
   a=i*2*pi/n
   for j in range(r):
    b=j*2*pi/r;rb=rad+tube*cos(b);xx=rb*cos(a);yy=rb*sin(a)*ell
    vs.append((x+xx*cos(angle)-yy*sin(angle),y+xx*sin(angle)+yy*cos(angle),z+tube*sin(b)*(1+self.rng.uniform(-.07,.07))))
  for i in range(n):
   for j in range(r):fs.append((i*r+j,((i+1)%n)*r+j,((i+1)%n)*r+(j+1)%r,i*r+(j+1)%r))
  self.append(vs,fs,c,.14)
 def tube(self,pts,tube,c,r=None):
  r=r or max(4,self.r//2);vs=[];fs=[]
  for i,(x,y,z) in enumerate(pts):
   a=Vector(pts[min(i+1,len(pts)-1)])-Vector(pts[max(i-1,0)]);a.normalize()
   u=a.cross(Vector((0,0,1))); 
   if u.length<.01:u=Vector((1,0,0))
   u.normalize();w=a.cross(u).normalized()
   for j in range(r):
    t=2*pi*j/r;v=Vector((x,y,z))+tube*(u*cos(t)+w*sin(t));vs.append(tuple(v))
  for i in range(len(pts)-1):
   for j in range(r):fs.append((i*r+j,i*r+(j+1)%r,(i+1)*r+(j+1)%r,(i+1)*r+j))
  fs.append(tuple(reversed(range(r))));fs.append(tuple((len(pts)-1)*r+j for j in range(r)))
  self.append(vs,fs,c,.10)
 def plate(self,x=0,y=0,rad=.143,c='ceramic'):
  self.lathe(x,y,[(0,.001),(rad*.48,.001),(rad*.68,.004),(rad*.96,.012),(rad,.019),(rad*.97,.023),(rad*.84,.015),(rad*.65,.010),(0,.010)] if self.d>.3 else [(0,.001),(rad*.7,.002),(rad,.019),(rad*.84,.015),(0,.010)],c)
 def bowl(self,x=0,y=0,rad=.102,c='brass',sauce='orange'):
  self.lathe(x,y,[(0,.002),(rad*.42,.002),(rad*.51,.006),(rad*.84,.036),(rad,.053),(rad*.98,.058),(rad*.91,.054),(rad*.76,.025),(rad*.40,.012),(0,.012)] if self.d>.3 else [(0,.002),(rad*.44,.002),(rad,.053),(rad*.91,.054),(rad*.45,.015),(0,.015)],c)
  self.lathe(x,y,[(0,.027),(rad*.70,.030),(rad*.87,.043),(rad*.90,.047),(rad*.77,.049),(0,.049)],sauce,irr=.025)
 def scatter(self,x,y,z,rad,c,shape='bean',count=16,size=.009):
  count=max(1,int(count*self.d))
  for i in range(count):
   a=self.rng.uniform(0,2*pi);r=rad*math.sqrt(self.rng.random());xx=x+r*cos(a);yy=y+r*sin(a);s=size*self.rng.uniform(.65,1.25)
   if shape=='cube':self.box(xx,yy,z+s*.35,s,s*.85,s*.60,c,a)
   elif shape=='strip':self.box(xx,yy,z+s*.15,s*1.9,s*.34,s*.22,c,a)
   elif shape=='rice':self.ball(xx,yy,z+s*.3,s*1.8,s*.55,s*.52,c,a,n=6,r=3)
   elif shape=='leaf':
    self.ball(xx,yy,z+.002,s*1.4,s*.42,.0016,c,a,n=6,r=3)
   else:self.ball(xx,yy,z+s*.3,s,s*.68,s*.62,c,a,n=6,r=3)
 def rice(self,x=0,y=0,rad=.08,c='rice',mix=[]):
  self.lathe(x,y,[(0,.012),(rad*.94,.012),(rad,.021),(rad*.83,.033),(rad*.55,.043),(0,.048)],c,irr=.12)
  self.scatter(x,y,.047,rad*.78,c,'rice',42,.005)
  for i in mix: self.scatter(x,y,.05,rad*.73,*i)
 def bread(self,x,y,rad=.078,z=.017,c='bread',kind='flat',ang=0):
  ell=1;h=.012
  if kind=='puffed':h=.045
  elif kind=='maize':h=.020;ell=.89
  elif kind=='naan':ell=.58;h=.018
  elif kind=='crepe':h=.006;ell=.85
  elif kind=='stack':h=.014
  self.lathe(x,y,[(0,z),(rad*.92,z),(rad,z+h*.34),(rad*.92,z+h*.74),(rad*.55,z+h),(0,z+h*.96)],c,irr=.09,ell=ell,angle=ang,spot=.19)
  self.scatter(x,y,z+h*.7,rad*.65,'char','leaf',9,.003)
 def garnish(self,x=0,y=0,z=.060,rad=.065):
  self.scatter(x,y,z,rad,'leaf','leaf',9,.007)
 def swirl(self,x,y,z,rad,c='cream'):
  pts=[];n=max(10,int(self.n*1.5))
  for i in range(n):
   t=i/(n-1)*2*pi*1.8;r=rad*(.15+.85*i/(n-1));pts.append((x+r*cos(t),y+r*sin(t),z))
  self.tube(pts,.002,c,4)
 def curry(self,sauce,items,style='brass',swirl=False,r=.102,x=0,y=0):
  self.bowl(x,y,r,style,sauce)
  for c,shape,count,size in items:self.scatter(x,y,.052,r*.75,c,shape,count,size)
  if swirl:self.swirl(x,y,.062,r*.42)
  self.garnish(x,y,.062,r*.70)
 def paratha(self,fill,kind='flat',c='bread'):
  self.plate();self.bread(-.039,.012,.089,.012,c,kind,-.10);self.bread(.044,-.037,.076,.027,c,kind,.30)
  # exposed stuffing as torn folded edge, actual grain/vegetable pieces visible
  self.lathe(.054,-.057,[(0,.023),(.037,.025),(.038,.034),(.029,.042),(0,.043)],fill,irr=.13,ell=.5,angle=.4)
  self.scatter(.054,-.057,.043,.026,fill,{'potato':'cube','cauliflower':'bean','mooli':'strip','onion':'strip'}[fill],{'potato':6,'cauliflower':12,'mooli':17,'onion':9}[fill],{'potato':.008,'cauliflower':.005,'mooli':.004,'onion':.006}[fill])
  self.bowl(.078,.078,.035,'darkplate','yogurt')
 def render_obj(self,id,tier):
  me=bpy.data.meshes.new(id+'_'+tier+'_mesh');me.from_pydata(self.v,[],self.f);me.update()
  attr=me.color_attributes.new(name='FoodTint',type='BYTE_COLOR',domain='POINT')
  for a,c in zip(attr.data,self.colors):a.color=c
  me.color_attributes.active_color=attr;ob=bpy.data.objects.new(id+'_'+tier,me);bpy.context.collection.objects.link(ob);ob.data.materials.append(mat)
  for p in me.polygons:p.use_smooth=len(p.vertices)<=4
  ob['asset_id']=id;ob['lod']=tier;ob['placement']='origin bottom center; one LOD visible at a time; detached ingredient or harvest stock, no gameplay implementation'
  if tier in ('R0','R1','R2'):
   budget={'R0':1200,'R1':500,'R2':220}[tier]
   me.calc_loop_triangles();triangles=len(me.loop_triangles)
   if triangles>budget:
    bpy.context.view_layer.objects.active=ob
    mod=ob.modifiers.new('Mobile LOD triangulate','TRIANGULATE');bpy.ops.object.modifier_apply(modifier=mod.name)
    for _ in range(3):
     ob.data.calc_loop_triangles();triangles=len(ob.data.loop_triangles)
     if triangles<=budget:break
     mod=ob.modifiers.new('Mobile LOD bounded collapse','DECIMATE');mod.decimate_type='COLLAPSE';mod.ratio=(budget-8)/triangles;mod.use_collapse_triangulate=True;bpy.ops.object.modifier_apply(modifier=mod.name)
    ob.data.calc_loop_triangles();actual=len(ob.data.loop_triangles)
    if actual>budget:
     # Drop only smallest disconnected components when topological island floors
     # prevent collapse. Plate/vessel and major food pieces remain.
     import bmesh
     bm=bmesh.new();bm.from_mesh(ob.data);bm.verts.ensure_lookup_table()
     remaining=set(bm.verts);groups=[]
     while remaining:
      start=remaining.pop();group=[start];stack=[start]
      while stack:
       v=stack.pop()
       for e in v.link_edges:
        u=e.other_vert(v)
        if u in remaining:remaining.remove(u);group.append(u);stack.append(u)
      faces={f for v in group for f in v.link_faces};area=sum(f.calc_area() for f in faces);groups.append((area,len(faces),group))
     groups.sort(key=lambda item:(item[0],item[1],min(v.index for v in item[2])))
     for _,count,group in groups[:-1]:
      if actual<=budget:break
      bmesh.ops.delete(bm,geom=group,context='VERTS');actual-=count
     bm.to_mesh(ob.data);bm.free();ob.data.update()
    ob.data.calc_loop_triangles();assert len(ob.data.loop_triangles)<=budget,(id,tier,len(ob.data.loop_triangles))
  ob.data.validate(verbose=False,clean_customdata=False);ob.data.update()
  return ob
