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
IDS=list(range(122,132))
DATA=[
 ('Olive tree','olive','olive',4.0,2.25,14,0),
 ('Date palm','date','date_palm',6.25,2.20,14,1),
 ('Banana plant','banana','banana',3.0,1.45,15,2),
 ('Orange','orange','orange',3.45,1.81,14,3),
 ('Lemon','lemon','lemon',3.1,1.88,14,4),
 ('Lime','lime','lime',2.45,1.42,14,5),
 ('Grapevine','grape','grapevine',1.62,1.12,14,6),
 ('Pomegranate','pomegranate','pomegranate',3.0,1.68,14,7),
 ('Mango','mango','orchard_mango',4.1,2.28,14,8),
 ('Pineapple','pineapple','pineapple',.75,.55,15,9),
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
 name,resource,shape,H,R,bark,tile=DATA[i];m=Mesh(74000+i*617);rng=m.r
 master=lod=='MASTER';near=lod=='R0';mid=lod=='R1';d=lod;seg=9 if master else 4 if near else 2
 scale=.29 if state=='seedling' else 1;H*=scale;R*=scale;flowering=state=='mature';dead=state=='dead';harv=state=='harvested';stemtile=14 if dead else 15
 def stem(ps,rs,wood=False):m.tube(ps,rs,14 if dead else 13 if wood else stemtile,6 if master else 4 if near else 3)
 def leafat(q,a,l,w,tilt=.15,kind='lance',masked=False):
  q=V(q);u=V((math.cos(a),math.sin(a),tilt));end=q+u*l
  if masked:m.card((q+end)/2,u,V((-math.sin(a),math.cos(a),.55)),l,w,i+20)
  else:blade(m,q,end,w,seg,i,kind,.11)
 # Above-ground mature plant forms. Underground tubers/root harvest assets are not
 # visible on growing plants; harvest yields and loose inventory represented separately later.
 if shape in ('date_palm','banana'):
  # Palm has a tall rough single trunk and pinnate arching fronds; banana
  # has shorter green pseudostem and broad torn laminae, never palm reskin.
  radius=H*(.027 if shape=='date_palm' else .048)
  q=V((0,0,.012));top=V((R*.045,-R*.025,H*(.78 if shape=='date_palm' else .62)))
  trunk=[q,top*.3,top*.65,top]
  stem(trunk,[radius,radius*.83,radius*.73,radius*.48],shape=='date_palm')
  if dead:return m
  n=12 if master else 7 if near else 4
  for k in range(n):
   a=k*TAU/n;u=V((math.cos(a),math.sin(a),0));start=top+V((0,0,H*.018*(k%3)))
   if shape=='date_palm':
    length=R*(.83+.13*(k%2));tip=start+u*length+V((0,0,H*(.065-.075*(k%3))))
    control=start+u*length*.45+V((0,0,H*(.16-.03*(k%3))));points=[start,control,tip]
    stem(points,[radius*.13,radius*.065,radius*.017])
    pair=18 if master else 4 if near else 0
    # Actual pinnate frond texture on shaped 3D planes, plus geometry leaflets near.
    v=V((-math.sin(a)*.48,math.cos(a)*.48,.88));m.card((start+tip)*.5+V((0,0,H*.065)),u+V((0,0,.18-.14*(k%3))),v,length*1.12,length*.65,i if flowering else i+10)
    if master or near or mid:m.card((start+tip)*.5+V((0,0,H*.025)),u+V((0,0,-.10)),V((-math.sin(a)*.80,math.cos(a)*.80,.56)),length*.96,length*.49,i if flowering else i+10)
    for jj in range(pair):
     t=.10+.83*jj/max(1,pair-1);ix=t*2;c=V(points[min(1,int(ix))]).lerp(V(points[min(2,int(ix)+1)]),ix-int(ix))
     leaflen=length*.27*math.sin(PI*t)**.60
     for sn in [-1,1]:
      aa=a+sn*(.70+.17*math.sin(t*PI));end=c+V((math.cos(aa),math.sin(aa),-.075))*leaflen
      broadleaf(m,c,end,leaflen*.26,8 if master else 2,i,'oval',.07)
   else:
    length=R*(.72+.20*(k%3));tip=start+u*length+V((0,0,H*(.15+.065*(k%2))))
    petiole=start+u*length*.22+V((0,0,H*.08));stem([start,petiole],[radius*.13,radius*.06])
    broadleaf(m,petiole,tip,length*.42,14 if master else 5 if near else 3,i,'ruffled',.22)
    if master or near:
     stem([petiole,tip],[radius*.045,radius*.014])
  if flowering:
   # Distinct hanging fruit clusters, primary source visualization.
   u=V((.16*R,0,0));loc=top+u-V((0,0,H*.10));stem([top,loc],[radius*.16,radius*.09])
   for j in range(10 if master else 4 if near else 2):
    a=j*2.4;c=loc+V((math.cos(a)*radius*.55,math.sin(a)*radius*.55,-.025*H*(j%4)))
    if shape=='date_palm':m.fruit(c,radius*.31,radius*.36,radius*.5,11,7 if master else 5)
    else:
     u=V((math.cos(a),math.sin(a),0));p1=c+u*radius*.85-V((0,0,radius*.13));p2=c+u*radius*1.43+V((0,0,radius*.20));p3=p2+u*radius*.10+V((0,0,radius*.30));m.tube([c,p1,p2,p3],[radius*.17,radius*.24,radius*.19,radius*.065],10,7 if master else 5 if near else 3)
  return m
 if shape=='pineapple':
  n=28 if master else 14 if near else 7
  for k in range(n):
   a=k*2.399;t=k/max(1,n-1);u=V((math.cos(a),math.sin(a),0));q=V((0,0,.010));tip=u*R*(.96-.54*t)+V((0,0,H*(.22+.53*t)))
   if dead:tip=u*R*.68+V((0,0,H*.09))
   broadleaf(m,q,tip,R*.12,9 if master else 4 if near else 3,14 if dead else i,'tooth',.19)
  if flowering:
   c=V((0,0,H*.44));stem([V((0,0,.01)),c],[.027*scale,.018*scale])
   ribbed_fruit(m,c,R*.22,H*.21,10,24 if master else 12 if near else 7,8 if master else 4 if near else 3,9,.06)
   for j in range(12 if master else 6 if near else 3):
    a=j*TAU/(12 if master else 6 if near else 3);broadleaf(m,c+V((0,0,H*.17)),c+V((R*.16*math.cos(a),R*.16*math.sin(a),H*.38)),R*.075,5 if master else 3,i,'lance',.05)
  return m
 if shape=='grapevine':
  # Resource-linked cultivated grape climbing espalier: representative woody
  # support wires/posts are static authored exterior, not a standalone item.
  for sn in [-1,1]:stem([V((sn*R*.78,0,0)),V((sn*R*.78,0,H*.83))],[.032*scale,.026*scale],True)
  stem([V((-R*.78,0,H*.80)),V((R*.78,0,H*.80))],[.013*scale,.013*scale],True)
  q=V((0,0,.01));c=V((R*.06,0,H*.67));stem([q,c],[.026*scale,.014*scale],True)
  for sn in [-1,1]:
   tip=V((sn*R*.82,R*.03,H*.77));stem([c,c.lerp(tip,.55),tip],[.013*scale,.009*scale,.004*scale],True)
   if dead:continue
   n=11 if master else 6 if near else 3
   for k in range(n):
    p=c.lerp(tip,.12+.83*k/max(1,n-1));a=(k%2)*PI+sn*.71
    q2=p+V((.03*math.cos(a),.055*math.sin(a),H*.09*math.sin(k*1.9)));stem([p,q2],[.004*scale,.002*scale]);p=q2
    ll=R*.53
    leafat(p,a,ll,ll*.84,.16,'tooth',True)
    if master or near:broadleaf(m,p,p+V((math.cos(a),math.sin(a),.12))*ll*.9,ll*.76,9 if master else 3,i,'lobed',.1)
    if flowering and k%3==0:
     end=p+V((0,0,-H*.18));stem([p,end],[.004*scale,.003*scale])
     for jj in range(6 if master else 3 if near else 1):
      aa=jj*2.399;pt=end+V((.025*scale*math.cos(aa),.025*scale*math.sin(aa),-.026*scale*(jj%3)));m.fruit(pt,.021*scale,.022*scale,.020*scale,12,6 if master else 5)
  return m
 if shape in ('olive','orange','lemon','lime','pomegranate','orchard_mango'):
  # Real species-specific silhouette and branching habits; cultivated mango
  # is a shorter trained orchard tree with fruit-bearing canopy, distinct
  # from earlier existing wild mango resource archetype.
  n={'olive':5,'orange':6,'lemon':6,'lime':5,'pomegranate':6,'orchard_mango':7}[shape]
  if mid:n=max(3,n-2)
  if lod=='R2' or state=='seedling':n=3
  radius=H*(.050 if shape=='olive' else .022 if shape in ('lime','pomegranate') else .028)
  central=shape not in ('pomegranate','lime')
  if shape=='olive':
   trunk=[V((0,0,0)),V((-R*.08,R*.04,H*.20)),V((R*.055,-R*.045,H*.43)),V((-R*.02,R*.04,H*.58))]
  elif central:trunk=[V((0,0,0)),V((.018*R,0,H*.28)),V((.05*R,.02*R,H*.59))]
  else:trunk=[V((0,0,0)),V((.011*R,0,H*.15))]
  stem(trunk,[radius*(1-.75*j/max(1,len(trunk)-1)) for j in range(len(trunk))],True)
  for k in range(n):
   a=k*2.399+i*.61;u=V((math.cos(a),math.sin(a),0))
   if shape=='olive':z=.34+.06*(k%2);z2=.73+.10*(k%3);reach=.89+.07*(k%2);rr=R*.68
   elif shape=='orange':z=.36+.045*k;z2=.78+.035*(k%3);reach=.74+.06*(k%2);rr=R*.98
   elif shape=='lemon':z=.35+.05*(k%3);z2=.71+.06*(k%3);reach=.94+.06*(k%2);rr=R*.79
   elif shape=='lime':z=.13+.04*(k%2);z2=.76+.09*(k%3);reach=.78+.12*(k%2);rr=R*.85
   elif shape=='pomegranate':z=.09+.04*(k%2);z2=.78+.075*(k%3);reach=.87+.10*(k%2);rr=R*.73
   else:z=.40+.047*k;z2=.87+.045*(k%3);reach=.86+.08*(k%2);rr=R*.91
   q=V((.025*R,0,H*z));midp=u*R*reach*.48+V((0,0,H*(z+.15)));tip=u*R*reach+V((0,0,H*z2))
   if mid:stem([q,tip],[radius*.37,radius*.062],True)
   else:stem([q,midp,tip],[radius*.39,radius*.22,radius*.055],True)
   if dead:continue
   groups=6 if master else (3 if n<=6 else 2) if near else 2
   for j in range(groups):
    p=midp.lerp(tip,.12+.8*j/max(1,groups-1));aa=a+(-1 if j%2 else 1)*(.55+.14*j)
    end=p+V((math.cos(aa),math.sin(aa),.30))*R*.27
    if not mid or j==0:stem([p,end],[radius*.11,radius*.04],True)
    count=9 if master else 4 if near else 4 if n<=4 else 3
    for l in range(count):
     yaw=aa+l*TAU/count+rng.uniform(-.26,.26);u1=V((math.cos(yaw),math.sin(yaw),rng.uniform(-.24,.30)));tilt=.23+.57*(l%3)/2;v1=V((-math.sin(yaw)*math.cos(tilt),math.cos(yaw)*math.cos(tilt),math.sin(tilt)))
     m.card(end+u1*rr*.17+V((0,0,rr*.12*(l%3-1))),u1,v1,rr,rr*.91,i if flowering else i+10)
     if master and l%2==0:leafat(end,yaw,rr*.32,rr*.13,.23,'lance' if shape in ('olive','orchard_mango') else 'oval')
    if flowering and master:
     # Fruit colors in texture; actual fruit surface present only in close master.
     for jj in range(2):
      loc=end+V((math.cos(aa+jj)*.05*scale,math.sin(aa+jj)*.05*scale,-.05*scale));m.fruit(loc,.037*scale,.038*scale,.047*scale,12 if shape=='pomegranate' else 11,7)
  return m
 return m

root=scene.collection;collection=bpy.data.collections.new('OriginFall flora exterior source');root.children.link(collection)
records=[];export_objs=[];masters=[]
for i,(name,resource,shape,H,R,bark,tile) in enumerate(DATA):
 aid=f'PLT-{IDS[i]:06}';col=bpy.data.collections.new(aid+' '+name);collection.children.link(col)
 pos=(i%5*14,i//5*14,0)
 rec={'id':aid,'name':name,'resource_reference':resource,'archetype':shape,'source':'docs/ecology/botany/originfall_plants_trees_crops_ecology_master_catalog_001_PLT_000001_000293.md.gz','source_sha':'0fdc1e4257db5b5e72108b595c32b13d5cc95318','scope':'Representative common-name visual archetype, not calibrated species statistics; mature fruiting primary only. Seedling, fruitless and dead variants visual, not simulated.','lods':{},'states':{}}
 for lod in ['MASTER','R0','R1','R2']:
  obj=create(i,lod).obj(aid+'_'+lod,col,pos if lod=='MASTER' else (0,0,0));obj['asset_id']=aid;obj['tier']=lod;obj.data.calc_loop_triangles();rec['lods'][lod]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)}
  if lod=='MASTER':masters.append(obj)
  else:export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 for state in ['seedling','harvested','dead']:
  obj=create(i,'R1',state).obj(aid+'_'+state,col,(0,0,0));obj['asset_id']=aid;obj['state']=state;obj.data.calc_loop_triangles();rec['states'][state]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)};export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Mediterranean_Tropical_Flora_013.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
g=out/'Mediterranean_Tropical_Flora_013.glb';bpy.ops.export_scene.gltf(filepath=str(g),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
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
(out/'manifest.json').write_text(json.dumps({'pack':'Mediterranean and Tropical Flora 013','records':records,'blender':bpy.app.version_string,'notes':'Original exterior botanical architecture, two shared atlases; no gameplay or physical FPS measurement.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ['MASTER','R0','R1','R2']]) for r in records])
