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
IDS=list(range(92,102))
DATA=[
 ('Pigeon pea','pigeon_pea','pigeonpea',1.25,.47,0,0),
 ('Peanut','peanut','peanut',.33,.36,1,1),
 ('Potato','potato','potato',.47,.35,2,2),
 ('Sweet potato','sweet_potato','sweetpotato',.26,.60,3,3),
 ('Cassava','cassava','cassava',1.66,.62,4,4),
 ('Yam','yam','yam',1.25,.36,5,5),
 ('Carrot','carrot','carrot',.43,.27,6,6),
 ('Turnip','turnip','turnip',.31,.30,7,7),
 ('Beetroot','beetroot','beet',.40,.32,8,8),
 ('Parsnip','parsnip','parsnip',.62,.31,9,9),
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
def flower(m,c,r,d,tile,kind='ray'):
 c=V(c);n=20 if d=='MASTER' else 12 if d=='R0' else 5
 for j in range(n):
  a=j*TAU/n;u=V((math.cos(a),math.sin(a),0));v=V((-math.sin(a),math.cos(a),0))
  if kind=='star':m.face([c+u*r*.1,c+u*r*.94+v*r*.12,c+u*r,c+u*r*.93-v*r*.12],tile,0)
  else:m.face([c+u*r*.20,c+u*r*.93+v*r*.13,c+u*r*1.04-v*r*.13,c+u*r*.35-v*r*.11],tile,0)
 m.fruit(c,r*.26,r*.26,r*.12,tile,5 if d!='MASTER' else 7)
def create(i,lod,state='mature'):
 name,resource,shape,H,R,bark,tile=DATA[i];m=Mesh(74000+i*617);rng=m.r
 master=lod=='MASTER';near=lod=='R0';mid=lod=='R1';d=lod;seg=7 if master else 3 if near else 2
 scale=.29 if state=='seedling' else 1;H*=scale;R*=scale;flowering=state=='mature';dead=state=='dead';harv=state=='harvested';stemtile=14 if dead else 15
 def stem(ps,rs,wood=False):m.tube(ps,rs,14 if dead else 12 if wood else stemtile,6 if master else 4 if near else 3)
 def leafat(q,a,l,w,tilt=.15,kind='lance',masked=False):
  q=V(q);u=V((math.cos(a),math.sin(a),tilt));end=q+u*l
  if masked:m.card((q+end)/2,u,V((-math.sin(a),math.cos(a),.55)),l,w,i+20)
  else:blade(m,q,end,w,seg,i,kind,.11)
 # Above-ground mature plant forms. Underground tubers/root harvest assets are not
 # visible on growing plants; harvest yields and loose inventory represented separately later.
 if shape=='pigeonpea':
  n=6 if master else 4 if near else 2
  for k in range(n):
   a=k*TAU/n;u=V((math.cos(a),math.sin(a),0));q=V((0,0,.015));tip=u*R*.72+V((0,0,H*(.77+.07*(k%3))));stem([q,tip*.5,tip],[.015*scale,.010*scale,.004*scale],True)
   if dead:continue
   for j in range(8 if master else 5 if near else 2):
    t=.20+.62*j/max(1,(7 if master else 4 if near else 1));c=q.lerp(tip,t);aa=a+j*2.1;ll=R*.49
    for sn in [-1,0,1]:leafat(c,aa+sn*.63,ll*(1 if sn==0 else .78),ll*.30,.22,'lance',True)
    if flowering and j%2==1:
     v=V((math.cos(aa),math.sin(aa),0));p=c+v*.09;end=p+V((v.x*.05,v.y*.05,-.12))*scale;stem([p,end],[.013*scale,.004*scale])
   if flowering:
    for j in range(3 if master else 1):flower(m,tip+V((.022*j,-.014*j,0))*scale,.025*scale,d,13,'ray')
  return m
 if shape=='peanut':
  n=7 if master else 4 if near else 3
  for k in range(n):
   a=k*TAU/n;u=V((math.cos(a),math.sin(a),0));q=V((0,0,.009));tip=u*R*.84+V((0,0,H*(.60+.13*(k%3))));stem([q,tip*.5,tip],[.009*scale,.005*scale,.0024*scale])
   if dead:continue
   for j in range(4 if master else 3 if near else 2):
    c=q.lerp(tip,.24+.62*j/max(1,(3 if master else 2 if near else 1)));aa=a+j*1.8;ll=R*.28
    for sn in [-1,1]:
     leafat(c,aa+sn*.7,ll,ll*.63,.24,'oval',True)
     if master:leafat(c+V((math.cos(aa),math.sin(aa),.2))*ll*.45,aa+sn*.48,ll*.8,ll*.58,.18,'oval',True)
   if flowering:flower(m,tip-V((0,0,.06*scale)),.027*scale,d,13,'ray')
  return m
 if shape=='potato':
  n=6 if master else 4 if near else 2
  for k in range(n):
   a=k*TAU/n;u=V((math.cos(a),math.sin(a),0));q=V((0,0,.012));tip=u*R*.74+V((0,0,H*(.81+.11*(k%2))));stem([q,tip*.52,tip],[.012*scale,.008*scale,.003*scale])
   if dead:continue
   count=6 if master else 4 if near else 2
   for j in range(count):
    c=q.lerp(tip,.20+.64*j/max(1,count-1));aa=a+j*2.05;ll=R*.43
    leafat(c,aa,ll,ll*.58,.20,'oval',True)
    for sn in [-1,1]:leafat(c+V((math.cos(aa),math.sin(aa),.12))*ll*.23,aa+sn*.85,ll*.65,ll*.40,.15,'oval',True)
   if flowering:
    for jj in range(3 if master else 1):flower(m,tip+V((.022*jj,-.021*jj,0))*scale,.027*scale,d,11,'star')
  return m
 if shape in ('sweetpotato','yam'):
  n=7 if master else 4 if near else 3
  for k in range(n):
   a=k*TAU/n;u=V((math.cos(a),math.sin(a),0));q=V((0,0,.014))
   if shape=='sweetpotato':tip=u*R*.90+V((0,0,H*(.43+.15*(k%2))));points=[q,u*R*.37+V((0,0,H*.28)),tip]
   else:
    tip=u*R*.31+V((0,0,H*(.85+.08*(k%2))));points=[q,u*R*.40+V((0,0,H*.32)),u*R*.13+V((0,0,H*.64)),tip]
   stem(points,[.008*scale,.006*scale,.0025*scale] if len(points)==3 else [.009*scale,.006*scale,.004*scale,.0025*scale])
   if dead:continue
   for j in range(7 if master else 5 if near else 3):
    t=.12+.78*j/max(1,(6 if master else 4 if near else 2));uindex=t*(len(points)-1);idx=min(len(points)-2,int(uindex));c=V(points[idx]).lerp(V(points[idx+1]),uindex-idx);aa=a+j*2.22;ll=R*(.43 if shape=='sweetpotato' else .68)
    leafat(c,aa,ll,ll*.80,.24,'arrow',True)
    # Additional broad real geometric leaf beneath the cutout, near and master.
    if master or near:
     leafat(c,aa+.3,ll*.91,ll*.69,.23,'arrow',False)
   if flowering and shape=='sweetpotato' and k%2==0:flower(m,tip+V((0,0,.015*scale)),.045*scale,d,11,'ray')
  return m
 if shape=='cassava':
  n=5 if master else 4 if near else 3
  for k in range(n):
   a=k*TAU/n;u=V((math.cos(a),math.sin(a),0));q=V((0,0,.015));tip=u*R*.54+V((0,0,H*(.78+.12*(k%2))));stem([q,tip*.5,tip],[.033*scale,.019*scale,.007*scale],True)
   if dead:continue
   count=4 if master else 2 if near else 1
   for j in range(count):
    t=.59+.31*j/max(1,count-1);c=q.lerp(tip,t);aa=a+j*2.1;stem([c,c+V((math.cos(aa),math.sin(aa),.40))*R*.31],[.004*scale,.0025*scale]);center=c+V((math.cos(aa),math.sin(aa),.40))*R*.31
    # Hand-like five/seven narrow lobes meet at a single leaf petiole.
    lobes=7 if master else 5 if near else 3
    for b in range(lobes):
     angle=aa+b*TAU/lobes;length=R*(.47 if b%2 else .59);leafat(center,angle,length,length*.23,.12,'lance')
  return m
 if shape in ('carrot','parsnip'):
  n=8 if master else 5 if near else 3
  for k in range(n):
   a=k*TAU/n;u=V((math.cos(a),math.sin(a),0));q=V((0,0,.008));tip=u*R*(.84 if shape=='parsnip' else .75)+V((0,0,H*(.69+.10*(k%2))));stem([q,tip*.55,tip],[.0065*scale,.004*scale,.0014*scale])
   if dead:continue
   count=10 if master else (4 if shape=='parsnip' else 5) if near else 3
   for j in range(count):
    t=.22+.70*j/max(1,count-1);c=q.lerp(tip,t);l=R*(.43 if shape=='carrot' else .57)*math.sin(t*PI)**.65
    for sn in [-1,1]:
     aa=a+sn*1.10;leafat(c,aa,l,l*(.29 if shape=='carrot' else .52),.16,'tooth' if shape=='parsnip' else 'lance',True)
     if master or near:
      if shape=='parsnip':leafat(c,aa,l,l*.50,.16,'tooth',False)
      elif j%2==0:
       e=c+V((math.cos(aa),math.sin(aa),.15))*l
       for b in [-1,1]:leafat(c.lerp(e,.55),aa+b*.72,l*.42,l*.12,.12,'lance',True)
   # Most harvested carrots/parsnips in first season are leafy; a second-year flowering head not forced.
  return m
 if shape in ('turnip','beet'):
  n=11 if master else 7 if near else 4
  # Distinct basal leaf rosettes. Beet has burgundy petioles, not exposed underground root.
  for k in range(n):
   a=k*TAU/n;u=V((math.cos(a),math.sin(a),0));q=V((0,0,.014));t=H*(.44+.12*(k%3));tip=u*R*(.61+.13*(k%2))+V((0,0,t));middle=u*R*.24+V((0,0,H*.28))
   if shape=='beet':m.tube([q,middle],[.011*scale,.007*scale],10 if not dead else 14,6 if master else 4 if near else 3)
   else:stem([q,middle],[.007*scale,.004*scale])
   if dead:continue
   if shape=='beet':blade(m,middle,tip,R*.44,seg,i,'oval',.20)
   else:
    blade(m,middle,tip,R*.46,seg,i,'tooth',.16)
    if master:
     for sn in [-1,1]:leafat(middle.lerp(tip,.35),a+sn*.94,R*.19,R*.13,.10,'oval')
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
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Roots_And_Pulses_Flora_010.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
g=out/'Roots_And_Pulses_Flora_010.glb';bpy.ops.export_scene.gltf(filepath=str(g),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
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
(out/'manifest.json').write_text(json.dumps({'pack':'Roots and Pulses Flora 010','records':records,'blender':bpy.app.version_string,'notes':'Original exterior botanical architecture, two shared atlases; no gameplay or physical FPS measurement.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ['MASTER','R0','R1','R2']]) for r in records])
