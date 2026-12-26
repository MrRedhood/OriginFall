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
IDS=list(range(112,122))
DATA=[
 ('Tomato','tomato','tomato',1.08,.45,0,0),
 ('Eggplant','eggplant','eggplant',.84,.43,1,1),
 ('Okra','okra','okra',1.36,.42,2,2),
 ('Spinach','spinach','spinach',.34,.29,3,3),
 ('Apple tree','cultivated_apple','orchard_apple',3.6,2.0,14,4),
 ('Pear tree','cultivated_pear','orchard_pear',4.5,1.55,14,5),
 ('Peach','peach','peach',3.30,2.10,13,6),
 ('Plum','plum','plum',4.2,1.86,14,7),
 ('Apricot','apricot','apricot',3.8,2.17,13,8),
 ('Cherry','cherry','cherry',4.9,1.98,14,9),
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
 if shape in ('tomato','eggplant'):
  n=6 if master else 4 if near else 3
  for k in range(n):
   a=k*TAU/n;u=V((math.cos(a),math.sin(a),0));q=V((0,0,.012));tip=u*R*(.73 if shape=='tomato' else .60)+V((0,0,H*(.74+.08*(k%3))));stem([q,tip*.50,tip],[.013*scale,.008*scale,.004*scale])
   if dead:continue
   count=7 if master else 5 if near else 3
   for j in range(count):
    c=q.lerp(tip,.20+.70*j/max(1,count-1));aa=a+j*2.2;ll=R*(.58 if shape=='tomato' else .56)
    leafat(c,aa,ll,ll*.60,.19,'tooth' if shape=='tomato' else 'oval',True)
    if (master or near or (mid and j!=1)) and shape=='eggplant':broadleaf(m,c,c+V((math.cos(aa),math.sin(aa),.17))*ll,ll*.7,8 if master else 3 if near else 2,i,'oval',.17)
    if mid and shape=='tomato' and j==1:leafat(c,aa+.65,ll*.75,ll*.43,.25,'tooth',True)
    if shape=='tomato' and (master or near or j==1):
     for sn in [-1,1]:broadleaf(m,c,c+V((math.cos(aa+sn*.50),math.sin(aa+sn*.50),.15))*ll*.85,ll*.29,7 if master else 3 if near else 2,i,'ruffled',.15)
   if flowering and (master or k<2):
    c=q.lerp(tip,.56);end=c+u*.10*scale+V((0,0,-.065*scale));stem([c,end],[.005*scale,.004*scale])
    if shape=='tomato':
     for j in range(3 if master else 2):
      loc=end+V((u.x*.035*j,u.y*.035*j,-.035*j))*scale; m.fruit(loc,.034*scale,.033*scale,.032*scale,10,8 if master else 6 if near else 5)
    else:m.fruit(end,.045*scale,.043*scale,.11*scale,11,10 if master else 7 if near else 5)
  return m
 if shape=='okra':
  q=V((0,0,.008));tip=V((.04*scale,0,H*.97));stem([q,tip*.55,tip],[.018*scale,.012*scale,.005*scale])
  if dead:return m
  n=14 if master else 7 if near else 5 if mid else 4
  for k in range(n):
   t=.23+.70*k/max(1,n-1);a=k*2.399;c=q.lerp(tip,t);end=c+V((math.cos(a),math.sin(a),.32))*R*.37;stem([c,end],[.004*scale,.0025*scale])
   for j in range(7 if master else 5 if near else 3):
    ang=a+j*TAU/(7 if master else 5 if near else 3);L=R*(.42 if j%2 else .53);leafat(end,ang,L,L*.36,.1,'tooth')
   if flowering and k%3==0:
    u=V((math.cos(a),math.sin(a),.7));pt=c+u*.055*scale;stem([c,pt],[.004*scale,.003*scale])
    m.fruit(pt+V((0,0,.07*scale)),.017*scale,.018*scale,.066*scale,12,7 if master else 5)
  return m
 if shape=='spinach':
  if dead or harv:
   stem([(0,0,.005),(0,0,H*.13)],[.009*scale,.004*scale]);return m
  n=24 if master else 12 if near else 10 if mid else 6
  for k in range(n):
   a=k*2.399;t=k/max(1,n-1);u=V((math.cos(a),math.sin(a),0));q=V((0,0,.008));p=u*R*.19+V((0,0,H*.16));tip=u*R*(.84-.20*t)+V((0,0,H*(.45+.22*t)))
   stem([q,p],[.004*scale,.0028*scale]);broadleaf(m,p,tip,R*.37,10 if master else 5 if near else 3,i,'oval',.18)
  return m
 # Trained orchard forms are deliberately distinct from wild apple/pear: pruning
 # creates short open crown, clear trunk and evenly spaced productive branches.
 if shape in ('orchard_apple','orchard_pear','peach','plum','apricot','cherry'):
  n=7 if shape in ('orchard_pear','cherry') else 5 if shape in ('peach','orchard_apple') else 6
  if state=='seedling':n=3
  if mid:n=max(3,n-2)
  if lod=='R2':n=3
  radius=H*(.026 if shape in ('orchard_apple','peach') else .030)
  central=shape in ('orchard_pear','cherry','plum')
  trunk=[V((0,0,0)),V((.025*R,0,H*.35)),V((.04*R,.026*R,H*(.87 if central else .54)))]
  stem(trunk,[radius,radius*.63,radius*.17],True)
  if dead:
   for k in range(n):
    a=k*TAU/n;u=V((math.cos(a),math.sin(a),0));q=trunk[1];tip=u*R*.58+V((0,0,H*.70));stem([q,tip],[radius*.38,radius*.075],True)
   return m
  for k in range(n):
   a=k*TAU/n+(i*.73)+rng.uniform(-.13,.13);u=V((math.cos(a),math.sin(a),0))
   if shape=='orchard_apple':z=.47+.12*(k%2);z2=.74+.07*(k%2);reach=.90
   elif shape=='orchard_pear':z=.40+.065*k;z2=min(.98,.65+.065*k);reach=.86-.060*k
   elif shape=='peach':z=.32+.04*(k%2);z2=.79+.04*(k%2);reach=1.03
   elif shape=='plum':z=.39+.05*(k%3);z2=.74+.085*(k%3);reach=.72+.10*(k%3)
   elif shape=='apricot':z=.36+.045*(k%3);z2=.87+.045*(k%2);reach=.87
   else:z=.42+.065*k;z2=min(1.04,.77+.055*k);reach=.75+.075*(k%2)
   q=V((.028*R,.008*R,H*z));midp=u*R*reach*.52+V((0,0,H*(z+.12)));tip=u*R*reach+V((0,0,H*z2))
   if mid:stem([q,tip],[radius*.36,radius*.06],True)
   else:stem([q,midp,tip],[radius*.39,radius*.23,radius*.052],True)
   groups=6 if master else (3 if n<=6 else 2) if near else 2
   for j in range(groups):
    c=midp.lerp(tip,.2+.72*j/max(1,groups-1));aa=a+(-1 if j%2 else 1)*(.6+.13*j)
    end=c+V((math.cos(aa),math.sin(aa),.30))*R*.28
    if not mid or j==0:stem([c,end],[radius*.12,radius*.045],True)
    rr=R*(.93 if shape=='orchard_apple' else .89 if shape=='apricot' else .72 if shape=='peach' else .84 if shape=='plum' else .77)
    for l in range(9 if master else 4 if near else (4 if n<=4 else 3) if mid else 2):
     yaw=aa+l*TAU/(9 if master else 4 if near else (4 if n<=4 else 3) if mid else 2)+rng.uniform(-.26,.26);u1=V((math.cos(yaw),math.sin(yaw),rng.uniform(-.24,.30)));tilt=.24+.56*(l%3)/2;v1=V((-math.sin(yaw)*math.cos(tilt),math.cos(yaw)*math.cos(tilt),math.sin(tilt)))
     m.card(end+u1*rr*.19+V((0,0,rr*.12*(l%3-1))),u1,v1,rr,rr*.91,i if flowering else i+10)
     if master and l%2==0:leafat(end,yaw,rr*.29,rr*.13,.23,'oval',False)
    if master and flowering:
     # Actual small geometry fruit scattered only in high detail; district texture
     # includes species-specific fruit on the foliage atlas.
     for jj in range(2):
      loc=end+V((math.cos(aa+jj)*.05*scale,math.sin(aa+jj)*.05*scale,-.05*scale))
      m.fruit(loc,.035*scale,.035*scale,.041*scale,13,6)
  if shape in ('orchard_pear','cherry','apricot') and (master or near):
   c=trunk[-1];rr=R*(.70 if shape=='orchard_pear' else .60)
   for l in range(12 if master else 6):
    yaw=l*2.399;u=V((math.cos(yaw),math.sin(yaw),.15));v=V((-math.sin(yaw)*.48,math.cos(yaw)*.48,.88))
    m.card(c+u*rr*.24+V((0,0,rr*.11*(l%3-1))),u,v,rr,rr*.84,i if flowering else i+10)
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
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Orchard_And_Vegetable_Flora_012.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
g=out/'Orchard_And_Vegetable_Flora_012.glb';bpy.ops.export_scene.gltf(filepath=str(g),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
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
(out/'manifest.json').write_text(json.dumps({'pack':'Orchard and Vegetable Flora 012','records':records,'blender':bpy.app.version_string,'notes':'Original exterior botanical architecture, two shared atlases; no gameplay or physical FPS measurement.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ['MASTER','R0','R1','R2']]) for r in records])
