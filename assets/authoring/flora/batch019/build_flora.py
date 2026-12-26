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
IDS=[193,194,195,196,197,198,199,200,201,202]
DATA=[
 ('Sequoia',None,'giant_sequoia',52.0,7.6,0,0),
 ('Redwood',None,'coast_redwood',65.0,5.4,1,1),
 ('Mangrove red',None,'red_mangrove',8.6,4.3,2,2),
 ('Mangrove black',None,'black_mangrove',8.0,3.9,3,3),
 ('Alder',None,'alder',12.2,4.6,4,4),
 ('Aspen',None,'aspen',17.5,3.7,5,5),
 ('Sycamore',None,'sycamore',19.0,7.0,6,6),
 ('Ginkgo',None,'ginkgo',13.0,4.8,7,7),
 ('Jacaranda',None,'jacaranda',10.4,6.0,8,8),
 ('Neem',None,'neem',14.8,6.4,9,9),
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
# Species-specific tree architecture: realistic common-name representatives.
def create(i,lod,state='mature'):
 name,resource,shape,H,R,bark,tile=DATA[i];m=Mesh(193019+i*1087);r=m.r
 master=lod=='MASTER';near=lod=='R0';mid=lod=='R1';far=lod=='R2'
 juv=state=='seedling';dead=state=='dead';harv=state=='harvested'
 if juv:H*=.095 if i<2 else .20;R*=.15 if i<2 else .24
 # Ten separate silhouettes, no simple recolor. Typical trunk taper, first branch
 # height, number of whorls and canopy form vary with source archetype.
 # Radial distribution, branch tips and canopy radius in metres.
 profiles=[
  (.17,.15,.88,1.0,.053,'sequoia'),  # massive buttressed, irregular conical crown
  (.36,.25,.96,.70,.029,'redwood'),  # slim tall spire, high conifer branches
  (.18,.32,.76,1.0,.040,'red_mangrove'), # short slender tree on stilt prop roots
  (.13,.37,.81,.96,.043,'black_mangrove'), # broad shallow root plate + pneumatophores
  (.12,.22,.94,.85,.028,'alder'), # wetland multistem form
  (.12,.34,.97,.69,.019,'aspen'), # straight pale bole, irregular upright crown
  (.12,.30,.83,1.12,.037,'sycamore'), # spreading plane-tree crown and patchy bark
  (.13,.23,.93,.84,.025,'ginkgo'), # coarse upward tiered spires, fan leaves
  (.13,.30,.82,1.14,.031,'jacaranda'), # wide and irregular lavender blossom roof
  (.13,.24,.90,.98,.032,'neem'), # rounded dense uneven pinnate-leaf crown
 ]
 root_top,base,crown,spread,tr,btype=profiles[i]
 tr*=H
 if juv:tr*=.6
 def node(z,a=0,rr=0):return V((rr*math.cos(a),rr*math.sin(a),z))
 def tube(ps,rs,sides=None,t=None):m.tube(ps,rs,14 if dead else (bark if t is None else t),sides or (11 if master else 8 if near else 5 if mid else 4))
 lean=(.009 if i in (0,1,5) else .04)*H
 a0=i*2.399+.41
 top=H*(.10 if harv else (.95 if i in (0,1,5,7) else crown))
 # Broad basal flares; red mangrove has elevated central axis, not a false dry-land trunk.
 start=H*.065 if i==2 and not harv else .006
 zs=[start,top*.14,top*.37,top*.68,top] if master or near else [start,top*.29,top*.62,top]
 zs=sorted(set(zs));ps=[node(z,a0,lean*(z/top)**1.25) for z in zs]
 if harv:
  ps=[node(.002),node(top*.60,a0,lean*.08),node(top,a0,lean*.10)]
  tube(ps,[tr*1.14,tr*.82,tr*.79],7 if mid else None)
  m.face([node(top+.003,TAU*k/10,tr*.70)+node(0,a0,lean*.10) for k in range(10)],15,0)
  return m
 rs=[tr*(1.12 if k==0 else .82*(1-(z/top))**.69+.052) for k,z in enumerate(zs)]
 tube(ps,rs)
 # Characteristic root morphology, exposed outdoor anatomy. No buried meshes.
 if i==2:
  n=14 if master else 7 if near else 4 if mid else 3
  for k in range(n):
   a=k*2.399+a0;z=H*(.14+.07*(k%3)/2);root=node(.01,a,R*(.47+.18*(k%3)));upper=node(z,a,lean*.20);bend=root.lerp(upper,.55)+node(H*.035,a,R*.13)
   tube([upper,bend,root] if master or near else [upper,root],[tr*.33,tr*.20,tr*.18] if master or near else [tr*.28,tr*.16],5 if master else 4 if near else 3)
 elif i==3:
  # Black mangrove pencil-like aerial roots above sediment surface, not prop roots.
  n=45 if master else 13 if near else 7 if mid else 5
  for k in range(n):
   a=k*2.399;root=node(.008,a,R*(.18+.60*((k%7)+1)/8));tip=root+node(H*(.019+.02*(k%3)/2),a,H*.008)
   tube([root,tip],[H*.009,H*.0045],5 if master else 3)
 elif i in (0,6):
  n=9 if master else 5 if near else 3 if mid or far else 0
  for k in range(n):
   a=k*TAU/n+a0;q=node(.018,a,tr*(2.15 if i==0 else 1.66));p=node(H*.075,a,tr*.62)
   tube([p,q],[tr*.42,tr*.13],4 if master or near else 3)
 # Crown architectures differ substantially; R0 and R1 branch lengths sampled
 # over the same deterministic envelopes, with upper and lower canopy retained.
 n=16 if master else 7 if near else 4 if mid else 3
 if i in (0,1):n=22 if master else 8 if near else 5 if mid else 4
 if i==3 and mid:n=3
 if dead:n=9 if master else 5 if near else 3
 for k in range(n):
  a=k*2.399+a0;t=k/max(1,n-1);z=H*(base+(crown-base)*t);p=node(z,a0,lean*(z/top)**1.25)
  # Distinct radii and branching angle transitions.
  if i==0:rad=R*(.92*(1-t)**.56+.10);rise=H*(.045+.025*t)
  elif i==1:rad=R*(.92*(1-t)**.7+.11);rise=H*(.015+.035*t)
  elif i==2:rad=R*(.84+.25*math.sin(PI*t));rise=H*(.12+.03*math.sin(k))
  elif i==3:rad=R*(.87+.26*math.sin(PI*t));rise=H*(.12+.02*t)
  elif i==4:rad=R*(.72+.36*math.sin(PI*t));rise=H*(.16+.03*(k%2))
  elif i==5:rad=R*(.70+.38*math.sin(PI*t));rise=H*(.15-.06*t)
  elif i==6:rad=R*(1.02+.10*math.sin(PI*t)-.32*t);rise=H*(.19+.04*math.sin(k))
  elif i==7:rad=R*(.94-.40*t);rise=H*(.24-.10*t)
  elif i==8:rad=R*(1.0+.11*math.sin(PI*t)-.26*t);rise=H*(.15+.06*math.sin(k))
  else:rad=R*(.71+.40*math.sin(PI*t));rise=H*(.15+.035*(k%3))
  tip=node(min(H*.985,z+rise),a,rad*spread);q=p.lerp(tip,.53)+node(-H*(.018 if i<2 else .032),a,R*.06)
  rr=tr*(.30-.18*t)
  tube([p,q,tip] if near or master else [p,tip], [rr,rr*.60,rr*.14] if near or master else [rr,rr*.19],5 if near or master else 3)
  if master and not dead:
   for j in range(2):
    b=a+(-1 if j%2 else 1)*.62;root=q.lerp(tip,.22+.36*j);end=root+node(H*.044,b,rad*.35)
    tube([root,root.lerp(end,.47),end],[rr*.35,rr*.20,rr*.055],6)
  if dead:continue
  # World-space cluster cards, multi-axis intersecting geometry, never a camera-facing quad.
  # Source master density intentionally > runtime. Fine foliage + vein patterns are procedural alpha.
  groups=5 if master else 3 if near or mid else 2
  cards=7 if master else 3 if near else 3 if mid else 3
  if i in (0,1):groups=5 if master else 3 if near else 1
  if i in (2,3,6) and mid:groups=2
  if i in (0,1) and far:cards=2
  for j in range(groups):
   f=.25+.75*j/max(1,groups-1) if groups>1 else .75
   c=(p if i in (0,1) else q).lerp(tip,f)
   # Tall conifers: dense short horizontal branch sprays, not flat palm-like crowns.
   # Sycamore/jacaranda/neem: overlapping broad domed masses; aspen/ginkgo more vertical.
   if i==0:W=max(rad*1.48,R*.55);HH=R*1.32
   elif i==1:W=max(rad*1.50,R*.53);HH=R*1.68
   elif i==2:W=R*.89;HH=R*.65
   elif i==3:W=R*.91;HH=R*.72
   elif i==4:W=R*.86;HH=R*.82
   elif i==5:W=R*.93;HH=R*1.34
   elif i==6:W=R*.91;HH=R*.75
   elif i==7:W=R*.76;HH=R*1.04
   elif i==8:W=R*1.02;HH=R*.72
   else:W=R*.91;HH=R*.97
   if far:W*=1.32;HH*=1.7 if i in (0,1) else 1.2
   if mid:W*=1.15;HH*=1.1
   for kk in range(cards):
    b=a+kk*TAU/cards+j*1.37
    # Mix near-horizontal, diagonal and more upright sprays in world space.
    # Canopy no longer looks like repeated upright texture strips.
    elevation=([.28,.56,.95][(kk+j+k)%3] if i in (0,1) else [.38,.70,.92][(kk+j+k)%3])
    u=V((math.cos(b),math.sin(b),r.uniform(-.12,.12))).normalized()
    v=V((-math.sin(b)*math.sqrt(1-elevation**2),math.cos(b)*math.sqrt(1-elevation**2),elevation)).normalized()
    roll=r.uniform(-.80,.80);u,v=u*math.cos(roll)+v*math.sin(roll),v*math.cos(roll)-u*math.sin(roll)
    m.card(c+u*W*.18,u,v,W*(.86+.27*r.random()),HH*(.82+.38*r.random()),tile if state=='mature' else i+10)
  # Central intermediate whorls keep the distant giant conifer crown continuous;
  # sparse branch sprays alone made runtime trees look abnormally bare.
  if i in (0,1) and not master:
   center=p+node(H*(.055 if i==0 else .047),a,R*.06)
   envelope=R*(1.10-.65*t)
   for j in range(2):
    b=a+j*PI*.50;u=V((math.cos(b),math.sin(b),.10));v=V((-.31*math.sin(b),.31*math.cos(b),.95))
    m.card(center,u,v,envelope*(1.72 if near else 1.95),R*(1.68 if i==0 else 2.12)*(1.20 if far else 1),tile if state=='mature' else i+10)
 return m

root=scene.collection;collection=bpy.data.collections.new('OriginFall flora exterior source');root.children.link(collection)
records=[];export_objs=[];masters=[]
for i,(name,resource,shape,H,R,bark,tile) in enumerate(DATA):
 aid=f'PLT-{IDS[i]:06}';col=bpy.data.collections.new(aid+' '+name);collection.children.link(col)
 pos=(i%5*80,i//5*80,0)
 rec={'id':aid,'name':name,'resource_reference':resource,'archetype':shape,'source':'docs/ecology/botany/originfall_plants_trees_crops_ecology_master_catalog_001_PLT_000001_000293.md.gz','source_sha':'0fdc1e4257db5b5e72108b595c32b13d5cc95318','scope':'Representative common-name visual archetype, not calibrated species statistics. Mature primary only. Juvenile, harvested and dead variants visual, not simulated. Sequoia and Redwood are distinct giant-sequoia-like and coast-redwood-like representatives; exact species not fixed. Mangrove aerial root morphology is included.','lods':{},'states':{}}
 for lod in ['MASTER','R0','R1','R2']:
  obj=create(i,lod).obj(aid+'_'+lod,col,pos if lod=='MASTER' else (0,0,0));obj['asset_id']=aid;obj['tier']=lod;obj.data.calc_loop_triangles();rec['lods'][lod]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)}
  if lod=='MASTER':masters.append(obj)
  else:export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 for state in ['seedling','harvested','dead']:
  obj=create(i,'R1',state).obj(aid+'_'+state,col,(0,0,0));obj['asset_id']=aid;obj['state']=state;obj.data.calc_loop_triangles();rec['states'][state]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)};export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Forest_Coastal_Ornamental_Flora_019.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
g=out/'Forest_Coastal_Ornamental_Flora_019.glb';bpy.ops.export_scene.gltf(filepath=str(g),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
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
  pt=base+V((0,0,master.dimensions.z*.49));cam.location=pt+V((span*.75,-span,span*.48));aim(cam,pt);cam.data.ortho_scale=max(.35,span*1.35)
  scene.render.resolution_x=420 if label in ['MASTER','R0'] else 256;scene.render.resolution_y=scene.render.resolution_x;scene.cycles.samples=10 if label in ['MASTER','R0'] else 9
  scene.render.filepath=str(out/f'{aid}_{label}.png');bpy.ops.render.render(write_still=True);ob.hide_render=True
  if ob!=master:ob.location=(0,0,0)
(out/'manifest.json').write_text(json.dumps({'pack':'Forest, Coastal and Ornamental Flora 019','records':records,'blender':bpy.app.version_string,'notes':'Original exterior botanical architecture, two shared atlases; no gameplay or physical FPS measurement.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ['MASTER','R0','R1','R2']]) for r in records])
