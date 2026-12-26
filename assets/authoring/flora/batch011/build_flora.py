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
IDS=list(range(102,112))
DATA=[
 ('Radish','radish','radish',.35,.28,0,0),
 ('Onion','onion','onion',.57,.17,1,1),
 ('Garlic','garlic','garlic',.60,.24,2,2),
 ('Leek','leek','leek',.72,.32,3,3),
 ('Cabbage','cabbage','cabbage',.35,.38,4,4),
 ('Kale','kale','kale',.85,.37,5,5),
 ('Lettuce','lettuce','lettuce',.26,.28,6,6),
 ('Cucumber','cucumber','cucumber',.35,.74,7,7),
 ('Pumpkin','pumpkin','pumpkin',.42,.85,8,8),
 ('Squash','squash','squash',.55,.67,9,9),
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
 def stem(ps,rs,wood=False):m.tube(ps,rs,14 if dead else 12 if wood else stemtile,6 if master else 4 if near else 3)
 def leafat(q,a,l,w,tilt=.15,kind='lance',masked=False):
  q=V(q);u=V((math.cos(a),math.sin(a),tilt));end=q+u*l
  if masked:m.card((q+end)/2,u,V((-math.sin(a),math.cos(a),.55)),l,w,i+20)
  else:blade(m,q,end,w,seg,i,kind,.11)
 # Above-ground mature plant forms. Underground tubers/root harvest assets are not
 # visible on growing plants; harvest yields and loose inventory represented separately later.
 if shape in ('radish','onion','garlic','leek','cabbage','lettuce') and harv:
  # Representative post-harvest leaf remnants, no underground produce shown.
  stem([(0,0,.005),(0,0,H*.10)],[.008*scale,.004*scale])
  for k in range(3):
   a=k*TAU/3;leafat(V((0,0,.008)),a,R*.20,R*.08,.18,'oval')
  return m
 if shape=='radish':
  n=12 if master else 8 if near else 6
  for k in range(n):
   a=k*TAU/n;u=V((math.cos(a),math.sin(a),0));q=V((0,0,.009));midp=u*R*.27+V((0,0,H*.34));tip=u*R*(.76+.15*(k%2))+V((0,0,H*(.48+.17*(k%3))))
   stem([q,midp],[.006*scale,.0035*scale])
   if dead:continue
   blade(m,midp,tip,R*.39,seg,i,'tooth',.19)
   for sn in [-1,1]:
    c=midp.lerp(tip,.33);leafat(c,a+sn*.94,R*.25,R*.18,.12,'tooth')
  return m
 if shape in ('onion','garlic','leek'):
  n=(13 if master else 8 if near else 6) if shape!='leek' else (12 if master else 8 if near else 5)
  if shape=='leek':
   stem([(0,0,.006),(0,0,H*.40)],[.035*scale,.026*scale])
  for k in range(n):
   a=(k%2)*PI+(k//2)*.085 if shape=='leek' else k*TAU/n
   u=V((math.cos(a),math.sin(a),0))
   z=H*(.70+.08*(k%4));base=V((u.x*.009*scale,u.y*.009*scale,H*.28 if shape=='leek' else .006))
   midp=u*R*.26+V((0,0,z*.62));tip=u*R*(.79+.13*(k%2))+V((0,0,z*(.86+.12*(k%3))))
   if dead:tip=u*R*.7+V((0,0,H*.15));midp=base.lerp(tip,.56)
   if shape=='onion':
    m.tube([base,base.lerp(midp,.55),midp,tip],[.008*scale,.010*scale,.007*scale,.0015*scale],14 if dead else i,7 if master else 5 if near else 3)
   else:
    broadleaf(m,base,tip,R*(.31 if shape=='leek' else .16),9 if master else 5 if near else 3,14 if dead else i,'oval',.21)
  if shape=='garlic' and flowering:
   pts=[V((0,0,.008)),V((0,0,H*.78)),V((R*.22,0,H*.99)),V((R*.38,0,H*.88)),V((R*.22,0,H*.79)),V((0,0,H*.90))]
   stem(pts,[.006*scale]*5+[.003*scale])
   m.fruit(pts[-1],.013*scale,.013*scale,.019*scale,13,5)
  return m
 if shape in ('cabbage','lettuce'):
  if dead:
   stem([(0,0,.008),(0,0,H*.25)],[.018*scale,.008*scale]);return m
  if state=='seedling':
   for k in range(5):
    a=k*TAU/5;broadleaf(m,V((0,0,.006)),V((math.cos(a)*R*.62,math.sin(a)*R*.62,H*.6)),R*.39,4,i,'oval',.16)
   return m
  if shape=='cabbage':
   # Firm closed head with overlapping leaf surfaces and lower spreading wrapper leaves.
   ribbed_fruit(m,(0,0,H*.46),R*.46,H*.43,i,36 if master else 18 if near else 10,12 if master else 6 if near else 4,7,.035)
   n=16 if master else 9 if near else 7
   for k in range(n):
    a=k*TAU/n;u=V((math.cos(a),math.sin(a),0))
    root=u*R*.035+V((0,0,.025*scale))
    tip=u*R*(.86+.08*(k%2))+V((0,0,H*(.18+.08*(k%3))))
    broadleaf(m,root,tip,R*.64,10 if master else 5 if near else 3,i,'oval',.22)
   if master or near:
    for k in range(13 if master else 7):
     a=k*2.399
     cabbage_wrap(m,(0,0,H*.46),R*.46,H*.43,a,i,10 if master else 5,6 if master else 3,k)

  else:
   # Loose-leaf lettuce forms a wide irregular soft-low rosette, no hard head.
   n=30 if master else 17 if near else 11
   for k in range(n):
    a=k*2.399;t=k/max(1,n-1);u=V((math.cos(a),math.sin(a),0))
    root=u*R*.025+V((0,0,H*.06));tip=u*R*(.88-.47*t)+V((0,0,H*(.40+.32*t+.09*math.sin(k*2.7))))
    broadleaf(m,root,tip,R*(.47+.12*math.sin(k)),12 if master else 6 if near else 3,i,'ruffled',.27)
  return m
 if shape=='kale':
  q=V((0,0,.008));tip=V((.03*scale,0,H*.89));stem([q,tip*.50,tip],[.021*scale,.014*scale,.007*scale])
  if dead:return m
  n=25 if master else 16 if near else 9
  for k in range(n):
   t=.24+.72*k/max(1,n-1);a=k*2.399;u=V((math.cos(a),math.sin(a),0));start=q.lerp(tip,t);root=start+u*R*.23
   stem([start,root],[.006*scale,.003*scale]);length=R*(1-.40*t)
   end=root+u*length+V((0,0,H*(.10-.14*t)))
   broadleaf(m,root,end,length*.75,11 if master else 6 if near else 3,i,'ruffled',.23)
   if master:
    for sn in [-1,1]:leafat(root.lerp(end,.55),a+sn*.88,length*.24,length*.13,.10,'tooth')
  return m
 if shape in ('cucumber','pumpkin','squash'):
  n=6 if master else 4 if near else 3
  for k in range(n):
   a=k*TAU/n;u=V((math.cos(a),math.sin(a),0));q=V((0,0,.014))
   # Pumpkin crawls far along ground; bush squash stands in a dense rosette.
   rise=.36 if shape=='pumpkin' else .55 if shape=='cucumber' else .80
   tip=u*R*.81+V((0,0,H*rise));points=[q,u*R*.39+V((0,0,H*.25)),tip]
   stem(points,[.009*scale,.007*scale,.003*scale])
   if dead:continue
   count=8 if master else 5 if near else 4 if mid else 2
   for j in range(count):
    t=.13+.81*j/max(1,count-1);ix=t*2;c=V(points[min(1,int(ix))]).lerp(V(points[min(2,int(ix)+1)]),ix-int(ix));aa=a+j*2.13;ll=R*(.49 if shape=='pumpkin' else .46 if shape=='squash' else .36)
    dest=c+V((math.cos(aa),math.sin(aa),.28))*ll*.25;stem([c,dest],[.004*scale,.0025*scale])
    leafat(dest,aa,ll,ll*.86,.25,'tooth',True)
    if master or near or (mid and j%2==0):broadleaf(m,dest,dest+V((math.cos(aa),math.sin(aa),.25))*ll,ll*.87,9 if master else 4 if near else 2,i,'lobed',.15)
   if flowering and (k==0 or (master and k%2==0)):
    loc=u*R*.64+V((0,0,.09*scale))
    if shape=='pumpkin':
     # Rounded orange lobed fruit with visible short stem, integral on vine.
     rad=.135*scale;z=.105*scale
     ribbed_fruit(m,loc,rad,z,11,36 if master else 18 if near else 6,7 if master else 2 if near else 2,9,.13)
     stem([loc+V((0,0,z*.64)),loc+V((.018*scale,0,z))],[.011*scale,.008*scale])
    elif shape=='cucumber':
     m.fruit(loc,.030*scale,.090*scale,.032*scale,10,8 if master else 6 if near else 5)
    else:
     m.fruit(loc,.070*scale,.125*scale,.058*scale,12,10 if master else 7 if near else 5)
    if master:flower(m,tip+V((0,0,.02*scale)),.044*scale,d,13,'star')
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
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Vegetable_Garden_Flora_011.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
g=out/'Vegetable_Garden_Flora_011.glb';bpy.ops.export_scene.gltf(filepath=str(g),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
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
(out/'manifest.json').write_text(json.dumps({'pack':'Vegetable Garden Flora 011','records':records,'blender':bpy.app.version_string,'notes':'Original exterior botanical architecture, two shared atlases; no gameplay or physical FPS measurement.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ['MASTER','R0','R1','R2']]) for r in records])
