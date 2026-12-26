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
IDS=list(range(42,52))
DATA=[
 ('Nettle leaf','nettle_leaf','nettle',.88,.36,0,0),
 ('Wild garlic','wild_garlic','garlic',.35,.20,1,1),
 ('Wild onion','wild_onion','onion',.53,.19,2,2),
 ('Cattail rhizome','cattail_rhizome','cattail',1.65,.41,3,3),
 ('Burdock root','burdock_root','burdock',1.02,.63,4,4),
 ('Chicory root','chicory_root','chicory',.83,.32,5,5),
 ('Watercress','watercress','watercress',.21,.24,6,6),
 ('Sorrel leaf','sorrel_leaf','sorrel',.56,.25,7,7),
 ('Purslane','purslane','purslane',.15,.28,8,8),
 ('Lambsquarters','lambsquarters','lambsquarters',.79,.32,9,9),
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
 c=V(c);n=16 if d=='MASTER' else 9 if d=='R0' else 5
 for j in range(n):
  a=j*TAU/n;u=V((math.cos(a),math.sin(a),0));v=V((-math.sin(a),math.cos(a),0))
  if kind=='star':m.face([c+u*r*.1,c+u*r*.94+v*r*.12,c+u*r,c+u*r*.93-v*r*.12],tile,0)
  else:m.face([c+u*r*.20,c+u*r*.93+v*r*.13,c+u*r*1.04-v*r*.13,c+u*r*.35-v*r*.11],tile,0)
 m.fruit(c,r*.26,r*.26,r*.12,tile,5 if d!='MASTER' else 7)
def create(i,lod,state='mature'):
 name,resource,shape,H,R,bark,tile=DATA[i];m=Mesh(72600+i*619);rng=m.r
 master=lod=='MASTER';near=lod=='R0';mid=lod=='R1';d=lod;seg=9 if master else 5 if near else 3
 scale=.29 if state=='seedling' else 1
 H*=scale;R*=scale;flowering=state=='mature';dead=state=='dead';harv=state=='harvested'
 stemtile=14 if dead else 15
 def stem(ps,rs):
  m.tube(ps,rs,stemtile,6 if master else 4 if near else 3)
 def leaf_at(q,a,l,w,tilt=.10,kind='lance',masked=False):
  q=V(q);u=V((math.cos(a),math.sin(a),tilt));end=q+u*l
  if masked:
   v=V((-math.sin(a),math.cos(a),.63));m.card((q+end)/2,u,v,l,w,i+20)
  else:blade(m,q,end,w,seg,i,kind,.10)
 if shape in ('nettle','lambsquarters'):
  stems=3 if master else 2 if near else 1;levels=6 if master else 5 if near else 4
  for k in range(stems):
   a=k*TAU/max(stems,1)+.4;root=V((R*.14*math.cos(a),R*.14*math.sin(a),0));tip=root+V((.06*scale*math.cos(a),.06*scale*math.sin(a),H*(.90+.10*(k%2))))
   stem([root,root.lerp(tip,.5),tip],[.012*scale,.008*scale,.003*scale])
   if dead:continue
   for j in range(levels):
    t=.21+j*.65/max(1,levels-1);p=root.lerp(tip,t);aa=a+j*1.55
    for side in [-1,1] if shape=='nettle' or j%2==0 else [1]:
     angle=aa+(0 if side==1 else PI);l=R*(.91-.24*t)*(0.65 if harv else 1)
     leaf_at(p,angle,l,l*.76 if shape=='nettle' else l*.80,.40,'tooth',True)
   if flowering:
    for j in range(3 if master else 2):m.fruit(tip+V((.009*scale*j,0,-.02*scale*j)),.012*scale,.011*scale,.023*scale,15,5)
 elif shape in ('garlic','onion','cattail','sorrel'):
  count=8 if master else 6 if near else 4
  if shape=='cattail':count=10 if master else 7 if near else 5
  for k in range(count):
   a=k*TAU/count+.17;q=V((0,0,.012*scale));l=R*(.86+.13*(k%2))
   if shape=='cattail':end=q+V((l*math.cos(a),l*math.sin(a),H*(.65+.12*(k%3))));w=.065*scale
   elif shape=='onion':end=q+V((l*.7*math.cos(a),l*.7*math.sin(a),H*(.52+.14*(k%3))));w=.024*scale
   elif shape=='sorrel':end=q+V((l*math.cos(a),l*math.sin(a),H*.23));w=.092*scale
   else:end=q+V((l*math.cos(a),l*math.sin(a),H*(.44+.10*(k%3))));w=.075*scale
   if dead:
    stem([q,end*.55],[.0025*scale,.001*scale]);continue
   if harv:end=q+(end-q)*.62
   blade(m,q,end,w,seg,i,'arrow' if shape=='sorrel' else 'lance',.09)
  if flowering:
   stems=3 if master else 2
   for k in range(stems):
    a=k*TAU/stems;c=V((R*.14*math.cos(a),R*.14*math.sin(a),H*(.87+.10*k)))
    stem([V((0,0,.015*scale)),c],[.010*scale,.005*scale])
    if shape=='cattail':
     end=c+V((0,0,H*.135));stem([c,end],[.022,.018]);m.fruit(c+V((0,0,H*.035)),.028,.028,H*.14,12,8 if master else 6)
    elif shape in ('garlic','onion'):
     for j in range(7 if master else 5 if near else 3):
      aa=j*TAU/7;q=c+V((.031*math.cos(aa),.031*math.sin(aa),.019));flower(m,q,.017 if shape=='garlic' else .019,d,10 if shape=='garlic' else 11,'star')
    else:
     for j in range(5 if master else 3):
      q=c+V((.035*math.cos(j*TAU/3),.035*math.sin(j*TAU/3),-.025*j));m.fruit(q,.010,.009,.013,12,5)
 elif shape in ('burdock','chicory'):
  # Broad heart-like basal burdock leaves versus narrow chicory branching stems.
  kmax=7 if master else 5 if near else 3
  for k in range(kmax):
   a=k*TAU/kmax;end=V((R*.37*math.cos(a),R*.37*math.sin(a),H*.31));q=V((0,0,.015*scale));stem([q,end],[.018*scale,.006*scale])
   if not dead:leaf_at(end,a,R*.91*(.55 if harv else 1),R*.86 if shape=='burdock' else R*.20,.37,'oval' if shape=='burdock' else 'tooth',shape=='burdock')
  if flowering:
   tip=V((.025,0,H*.97));stem([V((0,0,0)),V((0,0,H*.52)),tip],[.013,.009,.004])
   for k in range(4 if master else 3):
    a=k*2.1;base=V((0,0,H*(.50+k*.12)));end=base+V((R*.35*math.cos(a),R*.35*math.sin(a),H*.15));stem([base,end],[.006,.003])
    if shape=='burdock':m.fruit(end,.036,.036,.045,11,8 if master else 6)
    else:flower(m,end,.048,d,9,'ray')
 elif shape in ('watercress','purslane'):
  count=5 if master else 4 if near else 3
  for k in range(count):
   a=k*TAU/count;u=V((math.cos(a),math.sin(a),0));q=V((0,0,.013));end=q+u*R*.95+V((0,0,H*(.75 if shape=='watercress' else .42)))
   mid=q.lerp(end,.6)+V((0,0,H*.13));stem([q,mid,end],[.007*scale,.005*scale,.003*scale])
   if dead:continue
   n=5 if master else 4 if near else 3
   for j in range(n):
    t=.3+.62*j/max(1,n-1);c=q.lerp(end,t)+V((0,0,H*.12*math.sin(t*PI)));aa=a+(-1 if j%2 else 1)*.91
    l=R*(.33 if shape=='watercress' else .37)*(.65 if harv else 1)
    if shape=='watercress':
     leaf_at(c,aa,l*.76,l*.42,.21,'oval',False)
     if master:
      for side in [-1,1]:leaf_at(c+V((.018*math.cos(aa),.018*math.sin(aa),.008)),aa+side*.57,l*.42,l*.26,.17,'oval',False)
    else:leaf_at(c,aa,l,l*.66,.12,'oval',False)
   if flowering and k%2==0:flower(m,end,.019 if shape=='watercress' else .022,d,10 if shape=='watercress' else 13,'star')
 return m
root=scene.collection;collection=bpy.data.collections.new('OriginFall flora exterior source');root.children.link(collection)
records=[];export_objs=[];masters=[]
for i,(name,resource,shape,H,R,bark,tile) in enumerate(DATA):
 aid=f'PLT-{IDS[i]:06}';col=bpy.data.collections.new(aid+' '+name);collection.children.link(col)
 pos=(i%5*3,i//5*3,0)
 rec={'id':aid,'name':name,'resource_reference':resource,'archetype':shape,'source':'docs/ecology/botany/originfall_plants_trees_crops_ecology_master_catalog_001_PLT_000001_000293.md.gz','source_sha':'0fdc1e4257db5b5e72108b595c32b13d5cc95318','scope':'Representative common-name visual archetype, not calibrated species statistics; mature fruiting primary only. Seedling, fruitless and dead variants visual, not simulated.','lods':{},'states':{}}
 for lod in ['MASTER','R0','R1','R2']:
  obj=create(i,lod).obj(aid+'_'+lod,col,pos if lod=='MASTER' else (0,0,0));obj['asset_id']=aid;obj['tier']=lod;obj.data.calc_loop_triangles();rec['lods'][lod]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)}
  if lod=='MASTER':masters.append(obj)
  else:export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 for state in ['seedling','harvested','dead']:
  obj=create(i,'R1',state).obj(aid+'_'+state,col,(0,0,0));obj['asset_id']=aid;obj['state']=state;obj.data.calc_loop_triangles();rec['states'][state]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)};export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Wild_Herbs_Flora_005.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
g=out/'Wild_Herbs_Flora_005.glb';bpy.ops.export_scene.gltf(filepath=str(g),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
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
(out/'manifest.json').write_text(json.dumps({'pack':'Wild Herbs Flora 005','records':records,'blender':bpy.app.version_string,'notes':'Original exterior botanical architecture, two shared atlases; no gameplay or physical FPS measurement.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ['MASTER','R0','R1','R2']]) for r in records])
