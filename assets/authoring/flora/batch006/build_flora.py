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
IDS=list(range(52,62))
DATA=[
 ('Fiddlehead fern','fiddlehead_fern','fern',.72,.39,0,0),
 ('Yarrow','yarrow','yarrow',.72,.30,1,1),
 ('Chamomile','chamomile','chamomile',.50,.27,2,2),
 ('Willow bark','willow_bark','willow',10.5,5.0,3,3),
 ('Peppermint leaf','peppermint_leaf','mint',.66,.31,4,4),
 ('Sage leaf','sage_leaf','sage',.48,.31,5,5),
 ('Thyme','thyme','thyme',.22,.27,6,6),
 ('Lavender','lavender','lavender',.69,.37,7,7),
 ('Rosemary','rosemary','rosemary',.74,.36,8,8),
 ('Plantain leaf','plantain_leaf','plantain',.49,.25,9,9),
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
 name,resource,shape,H,R,bark,tile=DATA[i];m=Mesh(74000+i*617);rng=m.r
 master=lod=='MASTER';near=lod=='R0';mid=lod=='R1';d=lod;seg=7 if master else 3 if near else 2
 scale=.29 if state=='seedling' else 1;H*=scale;R*=scale;flowering=state=='mature';dead=state=='dead';harv=state=='harvested';stemtile=14 if dead else 15
 def stem(ps,rs,wood=False):m.tube(ps,rs,14 if dead else 12 if wood else stemtile,6 if master else 4 if near else 3)
 def leafat(q,a,l,w,tilt=.15,kind='lance',masked=False):
  q=V(q);u=V((math.cos(a),math.sin(a),tilt));end=q+u*l
  if masked:m.card((q+end)/2,u,V((-math.sin(a),math.cos(a),.55)),l,w,i+20)
  else:blade(m,q,end,w,seg,i,kind,.11)
 if shape=='willow':
  # Representative willow river-margin mature crown with recurring pendulous branches.
  # Source common-name role is bark, no separate bark visual entity.
  r=.29*scale;root=V((0,0,0));tip=V((R*.10,0,H*.78));stem([root,V((0,0,H*.3)),V((R*.06,0,H*.52)),tip],[r*1.4,r,r*.71,r*.13],True)
  n=8 if master else 6 if near else 5
  for j in range(n):
   a=j*TAU/n+.23;u=V((math.cos(a),math.sin(a),0));c=V((0,0,H*(.48+.12*(j%3))))
   end=u*R*.73+V((0,0,H*(.72+.11*(j%2))));stem([c,c.lerp(end,.56)+V((0,0,H*.10)),end],[r*.51,r*.25,r*.06],True)
   if not dead:
    # continuous umbrella crown with angular top sprays connected to major branches.
    for k in range(5 if master else 3 if near else 2):
     aa=a+k*PI/3;point=end+V((R*.12*math.cos(aa),R*.12*math.sin(aa),H*.025))
     m.card(point,V((math.cos(aa),math.sin(aa),.10)),V((-.10,.20,1)),R*.66,H*.26,i if flowering else i+10)
   for k in range(4 if master else 2 if near else 1):
    q=end+u*(R*.12)+V((0,0,-H*.09*k));drop=H*(.27+.10*(k%2));p=q+u*(R*.08)+V((0,0,-drop))
    stem([end,q,p],[r*.07,r*.035,r*.008],True)
    if dead:continue
    for l in range(12 if master else 3 if near else 2):
     t=(l+.5)/(12 if master else 3 if near else 2);point=q.lerp(p,t)
     m.card(point,V((math.cos(a+l*.71),math.sin(a+l*.71),.25)),V((-.12,.20,1)),R*(.58 if not harv else .42),drop*.58,i if flowering else i+10)
  return m
 if shape=='fern':
  n=9 if master else 5 if near else 4
  for j in range(n):
   a=j*TAU/n+.2;u=V((math.cos(a),math.sin(a),0));q=V((0,0,.02));tip=u*R+V((0,0,H*.59));mid=q+u*R*.44+V((0,0,H*.88))
   stem([q,mid,tip],[.008*scale,.005*scale,.002*scale])
   if dead:continue
   count=12 if master else 6 if near else 3
   for k in range(1,count):
    t=k/count;pt=(1-t)**2*q+2*(1-t)*t*mid+t*t*tip;ll=R*.34*math.sin(t*PI)
    for side in [-1,1]:leafat(pt,a+side*1.09,ll,ll*.36,.08,'lance')
   if flowering and master:
    for k in range(5):
     t=k/4;q1=tip+V((.025*math.cos(t*PI),0,.025*math.sin(t*PI)));q2=tip+V((.025*math.cos((t+.25)*PI),0,.025*math.sin((t+.25)*PI)));stem([q1,q2],[.003,.0025])
 elif shape in ('yarrow','chamomile'):
  n=5 if master else 3 if near else 2
  for k in range(n):
   a=k*TAU/n;tip=V((R*.43*math.cos(a),R*.43*math.sin(a),H*(.75+.12*(k%3))))
   stem([V((0,0,0)),tip*.58+V((0,0,.025)),tip],[.008*scale,.005*scale,.003*scale])
   if dead:continue
   for j in range(4 if master else 3):
    q=tip*(.23+.14*j);aa=a+j*1.42
    leafat(q,aa,R*.54,R*.075 if shape=='chamomile' else R*.12,.14,'tooth')
    if master:
     for side in [-1,1]:leafat(q+V((R*.10*math.cos(aa),R*.10*math.sin(aa),.014)),aa+side*.62,R*.24,R*.05,.12,'lance')
   if flowering:
    if shape=='yarrow':
     for j in range(7 if master else 4 if near else 2):
      aa=j*TAU/7;flower(m,tip+V((.036*math.cos(aa),.036*math.sin(aa),.008)),.023,d,10,'star')
    else:
     flower(m,tip,.045,d,10,'ray');m.fruit(tip+V((0,0,.005)),.013,.013,.009,13,6)
 elif shape in ('mint','sage','thyme','lavender','rosemary'):
  n=(8 if master else 4 if near else 2) if shape in ('thyme','lavender','rosemary') else 4 if master else 3 if near else 2
  for k in range(n):
   a=k*TAU/n;u=V((math.cos(a),math.sin(a),0));spread=R*(.78 if shape in ('thyme','lavender') else .53);tip=u*spread+V((0,0,H*(.75+.10*(k%3))));q=V((0,0,.008))
   stem([q,tip*.53+V((0,0,.025)),tip],[.009*scale,.005*scale,.0025*scale],shape in ('thyme','lavender','rosemary'))
   if dead:continue
   count=(10 if master else 6 if near else 3) if shape=='rosemary' else (6 if master else 4 if near else 2)
   for j in range(count):
    t=.20+.60*j/max(1,count-1);c=q.lerp(tip,t);aa=a+j*1.67
    for side in [-1,1]:
     ll=R*(.35 if shape in ('mint','sage') else .19 if shape=='thyme' else .21 if shape=='lavender' else .32)*(.65 if harv else 1)
     ww=ll*(.66 if shape in ('mint','sage','thyme') else .22)
     leafat(c,aa+(PI if side<0 else 0),ll,ww,.22,'oval' if shape in ('sage','thyme') else 'tooth' if shape=='mint' else 'lance',shape=='mint')
   if flowering and shape in ('mint','sage','thyme','lavender','rosemary'):
    for j in range((11 if master else 6 if near else 4) if shape=='lavender' else (5 if master else 3 if near else 2)):
     if shape=='rosemary' and j>0:continue
     c=tip-V((0,0,H*(.026 if shape=='lavender' else .037 if shape in ('mint','sage') else .028)*j))
     r=.009 if shape=='thyme' else .017 if shape=='lavender' else .012 if shape=='mint' else .016 if shape=='sage' else .014
     for b in range(5 if master else 3 if near else 2):
      aa=b*TAU/(5 if master else 3 if near else 2)+j*.91;u=V((math.cos(aa),math.sin(aa),0));v=V((-math.sin(aa),math.cos(aa),0))
      m.face([c+u*r*.15,c+u*r+v*r*.25+V((0,0,r*.38)),c+u*r*1.25,c+u*r-v*r*.25+V((0,0,-r*.23))],11,0)
 elif shape=='plantain':
  for k in range(8 if master else 6 if near else 4):
   a=k*TAU/(8 if master else 6 if near else 4);q=V((0,0,.012));tip=V((R*.9*math.cos(a),R*.9*math.sin(a),H*.22))
   if dead:stem([q,tip*.65],[.003,.001]);continue
   blade(m,q,tip*(.65 if harv else 1),R*.35,seg,i,'oval',.15)
  if flowering:
   for k in range(3 if master else 2):
    a=k*2.2;c=V((R*.18*math.cos(a),R*.18*math.sin(a),H*(.85+.12*k)));stem([V((0,0,.01)),c],[.006,.003]);m.fruit(c,.012,.012,H*.11,12,6)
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
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Botanical_Herbs_Flora_006.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
g=out/'Botanical_Herbs_Flora_006.glb';bpy.ops.export_scene.gltf(filepath=str(g),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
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
(out/'manifest.json').write_text(json.dumps({'pack':'Botanical Herbs Flora 006','records':records,'blender':bpy.app.version_string,'notes':'Original exterior botanical architecture, two shared atlases; no gameplay or physical FPS measurement.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ['MASTER','R0','R1','R2']]) for r in records])
