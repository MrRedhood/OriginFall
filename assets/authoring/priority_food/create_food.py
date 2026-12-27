import bpy,math,random,sys,os,json,hashlib
from math import sin,cos,pi
from mathutils import Vector
from pathlib import Path
OUT=Path(__file__).resolve().parent
# recipe primitives: all scales are meters, desired shapes author-specific.
PAL={'ceramic':(0.72,.71,.63),'brass':(.43,.27,.09),'darkplate':(.10,.12,.11),'steel':(.49,.52,.52),'bread':(.54,.28,.08),'fried':(.62,.23,.035),'rice':(.91,.85,.65),'yellowrice':(.81,.53,.075),'brownrice':(.43,.25,.08),'kidney':(.30,.052,.033),'chickpea':(.63,.43,.17),'blacklentil':(.07,.032,.020),'yellowdal':(.66,.34,.045),'darkcurry':(.19,.055,.020),'redcurry':(.47,.095,.026),'orange':(.70,.23,.054),'green':(.12,.21,.032),'lightgreen':(.29,.40,.11),'paneer':(.91,.86,.67),'potato':(.77,.54,.22),'cauliflower':(.75,.70,.43),'mooli':(.83,.86,.68),'cream':(.94,.83,.54),'leaf':(.07,.30,.047),'char':(.092,.045,.020),'chicken':(.60,.19,.059),'meat':(.27,.085,.043),'eggplant':(.17,.071,.088),'onion':(.60,.31,.27),'carrot':(.78,.19,.025),'nut':(.56,.35,.15),'white':(.94,.93,.83),'syrup':(.52,.18,.042),'coconut':(.83,.77,.60),'tomato':(.68,.13,.026),'peas':(.22,.44,.052),'fish':(.48,.42,.34),'fishskin':(.17,.25,.23),'shrimp':(.78,.32,.19),'pink':(.72,.34,.29),'yogurt':(.89,.86,.73),'chocolate':(.17,.063,.025),'pastry':(.58,.28,.08),'darkbread':(.31,.18,.11),'gold':(.83,.50,.09),'sugar':(.92,.88,.76),'mustard':(.50,.33,.057)}
mat=None
GLOBAL_BUDGET={ 'MASTER': (24,12,1.8), 'R0':(18,8,.72), 'R1':(12,4,.27), 'R2':(8,3,.09)}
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
  k=1-bevel;pts=[(-k,-1),(k,-1),(1,-k),(1,k),(k,1),(-k,1),(-1,k),(-1,-k)] if self.n>=10 else [(-1,-1),(1,-1),(1,1),(-1,1)]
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
  ob['asset_id']=id;ob['lod']=tier;ob['placement']='origin bottom center; one LOD visible at a time; serving visual, no gameplay implementation'
  if tier in ('R1','R2'):
   budget=500 if tier=='R1' else 220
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
  return ob

def create(M,n):
 c=M.curry;p=M.plate;b=M.bread;r=M.rice;s=M.scatter
 I=lambda color,shape='bean',count=16,size=.009:(color,shape,count,size)
 if n==1:
  p();b(-.065,.025,.081,.014,'bread','puffed',.2);b(-.020,-.053,.066,.024,'fried','puffed',.1);c('darkcurry',[I('chickpea','bean',23,.009)],'brass',False,.058,.068,.057)
 elif n==2:
  p();r(-.058,0,.075,'rice');c('redcurry',[I('kidney','bean',19,.010)],'brass',False,.067,.065,0)
 elif n==3:c('darkcurry',[I('blacklentil','bean',29,.006),I('kidney','bean',7,.011)],'brass',True)
 elif n==4:c('orange',[I('chicken','bean',7,.021)],'brass',True)
 elif n==5:c('orange',[I('paneer','cube',9,.017)],'brass',True)
 elif n==6:c('green',[I('paneer','cube',9,.016)],'brass',False)
 elif n==7:c('cream',[I('paneer','cube',7,.018),I('nut','bean',8,.011)],'brass',True)
 elif n==8:c('redcurry',[I('paneer','cube',7,.018),I('lightgreen','strip',10,.014),I('onion','strip',8,.011)],'darkplate')
 elif n in (9,10,11,12):M.paratha({9:'potato',10:'cauliflower',11:'mooli',12:'onion'}[n],'puffed' if n==12 else 'flat','bread')
 elif n==13:c('green',[I('leaf','leaf',24,.012)],'brass',True)
 elif n==14:
  p();b(-.03,.025,.091,.012,'gold','maize');b(.034,-.031,.080,.024,'gold','maize')
 elif n==15:c('yellowdal',[I('fried','bean',8,.017)],'brass')
 elif n==16:
  p();r(0,0,.10,'rice',[I('char','strip',18,.004)])
 elif n==17:
  p();b(-.035,.025,.097,.012,'bread','crepe');b(.035,-.03,.073,.022,'bread','crepe')
 elif n==18:
  p();b(-.032,.035,.112,.012,'bread','naan',-.55);b(.025,-.029,.097,.029,'bread','naan',-.61);s(.02,-.03,.044,.043,'leaf','leaf',12,.004)
 elif n==19:
  p();
  for z in [.013,.021,.03]:b(0,0,.097,z,'bread','stack')
  pts=[(.072*cos(i*.27)*i/25,.072*sin(i*.27)*i/25,.045) for i in range(26)];M.tube(pts,.003,'fried')
 elif n==20:
  p();
  for x,y,ang in [(-.044,.04,.6),(.042,-.04,-.9)]:
   M.ball(x,y,.041,.055,.033,.032,'chicken',ang,n=M.n,r=M.r);M.ball(x+.062*cos(ang),y+.062*sin(ang),.032,.035,.009,.009,'paneer',ang)
  s(0,0,.054,.09,'char','leaf',20,.004);M.garnish(0,0,.05,.10)
 elif n==21:
  p();
  for j in range(3):
   for i in range(4):
    x=(i-1.5)*.046;y=(j-1)*.056;M.box(x,y,.027,.020,.018,.018,'chicken',.16*i)
   M.tube([(-.096,(j-1)*.056,.028),(.107,(j-1)*.056,.028)],.0025,'bread')
  M.garnish(0,0,.049,.10)
 elif n==22:
  p();
  for j in range(3):
   y=(j-1)*.058;M.ball(0,y,.032,.098,.021,.021,'meat',-.1,n=M.n,r=M.r);M.tube([(-.108,y,.031),(.117,y,.031)],.0025,'bread')
  M.garnish(0,0,.055,.10)
 elif n==23:c('darkcurry',[I('eggplant','strip',19,.010),I('onion','strip',7,.008),I('tomato','cube',6,.010)],'brass')
 elif n==24:c('yellowdal',[I('cauliflower','bean',12,.020),I('potato','cube',9,.017)],'brass')
 elif n==25:
  p();M.lathe(0,0,[(0,.012),(.099,.012),(.103,.031),(.072,.046),(.037,.055),(0,.06)],'carrot',irr=.12)
  s(0,0,.043,.076,'carrot','strip',32,.008);s(0,0,.058,.065,'nut','bean',12,.009)
 elif n in (26,27,28):
  p()
  # folded/rolled crepe; masala dosa has an open stuffed end, rava has perforation accents
  # Triangular folded semolina crepe vs rolled paper dosa vs split stuffed dosa.
  if n==28:
   vs=[(-.107,-.061,.014),(.107,-.045,.014),(.013,.077,.014),(-.102,-.059,.020),(.103,-.043,.02),(.013,.073,.02)]
   M.append(vs,[(0,2,1),(0,1,4,3),(1,2,5,4),(2,0,3,5),(3,4,5)],'gold',.12)
   s(0,-.008,.022,.062,'char','leaf',17,.005)
  else:
   radius=.030 if n==26 else .016
   steps=max(8,M.n)
   v=[];f=[]
   for j,x in enumerate([-.110,-.04,.045,.104]):
    for i in range(steps):
     t=2*pi*.89*i/(steps-1);rad=radius*(1+.07*sin(i*1.4+j))
     v.append((x,rad*cos(t),.018+radius+rad*sin(t)))
   for j in range(3):
    for i in range(steps-1):f.append((j*steps+i,j*steps+i+1,(j+1)*steps+i+1,(j+1)*steps+i))
   M.append(v,f,'bread',.15)
   if n==26:
    M.ball(.092,.002,.045,.028,.019,.019,'potato',n=8,r=4)
    s(.096,0,.056,.024,'potato','cube',9,.007);s(.09,0,.059,.019,'peas','bean',5,.005)
  M.bowl(-.062,.071,.039,'brass','yellowdal');M.bowl(.066,.071,.036,'darkplate','coconut')
 elif n==29:
  p()
  for x,y,z in [(-.034,.032,.012),(.03,-.026,.017),(-.016,-.053,.038)]:b(x,y,.061,z,'gold','crepe')
  M.bowl(.078,.08,.036,'brass','yellowdal')
 elif n==30:
  p()
  for x,y in [(-.056,.03),(.052,.045),(.024,-.06)]:M.lathe(x,y,[(0,.012),(.043,.012),(.049,.018),(.041,.041),(.022,.05),(0,.053)],'white',irr=.035)
  M.bowl(-.086,-.065,.035,'brass','orange')
 elif n==31:
  p()
  for x,y,z in [(-.052,.046,.034),(.049,.034,.034),(.005,-.055,.034)]:M.torus(x,y,z,.037,.018,'fried')
  M.bowl(-.079,-.071,.033,'brass','coconut')
 elif n==32:c('orange',[I('potato','cube',7,.015),I('onion','strip',6,.012),I('tomato','cube',5,.013),I('yellowdal','bean',12,.006)],'brass')
 elif n==33:
  M.bowl(0,0,.102,'brass','redcurry');s(0,0,.05,.08,'mustard','bean',20,.003);M.garnish(0,0,.052,.08)
 elif n==34:
  p();b(0,0,.104,.012,'gold','flat');s(0,0,.029,.084,'onion','cube',15,.005);s(0,0,.03,.076,'tomato','cube',12,.006);s(0,0,.032,.075,'leaf','leaf',11,.008)
 elif n==35:
  p();r(0,0,.104,'yellowrice',[I('nut','bean',9,.010),I('syrup','bean',10,.006)])
 elif n==36:
  p();r(0,0,.103,'rice',[I('nut','bean',9,.011),I('char','bean',13,.003),I('leaf','leaf',11,.006)])
 elif n==37:c('redcurry',[I('yellowrice','rice',28,.006),I('potato','cube',7,.012),I('peas','bean',13,.006),I('carrot','cube',8,.008)],'brass')
 elif n in (38,39,40,41,42):
  p()
  col={38:'yellowrice',39:'brownrice',40:'white',41:'rice',42:'cream'}[n]
  mixes={38:[I('leaf','leaf',10,.008),I('nut','bean',11,.007)],39:[I('nut','bean',12,.008),I('char','bean',15,.005)],40:[I('carrot','cube',9,.006),I('leaf','leaf',7,.006)],41:[I('coconut','strip',25,.007),I('nut','bean',8,.009)],42:[I('peas','bean',14,.007),I('carrot','cube',14,.006),I('onion','strip',8,.006)]}
  r(0,0,.103,col,mixes[n])
  if n==38:M.lathe(.088,.065,[(0,.013),(.022,.013),(.026,.025),(.020,.036),(0,.036)],'gold',ell=.77,irr=.02)
 elif n==43:
  p()
  for x,y in [(-.047,-.025),(.052,.034)]:
   M.lathe(x,y,[(0,.012),(.038,.012),(.040,.025),(.039,.083),(.035,.097),(0,.098)],'coconut',irr=.07)
   for z in ([.045,.071] if M.d>.3 else [.053]):M.torus(x,y,z,.038,.002,'white',segments=max(6,M.n//2))
  M.bowl(.061,-.073,.039,'brass','chickpea')
 elif n==44:
  p()
  for x,y,z in [(-.028,.03,.014),(.036,-.035,.025)]:
   M.lathe(x,y,[(0,z),(.018,z),(.035,z+.005),(.06,z+.008),(.083,z+.022),(.080,z+.028),(.057,z+.019),(.026,z+.010),(0,z+.009)],'white',irr=.045,spot=.05)
 elif n==45:
  p()
  for x,y in [(-.046,.035),(.045,.037),(.015,-.048)]:
   M.lathe(x,y,[(0,.013),(.041,.013),(.048,.023),(.037,.044),(0,.052)],'white',irr=.15)
   for k in range(max(1,int(5*M.d))):
    rr=.012+k*.004;M.torus(x,y,.053-k*.0035,rr,.0022,'rice',ell=.79,segments=max(6,M.n//2))
 elif n==46:
  p()
  for x,y,z in [(-.042,.018,.013),(.038,-.026,.024)]:
   b(x,y,.080,z,'bread','stack')
   for k in range(3 if M.d>.3 else 1):M.torus(x,y,z+.013-k*.002,.027+.014*k,.002,'fried',ell=.92,segments=max(6,M.n//2))
 elif n==47:c('cream',[I('potato','strip',10,.015),I('lightgreen','strip',12,.016),I('carrot','strip',10,.010)],'ceramic')
 elif n==48:
  p();M.lathe(0,0,[(0,.012),(.103,.012),(.104,.027),(.075,.044),(.041,.052),(0,.054)],'lightgreen',irr=.14)
  s(0,0,.041,.087,'lightgreen','strip',30,.009);s(0,0,.05,.074,'coconut','rice',19,.006)
 elif n==49:c('yellowdal',[I('lightgreen','cube',14,.012),I('chickpea','bean',17,.008)],'brass')
 elif n==50:
  M.bowl(0,0,.102,'brass','cream');s(0,0,.051,.075,'nut','bean',10,.010);s(0,0,.052,.067,'syrup','bean',12,.006)
 elif n==51:
  p();b(-.047,.037,.071,.014,'gold','puffed');b(.041,-.031,.070,.023,'gold','puffed');b(-.036,-.034,.050,.037,'gold','puffed')
 elif n==52:c('redcurry',[I('potato','bean',10,.019)],'brass')
 elif n==53:
  M.bowl(0,0,.108,'brass','mustard')
  for x,y,a in [(-.038,.026,.8),(.031,-.028,-.7)]:
   M.ball(x,y,.062,.040,.021,.015,'fishskin',a,n=M.n,r=M.r);M.ball(x,y,.068,.031,.016,.012,'fish',a)
  s(0,0,.056,.075,'mustard','bean',23,.003);M.garnish()
 elif n==54:
  M.bowl(0,0,.105,'brass','redcurry')
  for x,y,a in [(-.035,.026,.5),(.036,-.033,-.5)]:M.ball(x,y,.058,.038,.018,.014,'fish',a,n=M.n,r=M.r)
  s(0,0,.052,.07,'potato','cube',9,.012);M.garnish()
 elif n==55:
  M.bowl(0,0,.106,'brass','cream')
  for x,y,a in [(-.038,.029,.4),(.028,.040,-.5),(.01,-.037,1.2)]:
   pts=[(x+.023*cos(a+t),y+.023*sin(a+t),.06+.004*sin(t)) for t in [i*.40 for i in range(10)]]
   M.tube(pts,.010,'shrimp',max(5,M.r));M.ball(pts[-1][0],pts[-1][1],.06,.012,.008,.007,'chicken',a)
  M.garnish()
 elif n==56:c('darkcurry',[I('meat','cube',8,.021),I('onion','strip',8,.010)],'brass')
 elif n==57:c('cream',[I('eggplant','strip',10,.017),I('lightgreen','strip',12,.016),I('potato','strip',10,.012)],'brass')
 elif n==58:
  p();M.lathe(0,0,[(0,.012),(.099,.016),(.098,.032),(.071,.05),(0,.054)],'darkcurry',irr=.15)
  s(0,0,.04,.073,'brownrice','strip',25,.010);s(0,0,.05,.072,'potato','cube',9,.010);M.garnish()
 elif n==59:
  p()
  for x,y,a in [(-.05,.035,.3),(.05,.033,-.5),(.01,-.045,1.0)]:M.lathe(x,y,[(0,.014),(.047,.014),(.048,.019),(.044,.033),(0,.034)],'eggplant',irr=.04,ell=.72,angle=a);M.lathe(x,y,[(0,.019),(.041,.020),(.038,.035),(0,.037)],'gold',irr=.09,ell=.70,angle=a,spot=.19)
 elif n in (60,66):
  M.bowl(0,0,.106,'brass','yogurt' if n==66 else 'rice')
  s(0,0,.05,.084,'rice','rice',48,.005);s(0,0,.056,.080,'onion','strip',7 if n==60 else 4,.011);M.garnish()
  if n==66:M.ball(.071,-.041,.06,.018,.012,.008,'leaf',.5)
 elif n==61:
  M.bowl(0,0,.103,'brass','cream');M.lathe(0,0,[(0,.049),(.079,.049),(.082,.052),(.065,.055),(0,.056)],'syrup',irr=.025)
 elif n==62:
  M.bowl(0,0,.103,'ceramic','cream')
  for x,y in [(-.043,.030),(.041,.035),(.016,-.044),(-.046,-.037)]:M.ball(x,y,.060,.032,.031,.030,'white',n=M.n,r=M.r)
 elif n==63:
  p()
  for x,y in [(-.051,.04),(.045,.043),(-.048,-.04),(.045,-.045)]:
   M.lathe(x,y,[(0,.012),(.037,.012),(.038,.018),(.033,.042),(0,.044)],'cream',n=8,irr=.03)
   M.ball(x,y,.046,.009,.004,.003,'nut',.5)
 elif n==64:
  p();M.box(0,0,.036,.085,.06,.024,'fried',.25,.18);M.box(0,0,.061,.080,.055,.005,'char',.25,.18)
  s(0,0,.067,.056,'nut','bean',13,.004)
 elif n==65:c('yellowdal',[I('potato','cube',6,.017),I('carrot','cube',9,.011),I('lightgreen','strip',8,.014)],'brass')
 elif n==67:
  p();s(0,0,.025,.086,'lightgreen','cube',19,.016);s(0,0,.037,.07,'potato','cube',12,.017);s(0,0,.046,.06,'carrot','strip',10,.009);M.garnish(0,0,.045)
 elif n==68:c('yellowdal',[I('chickpea','bean',29,.009),I('onion','cube',7,.009)],'brass')
 elif n==69:
  p();r(0,0,.102,'brownrice',[I('fish','strip',15,.010),I('potato','cube',9,.012),I('leaf','leaf',9,.008)])
 elif n==70:c('yellowdal',[I('chickpea','bean',32,.007),I('coconut','cube',9,.006)],'brass')
 elif n==71:
  p()
  for y in [-.04,.037]:
   M.tube([(-.075,y,.031),(-.029,y,.033),(.025,y,.034),(.075,y,.032)],.022,'gold',M.n)
   M.ball(.076,y,.033,.014,.016,.015,'coconut',n=8,r=4)
 elif n==72:
  p()
  for x,y,a in [(-.06,.033,.3),(.042,.039,-.4),(.006,-.042,1.0)]:
   M.lathe(x,y,[(0,.011),(.042,.012),(.045,.02),(.03,.042),(0,.058)],'white',irr=.055,ell=.72,angle=a)
 elif n==73:
  p();b(-.044,.034,.075,.012,'bread','puffed');b(.029,-.048,.071,.024,'bread','puffed');s(.038,-.046,.054,.031,'yellowdal','bean',13,.005)
 elif n==74:c('redcurry',[I('fried','cube',9,.018),I('potato','cube',7,.012)],'brass')
 elif n==75:
  p()
  for x,y in [(-.048,.035),(.043,.041),(.018,-.05)]:
   M.ball(x,y,.046,.030,.029,.029,'coconut',n=M.n,r=M.r);s(x,y,.074,.019,'white','bean',9,.003)
 elif n==76:
  p()
  for j in range(2):
   for i in range(3):M.box((i-1)*.054,(j-.5)*.065,.031,.025,.028,.019,'gold',.05*j)
  s(0,0,.055,.074,'mustard','bean',20,.003);M.garnish(0,0,.056,.075)
 elif n==77:
  p()
  for x,y in [(-.068,.028),(-.014,.043),(.051,.030),(-.043,-.035),(.029,-.045),(.086,-.027)]:
   M.tube([(x-.020,y,.031),(x+.020,y,.031)],.018,'gold',M.n);M.torus(x+.021,y,.031,.013,.003,'yellowdal',angle=pi/2)
  s(0,0,.051,.073,'mustard','bean',16,.003)
 elif n==78:
  p();b(-.039,.025,.087,.012,'bread','crepe');b(.031,-.029,.081,.021,'bread','crepe');s(.025,-.03,.03,.065,'leaf','leaf',21,.004)
 elif n==79:c('darkcurry',[I('eggplant','cube',8,.016),I('potato','cube',7,.017),I('peas','bean',14,.007),I('lightgreen','strip',9,.010)],'brass')
 elif n==80:
  p()
  for j in range(5):
   y=(j-2)*.023;x=(-1 if j%2 else 1)*.015;M.box(x,y,.019,.104,.010,.006,'gold',.06*j)
 elif n==81:
  p()
  for x,y,z in [(-.05,.04,.031),(.047,.032,.034),(.009,-.048,.031)]:
   pts=[];num=max(10,M.n*2)
   for i in range(num):
    a=i*2.2*2*pi/(num-1);rad=.004+.036*i/(num-1);pts.append((x+rad*cos(a),y+rad*sin(a),z))
   M.tube(pts,.009,'orange',max(4,M.r//2+1))
 elif n==82:
  p();M.lathe(0,0,[(0,.012),(.102,.012),(.103,.019),(.096,.056),(.067,.072),(0,.074)],'gold',irr=.09)
  s(0,0,.071,.078,'mustard','bean',20,.003);M.garnish(0,0,.074,.075)
 elif n==83:
  M.bowl(0,0,.106,'brass','cream');s(0,0,.050,.078,'mustard','bean',18,.003);M.garnish()
 elif n==84:c('yellowdal',[I('bread','cube',20,.011),I('nut','bean',8,.007)],'brass')
 elif n==85:c('redcurry',[I('tomato','cube',10,.017),I('gold','strip',27,.005)],'brass')
 elif n in (86,87,88):
  p()
  if n==87:
   M.lathe(-.015,0,[(0,.014),(.078,.014),(.080,.04),(0,.047)],'bread',irr=.08)
   M.ball(-.015,0,.055,.062,.058,.026,'fried',n=M.n,r=M.r)
   M.lathe(-.015,.0,[(0,.076),(.071,.076),(.077,.09),(.061,.118),(.032,.131),(0,.133)],'bread',irr=.04)
   M.ball(.079,-.043,.034,.018,.044,.012,'leaf',angle=-.6)
  else:
   for x,y in [(-.071,.033),(-.062,-.052)]:
    M.lathe(x,y,[(0,.012),(.047,.012),(.051,.026),(.047,.065),(.026,.081),(0,.083)],'bread',irr=.035,ell=.77)
   c('redcurry' if n==86 else 'darkcurry',[I('potato' if n==86 else 'chickpea','bean',13,.009),I('onion','cube',9,.005)],'brass',False,.068,.062,.012)
 elif n==89:
  p();M.lathe(0,0,[(0,.012),(.096,.012),(.098,.028),(.069,.056),(0,.059)],'white',irr=.14)
  s(0,0,.05,.078,'white','bean',43,.005);s(0,0,.057,.073,'nut','bean',15,.006);M.garnish()
 elif n==90:
  p();b(-.04,.030,.094,.012,'bread');b(.037,-.027,.080,.023,'gold');M.lathe(.047,-.036,[(0,.027),(.036,.029),(.034,.037),(0,.04)],'brownrice',ell=.69,irr=.1)
 elif n==91:
  M.bowl(0,0,.106,'brass','darkcurry')
  for x,y,a in [(-.038,.028,.5),(.033,.033,-.6),(.013,-.039,1.5)]:
   M.ball(x,y,.055,.034,.025,.021,'eggplant',a,n=M.n,r=M.r)
   M.ball(x,y,.074,.023,.009,.005,'mustard',a)
  M.garnish()
 elif n==92:
  M.lathe(0,0,[(0,.002),(.035,.002),(.037,.006),(.047,.082),(.047,.089),(.043,.090),(.039,.022),(0,.018)],'brass')
  M.lathe(0,0,[(0,.074),(.043,.074),(.043,.080),(0,.080)],'pink');M.garnish(0,0,.082,.032)
 elif n==93:
  p()
  for x,y,a in [(-.045,.038,.4),(.043,.033,-.4),(-.042,-.048,-.7),(.048,-.039,.4)]:M.box(x,y,.027,.037,.027,.013,'green',a);s(x,y,.041,.024,'leaf','leaf',8,.004)
 elif n==94:
  p()
  for x,y in [(-.052,.035),(.045,.036),(.004,-.053)]:M.lathe(x,y,[(0,.012),(.033,.012),(.044,.025),(.038,.046),(.026,.064),(.013,.087),(0,.096)],'cream',irr=.14,n=max(8,M.n))
 elif n==95:
  p();b(0,0,.108,.012,'brownrice');s(0,0,.023,.084,'onion','cube',14,.006);s(0,0,.027,.077,'leaf','leaf',10,.006)
 elif n==96:
  p();b(-.04,.027,.092,.012,'darkbread','maize');b(.035,-.03,.080,.031,'darkbread','maize')
 elif n==97:
  M.bowl(0,0,.106,'brass','orange')
  for x,y,a in [(-.04,.028,.74),(.038,-.029,-.8)]:M.ball(x,y,.056,.040,.019,.013,'fish',a,n=M.n,r=M.r);M.ball(x,y,.064,.034,.009,.007,'fishskin',a)
  M.garnish()
 elif n==98:c('darkcurry',[I('chicken','bean',8,.021),I('coconut','strip',12,.006),I('mustard','bean',12,.003)],'brass')
 elif n==99:c('redcurry',[I('meat','bean',9,.020),I('potato','cube',7,.015),I('tomato','strip',4,.015)],'brass')
 elif n==100:
  p();M.box(0,0,.032,.080,.061,.020,'gold',.22,.08)
  for j in range(5):M.box(0,0,.016+j*.010,.079,.060,.003,'syrup' if j%2 else 'cream',.22,.07)
  M.box(0,0,.070,.078,.059,.003,'syrup',.22,.08)
 elif n==101:
  p();r(0,0,.103,'yellowrice',[I('peas','bean',17,.006),I('nut','bean',12,.009),I('onion','strip',11,.009)])
 elif n==102:
  p();M.lathe(0,0,[(0,.012),(.101,.012),(.103,.029),(.073,.049),(0,.053)],'gold',irr=.14)
  s(0,0,.045,.083,'yellowrice','bean',42,.005);M.garnish()
 elif n in (103,104,105):
  p()
  for x,y in [(-.047,.034),(.044,.035),(.015,-.043)]:
   M.ball(x,y,.042,.040,.038,.034,'bread' if n!=105 else 'fried',n=M.n,r=M.r,irr=.15)
   if n==105:M.ball(x,y,.075,.009,.007,.004,'nut')
  if n==103:c('yellowdal',[I('yellowdal','bean',16,.005)],'brass',False,.041,-.085,-.058)
 elif n==106:
  p()
  for k in range(max(5,int(32*M.d))):
   a=M.rng.uniform(0,2*pi);rad=M.rng.uniform(.018,.084);x=rad*cos(a);y=rad*sin(a);pts=[(x+.025*cos(a+t),y+.025*sin(a+t),.024+.002*sin(t)) for t in [0,.25,.5,.75,1]];M.tube(pts,.0024,'gold',4)
 elif n==107:
  p()
  for x,y in [(-.043,.037),(.046,.036),(.001,-.042)]:
   M.lathe(x,y,[(0,.012),(.042,.012),(.047,.02),(.043,.041),(0,.048)],'fried',irr=.13)
  s(.01,-.043,.049,.022,'coconut','strip',13,.005)
 elif n==108:c('redcurry',[I('bread','cube',9,.018),I('onion','strip',10,.009)],'brass')
 elif n==109:
  p()
  for x,y in [(-.055,.034),(.029,.060),(-.022,-.046)]:M.ball(x,y,.043,.038,.037,.033,'darkbread',irr=.18,n=M.n,r=M.r)
  M.lathe(.066,-.034,[(0,.013),(.042,.013),(.044,.026),(.030,.045),(0,.052)],'lightgreen',irr=.22);s(.066,-.034,.046,.025,'tomato','cube',9,.005)
 elif n==110:
  p();b(-.045,.025,.083,.012,'darkbread');b(.034,-.029,.077,.028,'darkbread')
  M.lathe(.052,-.050,[(0,.032),(.034,.032),(.033,.040),(0,.043)],'brownrice',ell=.67,irr=.16)
  s(.052,-.05,.044,.026,'yellowdal','rice',24,.004);M.bowl(.080,.075,.035,'brass','yogurt')
 elif n==111:
  p()
  for x,y,a in [(-.051,.035,.4),(.043,.038,-.3),(.006,-.044,.6)]:
   M.lathe(x,y,[(0,.012),(.041,.012),(.043,.018),(.036,.026),(0,.029)],'syrup',irr=.06,ell=.72,angle=a)
   for k in range(3 if M.d>.3 else 1):M.tube([(x-.026,y-.012+k*.010,.030),(x+.023,y-.012+k*.010,.030)],.002,'bread',4)
 elif n==112:
  p()
  for x,y in [(-.05,.037),(.055,.036),(.01,-.044)]:M.lathe(x,y,[(0,.012),(.041,.012),(.047,.019),(.039,.039),(.021,.046),(0,.048)],'fried',irr=.18)
 elif n==113:
  p()
  for y in [-.044,.029]:
   M.tube([(-.073,y,.030),(-.034,y,.032),(0,y,.032),(.043,y,.032),(.073,y,.030)],.019,'rice',M.n)
   M.ball(.075,y,.032,.011,.012,.012,'darkcurry')
 elif n==114:c('lightgreen',[I('lightgreen','cube',13,.014),I('potato','cube',8,.013)],'brass')
 elif n==115:
  M.bowl(0,0,.106,'brass','yellowdal')
  for x,y,a in [(-.033,.02,.7),(.036,-.022,-.8)]:M.ball(x,y,.062,.040,.020,.014,'fish',a,n=M.n,r=M.r)
  s(0,0,.051,.07,'tomato','cube',7,.015);M.garnish()
 elif n==116:
  p();M.lathe(0,0,[(0,.012),(.098,.012),(.102,.025),(.073,.046),(.039,.057),(0,.061)],'potato',irr=.17)
  s(0,0,.05,.074,'onion','cube',12,.007);M.garnish()
 elif n==117:
  M.bowl(0,0,.086,'ceramic','mustard');s(0,0,.055,.066,'cream','strip',27,.012);s(0,0,.055,.064,'tomato','strip',7,.008)
 elif n==118:
  p();s(0,0,.031,.082,'meat','cube',17,.019);s(0,0,.046,.074,'cream','strip',17,.013);M.garnish()
 elif n==119:
  p();M.lathe(0,0,[(0,.012),(.097,.012),(.099,.025),(.077,.041),(0,.058)],'potato',irr=.19);s(0,0,.051,.077,'lightgreen','cube',15,.011);s(0,0,.051,.073,'fish','strip',9,.009);M.garnish()
 elif n==120:
  p();s(0,0,.026,.086,'lightgreen','strip',35,.015);s(0,0,.045,.072,'carrot','strip',19,.010);s(0,0,.040,.066,'nut','bean',12,.006)
 elif n==121:
  p();r(0,0,.103,'brownrice',[I('meat','cube',12,.012),I('onion','strip',12,.007)])
 elif n==122:c('darkcurry',[I('kidney','bean',19,.008),I('onion','cube',10,.007)],'brass')
 elif n==123:
  p()
  for x,y in [(-.063,.035),(0,.050),(.061,.030),(-.037,-.046),(.036,-.043)]:
   M.lathe(x,y,[(0,.011),(.027,.011),(.037,.022),(.033,.039),(.018,.064),(0,.072)],'white',irr=.13)
 elif n==124:
  M.bowl(0,0,.106,'brass','darkcurry');s(0,0,.052,.078,'cream','strip',30,.013);s(0,0,.054,.076,'carrot','strip',10,.011);s(0,0,.055,.076,'lightgreen','strip',10,.011);M.garnish()
 elif n==125:
  p();M.torus(-.039,.019,.036,.055,.014,'fried',ell=.91);M.torus(.043,-.038,.036,.051,.014,'fried',ell=.92)
 elif n in (126,127,128,129):
  p();M.lathe(0,0,[(0,.012),(.112,.012),(.118,.017),(.115,.033),(.101,.029),(0,.027)],'bread',irr=.055,spot=.07);M.lathe(0,0,[(0,.027),(.101,.027),(.099,.029),(0,.031)],'redcurry',irr=.03)
  if n==126:
   s(0,0,.034,.082,'paneer','bean',12,.017);M.garnish(0,0,.040,.075)
  elif n==127:s(0,0,.034,.082,'white','strip',18,.008);M.garnish(0,0,.038,.075)
  elif n==128:
   for cc in ['cream','paneer','gold']:s(0,0,.034,.085,cc,'bean',10,.013)
  else:
   M.lathe(0,0,[(0,.031),(.100,.031),(.098,.034),(0,.035)],'cream',irr=.03)
   s(0,0,.038,.083,'meat','bean',13,.014);s(0,0,.040,.080,'tomato','strip',9,.012)
 elif n in (130,131,133,134,135):
  p()
  colors={130:'cream',131:'redcurry',133:'redcurry',134:'green',135:'redcurry'}
  if n in (130,131):
   M.lathe(0,0,[(0,.012),(.093,.012),(.096,.023),(.073,.042),(0,.054)],'gold',irr=.13)
   for k in range(max(3,int(14*M.d))):
    a=M.rng.uniform(0,2*pi);rad=M.rng.uniform(.015,.06);xx=rad*cos(a);yy=rad*sin(a)
    pts=[(xx+.027*cos(a+i*.47),yy+.027*sin(a+i*.47),.043+.005*sin(i*.4)) for i in range(max(6,M.n//2))]
    M.tube(pts,.0034,colors[n],4)
   s(0,0,.052,.070,'meat' if n==131 else 'bread','cube',11,.009)
  else:
   M.lathe(0,0,[(0,.012),(.099,.012),(.102,.023),(.079,.039),(0,.053)],colors[n],irr=.17)
   for k in range(max(5,int(35*M.d))):
    a=M.rng.uniform(0,2*pi);rad=M.rng.uniform(0,.079);x=rad*cos(a);y=rad*sin(a)
    M.tube([(x-.012*cos(a),y-.012*sin(a),.044),(x+.012*cos(a),y+.012*sin(a),.047)],.0055,'gold' if n==133 else colors[n],4)
   if n==135:s(0,0,.05,.073,'eggplant','cube',12,.011)
  s(0,0,.057,.073,'paneer','strip',12,.004)
 elif n==132:
  p()
  for j in range(5):M.box(0,0,.015+j*.012,.089,.064,.006,'gold' if j%2==0 else 'redcurry',.12)
  M.box(0,0,.077,.084,.060,.004,'cream',.12);s(0,0,.083,.060,'bread','cube',15,.004)
 elif n in (136,137):
  p();r(0,0,.103,'yellowrice' if n==136 else 'rice',[I('cream','bean',15,.005)] if n==136 else [I('nut','strip',13,.014),I('leaf','leaf',8,.009)])
 elif n==138:
  p();M.lathe(0,0,[(0,.012),(.096,.012),(.099,.023),(.079,.044),(0,.054)],'redcurry',irr=.12)
  s(0,0,.050,.077,'potato','bean',28,.011);s(0,0,.059,.065,'paneer','strip',12,.005)
 elif n==139:
  p();M.lathe(0,0,[(0,.012),(.094,.012),(.098,.021),(.079,.039),(0,.044)],'cream',irr=.12)
  s(0,0,.044,.077,'gold','cube',21,.015);M.garnish()
 elif n==140:
  M.bowl(0,0,.106,'ceramic','yellowdal')
  for k in range(max(3,int(21*M.d))):
   a=M.rng.uniform(0,2*pi);r0=M.rng.uniform(0,.075);M.torus(r0*cos(a),r0*sin(a),.054,.011,.004,'gold',ell=.82,segments=max(6,M.n//2))
 elif n==141:
  p();M.box(0,0,.037,.102,.077,.025,'bread',.13,.21);M.box(0,0,.064,.097,.073,.005,'fried',.13,.22)
  for x,y in [(-.065,.03),(-.026,-.038),(.022,.021),(.061,-.03)]:M.ball(x,y,.069,.013,.010,.003,'green');M.garnish(0,0,.07,.072)
 elif n==142:
  p()
  for x,y,a in [(-.045,.034,.4),(.042,-.034,-.4)]:
   M.lathe(x,y,[(0,.012),(.071,.012),(.074,.02),(.067,.031),(0,.033)],'bread',irr=.13,ell=.59,angle=a)
   s(x,y,.037,.039,'tomato','cube',12,.008);s(x,y,.044,.034,'leaf','leaf',7,.005)
 elif n==143:
  p()
  for i in range(6):
   a=i*pi/3;x=.065*cos(a);y=.065*sin(a);M.lathe(x,y,[(0,.012),(.037,.012),(.039,.018),(.037,.023),(0,.024)],'tomato',irr=.04)
   M.lathe(x+.014,y+.014,[(0,.021),(.032,.021),(.034,.026),(.030,.034),(0,.036)],'paneer',irr=.06)
   M.ball(x,y,.039,.019,.008,.002,'leaf',a)
 elif n==144:c('redcurry',[I('potato','cube',8,.013),I('peas','bean',17,.006),I('carrot','cube',10,.008),I('gold','strip',14,.009)],'ceramic')
 elif n==145:
  p();M.lathe(0,0,[(0,.012),(.078,.012),(.081,.022),(.071,.058),(0,.065)],'meat',irr=.17);M.lathe(-.01,.006,[(0,.063),(.025,.064),(.024,.069),(.019,.072),(0,.072)],'paneer')
  M.garnish(0,0,.065)
 elif n==146:
  p()
  for x,y in [(-.052,.036),(.049,.037),(.003,-.047)]:M.ball(x,y,.045,.038,.037,.038,'fried',irr=.16,n=M.n,r=M.r)
 elif n==147:
  p()
  for j in range(4):M.box(0,0,.016+j*.013,.089,.064,.0055,'eggplant' if j%2==0 else 'redcurry',.10)
  M.box(0,0,.067,.085,.060,.006,'paneer',.1);M.garnish(0,0,.075)
 elif n==148:
  p()
  for j in range(6):M.box(0,0,.018+j*.009,.065,.059,.0042,'cream' if j%2 else 'chocolate',.15,.06)
  M.box(0,0,.071,.062,.056,.003,'chocolate',.15,.05)
 elif n==149:
  p();M.lathe(0,0,[(0,.012),(.063,.012),(.064,.021),(.056,.064),(.043,.073),(0,.074)],'white',irr=.015)
  M.lathe(0,0,[(0,.073),(.04,.073),(.038,.077),(0,.078)],'syrup',irr=.07);M.ball(.015,.012,.081,.012,.009,.009,'tomato')
 elif n==150:
  M.bowl(0,0,.098,'ceramic','cream')
  for x,y,col in [(-.034,.013,'cream'),(.033,.021,'pink'),(.004,-.040,'chocolate')]:M.ball(x,y,.077,.039,.038,.040,col,irr=.12,n=M.n,r=M.r)
 elif n==151:
  p();M.ball(0,0,.035,.124,.034,.030,'bread',.11,n=M.n,r=M.r,irr=.08)
  for x in [-.07,-.027,.02,.066]:M.lathe(x,x*.11,.0 if False else [(0,.064),(.015,.064),(.010,.067),(0,.068)],'cream',ell=.35,angle=.98)
 elif n==152:
  p()
  for x,y,z in [(-.039,.020,.036),(.042,-.018,.040)]:
   pts=[(x+.049*cos(t),y+.040*sin(t),z) for t in [i*pi/10 for i in range(11)]]
   M.tube(pts,.027,'pastry',max(6,M.r))
   for t in [pi/5,2*pi/5,3*pi/5,4*pi/5]:M.ball(x+.051*cos(t),y+.041*sin(t),z,.029,.023,.026,'gold',t)
 elif n==153:
  p()
  for x,y,a in [(-.043,.033,.25),(.043,-.027,-.22)]:
   M.box(x,y,.035,.059,.033,.023,'bread',a,.24);M.box(x,y,.057,.057,.031,.006,'gold',a,.24)
   M.ball(x-.048,y,.035,.008,.009,.009,'chocolate',a)
 elif n==154:
  p();M.lathe(0,0,[(0,.012),(.104,.012),(.108,.025),(.101,.049),(.089,.047),(0,.045)],'bread',irr=.04);M.lathe(0,0,[(0,.046),(.087,.046),(.087,.05),(0,.051)],'cream',irr=.04)
  s(0,0,.053,.076,'meat','cube',19,.007);s(0,0,.056,.073,'paneer','cube',10,.006)
 elif n==155:
  p()
  for j in range(3):
   for i in range(7):
    x=(i-3)*.025;y=(j-1)*.043;a=.42
    M.lathe(x,y,[(0,.015),(.026,.015),(.028,.020),(.026,.025),(0,.025)],['eggplant','tomato','lightgreen'][(i+j)%3],irr=.035,ell=.74,angle=a)
 elif n==156:
  M.bowl(0,0,.106,'ceramic','orange')
  for x,y,a in [(-.033,.04,.6),(.036,-.022,-.8)]:M.ball(x,y,.060,.038,.019,.014,'fish',a,n=M.n,r=M.r)
  for k in range(max(2,int(8*M.d))):a=2*pi*k/8;M.torus(.055*cos(a),.055*sin(a),.06,.012,.006,'shrimp',ell=.80,segments=max(6,M.n//2))
  M.garnish()
 elif n==157:c('darkcurry',[I('chicken','bean',7,.022),I('nut','bean',10,.010),I('carrot','cube',9,.011)],'ceramic')
 elif n==158:c('darkcurry',[I('meat','cube',8,.022),I('carrot','cube',12,.011),I('onion','cube',7,.011)],'ceramic')
 elif n==159:c('cream',[I('chickpea','bean',29,.008),I('meat','strip',7,.017)],'ceramic')
 elif n==160:
  M.bowl(0,0,.104,'ceramic','darkcurry')
  M.lathe(0,0,[(0,.045),(.070,.045),(.071,.052),(.068,.067),(0,.070)],'bread',irr=.07);M.lathe(0,0,[(0,.067),(.064,.068),(.061,.073),(0,.076)],'gold',irr=.04,spot=.19)
 elif n==161:
  p();s(0,0,.027,.086,'lightgreen','leaf',32,.019);s(0,0,.038,.078,'tomato','cube',12,.014);s(0,0,.039,.075,'fish','strip',10,.012)
  for x,y in [(-.03,.035),(.04,-.03)]:M.ball(x,y,.05,.024,.019,.011,'white');M.ball(x,y,.06,.012,.009,.004,'gold')
 elif n==162:
  p();M.ball(-.045,0,.038,.060,.043,.021,'meat',.5,irr=.12,n=M.n,r=M.r);s(.055,0,.025,.046,'gold','strip',25,.013);M.garnish(-.04,0,.06,.035)
 elif n in (163,164):
  p();M.box(0,0,.021,.075,.06,.010,'bread',.18,.15);M.box(0,0,.035,.07,.055,.004,'pink',.18,.1);M.box(0,0,.047,.075,.06,.010,'bread',.18,.15);M.box(0,0,.061,.069,.054,.005,'gold',.18,.1)
  if n==164:M.lathe(0,0,[(0,.065),(.045,.065),(.046,.069),(.036,.074),(0,.074)],'white',irr=.12);M.ball(0,0,.079,.021,.020,.011,'gold')
 elif n==165:
  p();b(-.03,.025,.103,.012,'gold','crepe');M.box(.035,-.023,.032,.061,.038,.008,'gold',-.35,.22);s(.04,-.02,.044,.037,'sugar','bean',18,.003)
 elif n==166:
  p();M.box(0,0,.022,.093,.084,.010,'darkbread',.16,.2);M.box(0,0,.034,.059,.051,.008,'pink',.16,.15);M.lathe(0,0,[(0,.039),(.042,.040),(.041,.044),(0,.046)],'white',irr=.10);M.ball(0,0,.052,.020,.021,.009,'gold')
 elif n==167:
  M.lathe(0,0,[(0,.002),(.075,.002),(.079,.006),(.081,.054),(.078,.057),(.073,.053),(.066,.012),(0,.011)],'ceramic')
  M.lathe(0,0,[(0,.014),(.064,.016),(.069,.055),(.078,.073),(.067,.095),(.043,.105),(0,.109)],'gold',irr=.09,spot=.10)
 elif n==168:
  p();M.box(0,0,.031,.089,.063,.020,'cream',.2,.18);M.box(0,0,.054,.084,.059,.005,'gold',.2,.18);s(0,0,.06,.06,'potato','bean',15,.010)
 elif n==169:
  p();M.ball(-.03,.026,.044,.061,.038,.032,'darkcurry',.7,n=M.n,r=M.r);M.ball(.025,.073,.031,.033,.010,.012,'paneer',.7);s(.05,-.035,.027,.051,'potato','cube',13,.015);M.garnish()
 elif n==170:
  p();M.lathe(0,0,[(0,.012),(.101,.012),(.104,.021),(.101,.042),(0,.043)],'pastry',irr=.045)
  for i in range(8):
   a=2*pi*i/8;M.ball(.062*cos(a),.062*sin(a),.049,.040,.018,.013,'syrup',a+pi/2)
 elif n==171:
  p()
  for x,y,col in [(-.050,.038,'pink'),(.047,.037,'lightgreen'),(.005,-.045,'chocolate')]:
   M.lathe(x,y,[(0,.012),(.037,.012),(.039,.018),(.033,.027),(0,.029)],col,irr=.04);M.lathe(x,y,[(0,.026),(.034,.026),(.034,.032),(0,.032)],'cream');M.lathe(x,y,[(0,.032),(.038,.032),(.038,.040),(.031,.048),(0,.050)],col,irr=.045)
 elif n==172:
  p()
  for y in [-.04,.042]:
   M.ball(0,y,.036,.078,.028,.024,'pastry',n=M.n,r=M.r);M.ball(0,y,.055,.071,.024,.007,'chocolate',n=M.n,r=M.r)
 elif n==173:
  p()
  for x,y,a in [(-.053,.036,.55),(.047,.032,-.4),(.009,-.044,1.1)]:M.lathe(x,y,[(0,.012),(.043,.012),(.045,.020),(.036,.042),(0,.045)],'gold',irr=.10,ell=.60,angle=a)
 elif n==174:
  M.lathe(0,0,[(0,.002),(.070,.002),(.074,.005),(.078,.060),(.075,.063),(.071,.058),(.066,.014),(0,.014)],'ceramic');M.lathe(0,0,[(0,.045),(.067,.046),(.069,.056),(0,.057)],'syrup',irr=.018,spot=.10)
 elif n==175:
  p()
  for x,y in [(-.050,.039),(.048,.043),(.010,-.045)]:M.ball(x,y,.045,.037,.037,.033,'pastry',irr=.11,n=M.n,r=M.r);M.ball(x,y,.071,.030,.029,.011,'chocolate',irr=.11,n=M.n,r=M.r)
 elif n in (176,177,191,196):
  M.lathe(0,0,[(0,.002),(.127,.002),(.132,.010),(.130,.039),(.124,.04),(.121,.018),(0,.018)],'darkplate')
  M.box(-.141,0,.026,.025,.017,.006,'steel');M.box(.141,0,.026,.025,.017,.006,'steel')
  M.lathe(0,0,[(0,.019),(.118,.019),(.119,.032),(0,.036)],'blacklentil' if n==191 else 'yellowrice',irr=.05)
  if n==176:s(0,0,.041,.099,'chicken','bean',9,.020);s(0,0,.042,.103,'peas','bean',20,.006)
  elif n in (177,191):
   for j in range(max(2,int(7*M.d))):a=2*pi*j/7;M.torus(.074*cos(a),.074*sin(a),.046,.015,.006,'shrimp',ell=.82,segments=max(6,M.n//2))
   s(0,0,.039,.095,'fish','strip',12,.012)
  else:s(0,0,.043,.102,'meat','strip',12,.015)
  s(0,0,.041,.102,'rice','rice',36,.004);M.garnish(0,0,.045,.10)
 elif n==178:
  p();M.lathe(0,0,[(0,.012),(.104,.012),(.105,.02),(.100,.042),(.088,.050),(0,.052)],'gold',irr=.043,spot=.10)
  M.lathe(0,0,[(0,.049),(.091,.05),(.091,.056),(0,.056)],'cream',irr=.065)
  s(0,0,.058,.075,'potato','cube',18,.008)
 elif n==179:
  p();s(0,0,.022,.084,'potato','cube',23,.018);s(0,0,.048,.069,'redcurry','bean',12,.011);M.garnish()
 elif n in (180,181):
  M.bowl(0,0,.104,'ceramic','redcurry' if n==180 else 'orange')
  if n==180:s(0,0,.05,.075,'lightgreen','cube',12,.006);s(0,0,.051,.074,'tomato','cube',8,.006)
  else:s(0,0,.052,.072,'white','cube',8,.009);s(0,0,.053,.07,'pink','strip',10,.009)
 elif n==182:
  p()
  for x,y,a in [(-.049,.043,.4),(.04,.044,-.4),(-.045,-.038,.8),(.034,-.046,-.6)]:M.ball(x,y,.031,.038,.022,.020,'fried',a,n=M.n,r=M.r,irr=.1)
 elif n==183:
  p()
  for j in range(4):
   y=(j-2)*.034;x=(j%2)*.016
   M.tube([(x-.090,y,.025),(x-.046,y,.027),(x+.033,y,.025),(x+.073,y,.029)],.010,'fried',max(5,M.r))
  M.bowl(.079,.071,.037,'ceramic','chocolate');s(-.018,0,.038,.052,'sugar','bean',12,.003)
 elif n==184:
  p()
  for x,y,a in [(-.045,.033,.4),(.043,-.033,-.4)]:
   M.lathe(x,y,[(0,.012),(.076,.012),(.079,.020),(.071,.033),(0,.034)],'bread',irr=.12,ell=.53,angle=a)
   M.lathe(x,y,[(0,.034),(.063,.035),(.062,.038),(0,.039)],'tomato',irr=.14,ell=.48,angle=a)
 elif n==185:
  p()
  for k in range(max(4,int(16*M.d))):
   a=2*pi*k/16;rr=.04+.03*(k%2);x=rr*cos(a);y=rr*sin(a)
   M.lathe(x,y,[(0,.014),(.019,.014),(.022,.021),(.020,.033),(0,.035)],'pink',irr=.05)
   M.ball(x,y,.038,.007,.006,.003,'fishskin')
  s(0,0,.04,.078,'tomato','leaf',16,.005)
 elif n==186:c('darkcurry',[I('cream','bean',27,.011),I('meat','strip',9,.017)],'ceramic')
 elif n==187:
  p();s(0,0,.028,.087,'eggplant','cube',14,.015);s(0,0,.035,.075,'tomato','cube',15,.014);s(0,0,.042,.072,'lightgreen','cube',14,.013)
 elif n==188:
  M.bowl(0,0,.104,'darkplate','mustard')
  for k in range(max(3,int(7*M.d))):
   a=2*pi*k/7;x=.059*cos(a);y=.059*sin(a)
   M.torus(x,y,.058,.019,.008,'shrimp',ell=.76,segments=max(6,M.n//2))
  s(0,0,.057,.078,'white','strip',12,.005)
 elif n==189:
  p();M.ball(0,0,.035,.093,.061,.022,'fish',.2,irr=.13,n=M.n,r=M.r)
  M.lathe(0,0,[(0,.018),(.117,.019),(.116,.022),(0,.024)],'mustard',irr=.13)
  s(0,0,.060,.071,'white','strip',10,.006);M.garnish()
 elif n==222:
  p()
  for x,y,a in [(-.045,.041,.25),(.044,-.039,-.38)]:
   M.lathe(x,y,[(0,.012),(.075,.012),(.077,.020),(.070,.037),(.058,.036),(.054,.024),(0,.025)],'darkbread',irr=.10,ell=.50,angle=a)
   M.lathe(x,y,[(0,.025),(.055,.025),(.054,.033),(0,.034)],'rice',irr=.11,ell=.49,angle=a)
   s(x,y,.036,.031,'rice','rice',18,.004)
 elif n==283:
  p()
  for x,y,a in [(-.061,.035,.2),(.043,.035,-.4),(.009,-.050,.8)]:
   # Pinched thin crescent pastry with rolled repulgue edge.
   M.lathe(x,y,[(0,.012),(.055,.012),(.057,.019),(.048,.040),(.026,.045),(0,.044)],'pastry',irr=.07,ell=.64,angle=a)
   pts=[(x+.055*cos(t)*cos(a)-.035*sin(t)*sin(a),y+.055*cos(t)*sin(a)+.035*sin(t)*cos(a),.022) for t in [i*pi/max(6,M.n//2) for i in range(max(6,M.n//2)+1)]]
   M.tube(pts,.004,'gold',4)
 elif n in (190,208,250):
  p()
  if n in (190,250):
   M.lathe(0,0,[(0,.012),(.107,.012),(.110,.021),(.104,.049),(.090,.056),(0,.057)],'bread',irr=.035,ell=.86 if n==190 else 1)
   M.lathe(0,0,[(0,.056),(.021,.056),(.022,.059),(0,.06)],'char',irr=.045)
  else:
   for x,y,a in [(-.037,.026,.6),(.037,-.039,-.5)]:
    M.lathe(x,y,[(0,.012),(.071,.012),(.073,.02),(.059,.046),(.035,.053),(0,.048)],'pastry',irr=.12,ell=.60,angle=a)
    pts=[(x+.067*cos(t)*cos(a)-.042*sin(t)*sin(a),y+.067*cos(t)*sin(a)+.042*sin(t)*cos(a),.024) for t in [i*pi/max(6,M.n//2) for i in range(max(6,M.n//2)+1)]]
    M.tube(pts,.004,'fried',4)
 elif n==192:
  p();r(0,0,.102,'yellowrice',[I('gold','strip',24,.009),I('fish','strip',12,.012),I('char','bean',8,.006)])
 elif n==193:c('cream',[I('lightgreen','strip',26,.012),I('meat','bean',6,.016)],'ceramic')
 elif n==194:
  p()
  for j,cc in enumerate(['bread','pink','meat','bread']):M.box(0,0,.019+j*.012,.075,.062,.006,cc,.13,.15)
  M.box(0,0,.073,.078,.065,.006,'gold',.13,.18);M.lathe(0,0,[(0,.078),(.038,.078),(.04,.08),(0,.081)],'white',irr=.14);M.ball(0,0,.09,.018,.017,.009,'gold')
  s(.083,-.035,.023,.042,'gold','strip',17,.012)
 elif n==200:
  p()
  for x,y in [(-.050,.034),(.048,.036),(.004,-.046)]:
   M.lathe(x,y,[(0,.012),(.036,.012),(.040,.019),(.039,.029),(.031,.040),(0,.042)],'gold',irr=.10,spot=.14)
 elif n in (195,248):
  p()
  for x,y in [(-.053,.035),(.049,.035),(.007,-.048)]:
   M.lathe(x,y,[(0,.012),(.032,.012),(.038,.025),(.040,.047),(.035,.049),(0,.043)],'bread',irr=.12)
   M.lathe(x,y,[(0,.043),(.031,.043),(.033,.048),(.026,.054),(0,.056)],'cream' if n!=248 else 'syrup',irr=.05,spot=.13)
 elif n==197:
  M.bowl(0,0,.106,'brass','orange')
  for k in range(max(2,int(7*M.d))):
   a=2*pi*k/7;x=.064*cos(a);y=.064*sin(a)
   M.torus(x,y,.056,.012,.007,'shrimp',ell=.8,segments=max(6,M.n//2))
  s(0,0,.058,.08,'fishskin','strip',12,.014);M.garnish()
 elif n==198:
  p();M.ball(0,0,.032,.095,.052,.020,'bread',.25,n=M.n,r=M.r)
  s(0,0,.055,.067,'pink','strip',19,.014);M.ball(.006,.013,.080,.091,.050,.021,'bread',.25,n=M.n,r=M.r)
 elif n==199:
  p();M.ball(-.027,.023,.044,.071,.045,.035,'redcurry',.2,n=M.n,r=M.r);M.ball(.052,.055,.035,.037,.012,.011,'paneer',.3)
  s(.066,-.060,.028,.040,'gold','strip',18,.012);M.garnish()
 elif n==201:
  p();M.ball(-.046,.010,.039,.078,.041,.025,'fried',.7,n=M.n,r=M.r,irr=.17)
  s(.062,-.011,.025,.061,'gold','strip',27,.014)
 elif n in (202,203):
  p();M.box(0,0,.032,.094,.070,.020,'meat',.12,.17);M.box(0,0,.057,.094,.070,.012,'cream',.12,.17)
  for j in range(4 if M.d>.3 else 2):M.tube([(-.071,-.047+j*.030,.072),(0,-.047+j*.030,.075),(.071,-.047+j*.030,.072)],.004,'gold',4)
  if n==202:s(0,0,.075,.061,'leaf','leaf',12,.005)
 elif n==204:
  p();M.lathe(-.045,.043,[(0,.012),(.038,.012),(.040,.018),(.032,.024),(0,.025)],'white',irr=.16);M.ball(-.045,.043,.030,.018,.017,.009,'gold')
  M.ball(.05,.055,.029,.053,.016,.015,'meat',.3,n=M.n,r=M.r);s(-.054,-.047,.025,.043,'kidney','bean',18,.008);M.box(.055,-.045,.024,.043,.033,.009,'bread',-.2,.20);s(.039,.018,.025,.033,'pink','strip',6,.010)
 elif n==205:
  p();M.lathe(-.039,.001,[(0,.012),(.064,.012),(.067,.021),(.046,.048),(0,.059)],'cream',irr=.13)
  for j in range(3):M.ball(.045,(j-1)*.047,.025,.058,.016,.014,'meat',.20,n=M.n,r=M.r)
  M.lathe(-.039,0,[(0,.058),(.032,.058),(.032,.061),(0,.063)],'darkcurry',irr=.13)
 elif n==206:
  p()
  for x,y in [(-.052,.035),(.051,.035),(.005,-.045)]:
   M.lathe(x,y,[(0,.012),(.033,.012),(.045,.021),(.043,.058),(.036,.065),(.028,.058),(.02,.029),(0,.027)],'bread',irr=.16)
 elif n==207:
  p();M.box(-.025,0,.039,.096,.055,.026,'pastry',.1,.2);M.box(.060,-.015,.045,.026,.05,.030,'bread',.1,.2);M.box(.063,-.015,.047,.027,.040,.022,'pink',.1,.2);M.box(.065,-.015,.047,.028,.027,.018,'meat',.1,.16)
 elif n==209:
  p()
  for x,y in [(-.047,.028),(.043,-.030)]:
   M.lathe(x,y,[(0,.012),(.040,.012),(.047,.022),(.040,.043),(0,.046)],'fried',irr=.10,ell=.8);M.lathe(x,y,[(0,.046),(.030,.046),(.031,.050),(0,.052)],'meat',ell=.8);M.lathe(x,y,[(0,.052),(.021,.052),(.021,.054),(0,.055)],'white');M.ball(x,y,.057,.011,.011,.005,'gold')
 elif n==210:
  p();M.box(0,0,.024,.099,.074,.013,'gold',.05,.17)
  for j in range(3):M.ball(0,(j-1)*.048,.042,.076,.019,.018,'meat',.05,n=M.n,r=M.r)
 elif n==211:
  p();M.ball(-.036,.030,.032,.07,.044,.018,'meat',.6,n=M.n,r=M.r);s(.058,-.035,.025,.048,'potato','cube',12,.016);s(-.065,-.050,.026,.033,'lightgreen','cube',9,.012);M.bowl(.067,.068,.032,'brass','darkcurry')
 elif n==212:c('redcurry',[I('chicken','cube',8,.021)],'ceramic',True)
 elif n==213:
  p()
  for x,y,a in [(-.043,.035,.30),(.034,-.035,-.35)]:
   M.box(x,y,.023,.065,.045,.011,'bread',a,.24);M.box(x,y,.038,.060,.040,.005,'gold',a,.24)
 elif n==214:c('darkcurry',[I('meat','bean',8,.022),I('potato','cube',10,.017),I('carrot','cube',12,.010)],'ceramic')
 elif n==215:
  p();M.lathe(0,0,[(0,.012),(.101,.012),(.104,.025),(.073,.049),(0,.060)],'cream',irr=.15)
  s(0,0,.049,.081,'lightgreen','leaf',29,.008);M.lathe(0,0,[(0,.058),(.020,.058),(.018,.062),(0,.062)],'gold')
 elif n==216:
  p();M.lathe(0,0,[(0,.012),(.102,.012),(.105,.028),(.088,.064),(.055,.093),(0,.106)],'darkbread',irr=.12,spot=.08)
  for a in [0,pi/2]:M.tube([(-.050*cos(a),-.050*sin(a),.090),(0,0,.108),(.050*cos(a),.050*sin(a),.09)],.004,'cream',4)
 elif n==217:
  p();M.lathe(0,0,[(0,.012),(.076,.012),(.083,.025),(.073,.065),(.042,.087),(0,.091)],'meat',irr=.14)
  s(0,0,.077,.047,'brownrice','rice',28,.005)
 elif n==218:c('cream',[I('fish','strip',12,.012),I('potato','cube',12,.013),I('lightgreen','leaf',12,.006)],'ceramic')
 elif n==219:
  p()
  for x,y,a in [(-.038,.039,.26),(.039,-.036,-.26)]:
   M.box(x,y,.023,.070,.043,.010,'darkbread',a,.2);s(x,y,.039,.041,'fish','strip',10,.013);s(x,y,.043,.035,'lightgreen','leaf',7,.009)
 elif n==220:
  p()
  for x,y in [(-.055,.037),(.042,.044),(-.038,-.041),(.045,-.047)]:M.ball(x,y,.032,.029,.027,.023,'meat',irr=.11,n=M.n,r=M.r)
  M.bowl(.086,.078,.030,'ceramic','redcurry');M.garnish()
 elif n==221:
  p()
  for j in range(5):M.box((j%2)*.028-.012,(j-2)*.035,.024,.085,.017,.007,'shrimp',.30,.24)
  s(0,0,.036,.081,'leaf','leaf',18,.007)
 elif n==223:
  p();M.box(0,0,.050,.104,.075,.038,'darkbread',.08,.24);M.box(.081,.045,.042,.023,.062,.028,'brownrice',.08,.18)
 elif n==224:
  p()
  for x,y in [(-.048,.036),(.051,.038),(.004,-.04)]:
   M.lathe(x,y,[(0,.012),(.035,.012),(.042,.024),(.039,.05),(0,.06)],'pastry',irr=.1)
   pts=[(x+.032*i/max(9,M.n)*cos(i*.7),y+.032*i/max(9,M.n)*sin(i*.7),.061) for i in range(max(9,M.n))];M.tube(pts,.003,'syrup',4)
 elif n==225:
  p();M.box(0,0,.031,.089,.065,.020,'gold',.15,.13);s(0,0,.056,.077,'nut','cube',30,.006)
 elif n==230:
  p();M.ball(-.005,0,.031,.096,.052,.020,'bread',.1,n=M.n,r=M.r)
  for j in range(max(5,int(26*M.d))):
   a=M.rng.uniform(0,2*pi);rr=M.rng.uniform(.018,.071);x=rr*cos(a);y=.65*rr*sin(a)
   M.box(x,y,.052+M.rng.uniform(-.005,.009),.025,.004,.004,'meat',a,.19)
  M.ball(.008,.003,.080,.087,.051,.022,'bread',-.05,n=M.n,r=M.r)
  s(.012,-.032,.052,.047,'pink','strip',10,.010)
 elif n in (226,227,234,247):
  p()
  if n==234:
   M.ball(0,0,.029,.099,.042,.018,'bread',.15,n=M.n,r=M.r);s(0,0,.056,.07,'shrimp','cube',18,.012);s(0,0,.061,.064,'white','strip',12,.007)
  elif n==247:
   M.box(0,0,.023,.088,.06,.010,'bread',.20,.18)
   for j in range(5 if M.d>.3 else 3):M.box(0,0,.036+j*.008,.078+(j%2)*.004,.050,.004,'pink',.2+j*.03,.18)
   M.box(0,0,.081,.088,.06,.010,'bread',.20,.18)
  else:
   M.lathe(0,0,[(0,.012),(.084,.012),(.085,.025),(.077,.036),(0,.037)],'bread',irr=.06)
   M.lathe(0,0,[(0,.032),(.078,.034),(.083,.044),(.077,.059),(0,.059)],'meat',irr=.10)
   if n==226:M.box(0,0,.061,.066,.062,.004,'gold',.42,.13)
   if n==230:s(0,0,.065,.069,'meat','strip',29,.010)
   M.lathe(0,0,[(0,.065),(.076,.065),(.084,.077),(.075,.110),(.045,.125),(0,.128)],'bread',irr=.05)
   s(0,0,.126,.049,'white','rice',18,.003)
 elif n==228:
  p();M.ball(0,0,.032,.100,.040,.020,'bread',.2,n=M.n,r=M.r)
  M.ball(0,0,.055,.096,.020,.018,'meat',.2,n=M.n,r=M.r)
  M.tube([(-.080+.016*i,-.015*cos(i*2),.072) for i in range(11)],.003,'gold',4)
 elif n==229:
  p()
  for j in range(5):
   x=(j-2)*.028;M.box(x,0,.033,.036,.061,.019,'meat',-.12,.2);M.box(x,0,.054,.035,.06,.003,'char',-.12,.22)
 elif n==231:
  p()
  for x,y,a in [(-.044,.035,.5),(.052,.037,-.6),(-.018,-.047,-.9),(.067,-.045,.5)]:
   M.ball(x,y,.035,.044,.022,.021,'orange',a,n=M.n,r=M.r,irr=.15);M.ball(x+.040*cos(a),y+.04*sin(a),.030,.018,.008,.009,'paneer',a)
  M.garnish()
 elif n==232:
  M.bowl(0,0,.102,'ceramic','gold')
  for k in range(max(4,int(30*M.d))):
   a=M.rng.uniform(0,2*pi);rr=M.rng.uniform(.005,.073);x=rr*cos(a);y=rr*sin(a)
   M.torus(x,y,.057,.009,.004,'gold',ell=.77,angle=a,segments=max(6,M.n//2))
 elif n==233:c('cream',[I('fish','bean',10,.010),I('potato','cube',14,.012)],'ceramic')
 elif n==235:
  p();r(0,0,.104,'brownrice',[I('meat','bean',12,.010),I('tomato','cube',9,.009),I('lightgreen','strip',10,.009),I('shrimp','bean',9,.012)])
 elif n==236:c('darkcurry',[I('chicken','bean',6,.017),I('meat','bean',8,.013),I('lightgreen','strip',10,.010)],'ceramic')
 elif n==237:
  M.bowl(0,0,.102,'ceramic','cream')
  for k in range(max(3,int(6*M.d))):
   a=2*pi*k/6;M.torus(.060*cos(a),.060*sin(a),.060,.021,.007,'shrimp',ell=.80,segments=max(6,M.n//2))
  M.garnish()
 elif n==238:
  p();M.box(0,0,.037,.094,.071,.024,'gold',.15,.20);M.box(0,0,.063,.090,.068,.004,'fried',.15,.20)
 elif n==239:
  p()
  for x,y in [(-.046,.034),(.045,.033),(.001,-.044)]:M.lathe(x,y,[(0,.012),(.042,.012),(.044,.024),(.042,.055),(.036,.061),(0,.063)],'bread',irr=.12)
  s(0,0,.066,.068,'cream','bean',20,.012)
 elif n==240:
  p();M.ball(-.022,.02,.035,.095,.067,.020,'fried',.2,n=M.n,r=M.r,irr=.18);M.lathe(-.02,.02,[(0,.051),(.070,.052),(.073,.056),(0,.058)],'cream',irr=.12,ell=.72)
  M.lathe(.083,-.056,[(0,.013),(.033,.013),(.034,.030),(0,.049)],'cream',irr=.12)
 elif n==241:
  p()
  for j in range(4 if M.d>.3 else 2):M.lathe(0,0,[(0,.012+j*.012),(.101,.012+j*.012),(.103,.017+j*.012),(.099,.023+j*.012),(0,.025+j*.012)],'gold',irr=.05)
  M.lathe(0,0,[(0,.062),(.072,.063),(.070,.067),(0,.069)],'syrup',irr=.16);M.box(0,0,.076,.022,.019,.008,'cream',.3)
 elif n==242:
  p();M.box(0,0,.026,.091,.078,.014,'gold',.14,.18)
  for j in range(-2,3):
   y=j*.027
   M.tube([(-.072,y,.041),(.072,y,.041)],.003,'bread',4)
   M.tube([(y,-.065,.041),(y,.065,.041)],.003,'bread',4)
  M.box(0,0,.053,.021,.019,.007,'cream',.2)
 elif n in (243,244,245):
  p();M.lathe(0,0,[(0,.012),(.107,.012),(.111,.022),(.107,.050),(.098,.052),(0,.051)],'pastry',irr=.065)
  M.lathe(0,0,[(0,.050),(.095,.050),(.095,.055),(0,.057)],'orange' if n==245 else 'syrup',irr=.06)
  if n==243:
   for j in range(-2,3):M.tube([(-.082,j*.03,.060),(.082,j*.03,.06)],.005,'bread',4);M.tube([(j*.03,-.082,.061),(j*.03,.082,.061)],.005,'bread',4)
  elif n==244:s(0,0,.065,.085,'nut','bean',28,.009)
  else:M.ball(0,0,.065,.022,.022,.015,'cream')
 elif n==246:
  p();s(0,0,.026,.084,'gold','strip',39,.013);s(0,0,.048,.070,'paneer','cube',16,.009);s(0,0,.055,.065,'darkcurry','leaf',13,.009)
 elif n==249:
  p()
  for x,y in [(-.044,.028),(.047,-.036)]:
   for j,cc in enumerate(['chocolate','cream','chocolate']):M.box(x,y,.020+.019*j,.061,.047,.009,cc,.12,.075)
 elif n in (251,252,253,254):
  p()
  for x,y,a in [(-.052,.035,.20),(.041,-.037,-.35)]:
   v=[];f=[];N=max(8,M.n)
   for j in range(N+1):
    t=pi*j/N;xx=.060*cos(t);z=.018+.040*(1-sin(t))
    for yy in [-.032,.032]:v.append((x+xx*cos(a)-yy*sin(a),y+xx*sin(a)+yy*cos(a),z))
   for j in range(N):f.append((2*j,2*j+1,2*j+3,2*j+2))
   # Open tortilla shell with two visible folded lips; add ingredient core.
   M.append(v,f,'gold',.13)
   color={251:'meat',252:'pink',253:'darkcurry',254:'fish'}[n]
   s(x,y,.040,.038,color,'strip' if n==252 else ('bean' if n==253 else 'cube'),18,.010)
   s(x,y,.055,.036,'lightgreen','leaf',12,.007)
   if n==251:s(x,y,.053,.028,'gold','cube',8,.005)
   elif n==254:s(x,y,.053,.030,'white','strip',8,.007)
 elif n==255:
  p()
  for x,y,a in [(-.042,.033,.3),(.042,-.035,-.3)]:
   # Wedge with cut edge exposing cheese filling
   pts=[(x,y), (x-.061,y-.030),(x-.039,y+.042),(x+.041,y+.045)]
   v=[(xx,yy,.012) for xx,yy in pts]+[(xx,yy,.028) for xx,yy in pts]
   M.append(v,[(3,2,1,0),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)],'bread',.12)
   M.box(x-.015,y-.016,.025,.038,.004,.003,'cream',.3)
 elif n in (256,257):
  p()
  for j in range(3 if M.d>.3 else 2):
   y=(j-1)*.049
   M.tube([(-.087,y,.031),(-.03,y,.032),(.03,y,.031),(.087,y,.03)],.019,'gold',max(6,M.n//2))
  s(0,0,.055,.074,'lightgreen' if n==256 else 'redcurry','leaf',22,.009)
  s(0,0,.058,.069,'paneer','strip',14,.006);M.garnish()
 elif n==258:
  p()
  for k in range(max(4,int(22*M.d))):
   a=M.rng.uniform(0,2*pi);rr=M.rng.uniform(.008,.079);x=rr*cos(a);y=rr*sin(a)
   M.append([(x-.017,y-.012,.022),(x+.023,y-.007,.025),(x+.002,y+.020,.031),(x-.017,y-.012,.026),(x+.023,y-.007,.029),(x+.002,y+.020,.035)],[(0,2,1),(3,4,5),(0,1,4,3),(1,2,5,4),(2,0,3,5)],'gold',.13)
  s(0,0,.041,.06,'redcurry','bean',14,.008);s(0,0,.050,.060,'paneer','cube',12,.007)
 elif n==259:
  p()
  for y in [-.046,.043]:
   M.tube([(-.086,y,.035),(-.034,y,.036),(.03,y,.035),(.084,y,.034)],.027,'lightgreen',max(6,M.n//2))
   for x in [-.045,.045]:M.torus(x,y,.035,.028,.002,'bread',ell=1,angle=pi/2,segments=max(6,M.n//2))
 elif n==260:c('redcurry',[I('cream','bean',28,.010),I('meat','cube',9,.012),I('lightgreen','leaf',15,.007)],'ceramic')
 elif n==261:c('redcurry',[I('meat','strip',25,.012),I('cream','bean',14,.008)],'ceramic')
 elif n==262:
  p();M.ball(0,0,.044,.09,.060,.030,'chicken',.20,n=M.n,r=M.r);M.ball(0,0,.061,.092,.060,.018,'chocolate',.2,n=M.n,r=M.r)
  s(0,0,.075,.066,'cream','rice',28,.004)
 elif n==263:
  p()
  for x,y,a in [(-.042,.029,.45),(.046,-.032,-.5)]:
   M.ball(x,y,.041,.075,.026,.024,'green',a,irr=.13,n=M.n,r=M.r);M.ball(x,y,.050,.059,.017,.010,'cream',a,irr=.11,n=M.n,r=M.r)
  s(0,0,.055,.07,'redcurry','leaf',14,.009)
 elif n==264:
  p();M.ball(0,0,.041,.112,.031,.031,'gold',.15,n=M.n,r=M.r,irr=.06)
  for j in range(6 if M.d>.3 else 3):
   x=(j-2.5)*.028;y=x*.15;M.torus(x,y,.042,.029,.002,'yellowrice',segments=max(6,M.n//2))
  s(0,0,.073,.071,'white','bean',15,.003)
 elif n==265:
  M.bowl(0,0,.103,'ceramic','cream');s(0,0,.051,.080,'gold','bean',48,.006);s(0,0,.055,.073,'tomato','leaf',10,.006)
 elif n in (266,267,268,269,274,289):
  p()
  if n in (268,274,289):
   for x,y in [(-.042,.032),(.042,-.035)]:
    M.lathe(x,y,[(0,.012),(.055,.012),(.057,.020),(.053,.047),(0,.05)],'gold',irr=.08)
    if n==268 or n==289:s(x,y,.05,.039,'meat' if n==268 else 'paneer','strip',10,.008)
  else:
   rr=.102 if n!=269 else .11;ell=.56 if n==269 else 1
   M.lathe(0,0,[(0,.012),(rr*.96,.012),(rr,.019),(rr*.91,.026),(0,.026)] if n!=267 else [(0,.012),(rr*.9,.012),(rr,.020),(rr*.98,.041),(rr*.82,.042),(rr*.78,.026),(0,.026)],'gold',irr=.09,ell=ell)
   s(0,0,.035,.071,'kidney','bean',14,.008);s(0,0,.043,.071,'lightgreen','leaf',15,.009);s(0,0,.05,.063,'paneer','cube',10,.006)
 elif n==270:
  p();s(0,0,.029,.082,'pink','strip',32,.016);s(0,0,.041,.076,'onion','strip',16,.008);M.garnish()
 elif n==271:c('redcurry',[I('meat','strip',26,.017),I('onion','cube',10,.006)],'ceramic')
 elif n==272:
  p();r(0,0,.102,'brownrice',[I('tomato','cube',14,.006),I('peas','bean',12,.006)])
 elif n==273:
  p();M.lathe(0,0,[(0,.012),(.098,.012),(.103,.021),(.073,.047),(0,.057)],'kidney',irr=.17);s(0,0,.051,.075,'paneer','strip',15,.005)
 elif n==275:
  p();r(0,0,.102,'brownrice',[I('kidney','bean',29,.008),I('lightgreen','cube',10,.006)])
 elif n==276:c('blacklentil',[I('kidney','bean',25,.009),I('meat','cube',10,.014)],'ceramic')
 elif n==277:
  p()
  for x,y in [(-.060,.042),(.010,.060),(.073,.024),(-.042,-.037),(.035,-.045)]:M.ball(x,y,.035,.030,.029,.028,'gold',irr=.07,n=M.n,r=M.r)
 elif n==278:
  M.bowl(0,0,.107,'darkplate','orange')
  for x,y,a in [(-.035,.031,.7),(.037,-.030,-.7)]:M.ball(x,y,.061,.040,.019,.014,'fish',a,n=M.n,r=M.r)
  s(0,0,.055,.080,'tomato','strip',12,.011);s(0,0,.056,.077,'onion','strip',11,.011);M.garnish()
 elif n==279:
  p()
  for x,y in [(-.052,.035),(.048,.035),(.005,-.048)]:M.lathe(x,y,[(0,.012),(.029,.012),(.042,.032),(.033,.057),(.018,.083),(0,.103)],'fried',irr=.08)
 elif n==280:
  p()
  for x,y in [(-.040,.039),(.043,-.039)]:
   M.lathe(x,y,[(0,.012),(.049,.012),(.054,.028),(.047,.058),(0,.063)],'fried',irr=.14)
   M.lathe(x+.008,y,[(0,.057),(.034,.057),(.034,.066),(0,.070)],'orange',irr=.20,ell=.65)
   s(x+.008,y,.071,.026,'shrimp','bean',9,.008);s(x+.008,y,.074,.023,'leaf','leaf',5,.007)
 elif n==281:
  p()
  for x,y in [(-.055,.037),(.047,.040),(-.046,-.043),(.046,-.045)]:
   M.ball(x,y,.037,.027,.027,.026,'chocolate',irr=.075,n=M.n,r=M.r);s(x,y,.061,.020,'darkbread','strip',16,.003)
 elif n==282:
  p()
  for x,y,a in [(-.046,.036,.8),(.050,.035,-.5),(.005,-.045,.2)]:M.ball(x,y,.036,.054,.032,.021,'meat',a,n=M.n,r=M.r,irr=.15);M.ball(x+.035*cos(a),y+.035*sin(a),.029,.015,.008,.008,'paneer',a)
 elif n==284:
  p();M.ball(0,0,.039,.101,.063,.026,'meat',.35,n=M.n,r=M.r,irr=.12)
  M.lathe(0,0,[(0,.061),(.067,.062),(.063,.068),(0,.070)],'green',irr=.20,ell=.69,angle=.35);M.garnish(0,0,.073,.054)
 elif n==285:c('cream',[I('potato','cube',12,.013),I('gold','bean',23,.006),I('meat','cube',8,.012)],'ceramic')
 elif n==286:
  p();s(0,0,.030,.084,'fish','cube',22,.016);s(0,0,.046,.071,'onion','strip',18,.010);s(0,0,.053,.07,'lightgreen','strip',10,.008);M.ball(.087,.066,.027,.027,.020,.014,'gold',.6)
 elif n==287:
  p();r(-.052,0,.067,'rice');s(.05,0,.027,.054,'meat','strip',18,.016);s(.048,0,.042,.049,'onion','strip',12,.012);s(.049,0,.045,.045,'tomato','strip',8,.014)
 elif n==288:
  p();r(-.056,.017,.064,'rice');M.lathe(.061,-.016,[(0,.012),(.065,.012),(.067,.022),(.043,.043),(0,.052)],'yellowdal',irr=.12);s(.061,-.016,.049,.052,'chicken','strip',18,.010);s(.07,-.022,.054,.032,'char','bean',6,.008)
 elif n==290:
  p();r(-.051,.040,.057,'rice');s(.05,.041,.025,.039,'kidney','bean',19,.008);M.lathe(-.048,-.047,[(0,.012),(.039,.012),(.042,.019),(.037,.024),(0,.027)],'white',irr=.14);M.ball(-.048,-.047,.031,.017,.017,.009,'gold');M.ball(.049,-.046,.031,.050,.019,.016,'meat',.1,n=M.n,r=M.r)
 elif n==291:
  p();r(0,0,.104,'redcurry',[I('tomato','cube',12,.007),I('lightgreen','cube',12,.006)]);M.garnish()
 elif n==292:c('yellowdal',[I('leaf','leaf',23,.010),I('meat','cube',8,.014)],'ceramic')
 elif n==293:
  p();M.lathe(0,0,[(0,.012),(.083,.012),(.092,.028),(.066,.075),(.027,.094),(0,.10)],'cream',irr=.045)
 elif n==294:
  p()
  for j in range(3):
   y=(j-1)*.053
   for i in range(4):M.box((i-1.5)*.047,y,.028,.021,.016,.016,'meat',i*.13,.2)
   M.tube([(-.106,y,.030),(.115,y,.030)],.002,'bread',4)
  s(0,0,.050,.081,'orange','leaf',14,.006)
 elif n==295:
  p()
  for j in range(2):M.lathe(-.022+j*.047,-.012+j*.025,[(0,.012+j*.007),(.098,.012+j*.007),(.101,.017+j*.007),(.097,.024+j*.007),(0,.025+j*.007)],'brownrice',irr=.075,ell=.90)
  s(.035,.01,.037,.079,'darkbread','bean',33,.003)
 elif n==296:
  M.bowl(0,0,.106,'ceramic','darkcurry');s(0,0,.055,.076,'chicken','bean',8,.022);M.ball(.024,-.026,.072,.026,.020,.025,'paneer',n=M.n,r=M.r)
 elif n==297:
  M.bowl(0,0,.106,'ceramic','orange');s(0,0,.052,.075,'mustard','bean',20,.004);M.garnish()
 elif n==298:
  M.lathe(0,0,[(0,.002),(.114,.002),(.120,.013),(.114,.040),(.104,.046),(.090,.033),(0,.037)],'brass')
  s(0,0,.052,.086,'chicken','bean',9,.021);s(0,0,.053,.082,'carrot','strip',12,.011);s(0,0,.054,.081,'potato','cube',12,.013)
  M.garnish(0,0,.066,.075)
 elif n==299:
  p();r(0,0,.104,'yellowrice',[I('carrot','cube',14,.009),I('lightgreen','strip',15,.012),I('chickpea','bean',16,.007)])
 elif n==300:
  p();M.box(0,0,.031,.089,.068,.019,'meat',.16,.17);M.box(0,0,.054,.086,.065,.008,'cream',.16,.17);s(0,0,.064,.064,'gold','leaf',14,.006)
 else: raise ValueError(n)
