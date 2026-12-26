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
IDS=list(range(72,82))
DATA=[
 ('Barley','barley','barley',.86,.22,0,0),
 ('Rye','rye','rye',1.17,.24,1,1),
 ('Oats','oats','oats',.91,.25,2,2),
 ('Rice','rice','rice',.78,.31,3,3),
 ('Millet','millet','millet',1.1,.27,4,4),
 ('Sorghum','sorghum','sorghum',1.8,.38,5,5),
 ('Maize','maize','maize',2.0,.54,6,6),
 ('Quinoa','quinoa','quinoa',1.22,.34,7,7),
 ('Buckwheat','buckwheat','buckwheat',.58,.31,8,8),
 ('Teff','teff','teff',.72,.23,9,9),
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
 # Original crop morphology: elongated cereal heads, branched panicles, thick cob-bearing stalks,
 # broadleaf seed crops, no modeled edible/safety statistics. Similar species preserve biological likeness.
 if shape in ('barley','rye','oats','rice','teff'):
  n=8 if master else 4 if near else 2
  for k in range(n):
   a=k*TAU/n;u=V((math.cos(a),math.sin(a),0));r=R*(.24+.10*(k%3));q=V((0,0,.008))
   tip=u*r+V((0,0,H*(.79+.08*(k%3))))
   if shape=='rice':tip=u*R*.65+V((0,0,H*(.76+.08*(k%3))))
   stem([q,tip*.45,tip],[.0055*scale,.0032*scale,.0022*scale])
   if dead:continue
   for j in range(4 if master else 3 if near else 2):
    c=q.lerp(tip,.22+.2*j);leafat(c,a+j*1.95,R*(.96 if shape=='rice' else .76),R*.078,.18,'lance')
   if not flowering:continue
   if shape in ('barley','rye'):
    h=H*(.19 if shape=='barley' else .22);nn=12 if master else 7 if near else 3;width=(.018 if shape=='barley' else .011)*scale;awn=(.13 if shape=='barley' else .045)*scale
    stem([tip,tip+V((0,0,h))],[.0027*scale,.001*scale])
    for z in range(nn):
     t=(z+.42)/nn;center=tip+V((0,0,h*t));wid=width*(.68+.32*math.sin(t*PI))
     for j in range(2 if master or near else 1):
      aa=a+j*PI+z*.17;side=V((math.cos(aa),math.sin(aa),0));perp=V((-math.sin(aa),math.cos(aa),0));c=center+side*wid*.4
      m.face([c-perp*wid*.57,c+side*wid+V((0,0,h*.09)),c+perp*wid*.57,c-side*wid*.53-V((0,0,h*.055))],13,0)
      top=c+V((0,0,h*.05));end=top+side*awn*.27+V((0,0,awn));m.face([top-perp*.0014*scale,end,top+perp*.0014*scale],13,0)
   else:
    # Loose oat/teff or arched rice panicle branches with individual seed droop.
    height=H*(.25 if shape=='oats' else .21)
    end=tip+V((0,0,height)) if shape!='rice' else tip+u*R*.30+V((0,0,height*.55))
    stem([tip,tip.lerp(end,.5)+V((0,0,height*.10)),end],[.0029*scale,.0018*scale,.0009*scale])
    count=7 if master else 4 if near else 2
    for j in range(count):
     t=(j+.4)/count;c=tip.lerp(end,t);aa=a+j*2.1;v=V((math.cos(aa),math.sin(aa),0))
     length=R*(.41 if shape=='oats' else .35 if shape=='rice' else .31)*(.9-.25*t)
     branch=c+v*length+V((0,0,height*(.17 if shape!='rice' else -.22)))
     stem([c,branch],[.0017*scale,.00065*scale])
     for z in range(3 if master else 2 if near else 1):
      pos=branch+v*length*.17*z-V((0,0,height*.045*z));rr=(.014 if shape=='oats' else .010 if shape=='rice' else .0055)*scale
      vv=V((-math.sin(aa),math.cos(aa),0));m.face([pos-vv*rr*.5,pos+V((0,0,rr*.9)),pos+vv*rr*.5,pos-V((0,0,rr*1.3))],13,0)
  return m
 if shape in ('millet','sorghum'):
  n=4 if master else 2 if near else 1
  for k in range(n):
   a=k*TAU/n;u=V((math.cos(a),math.sin(a),0));q=V((0,0,.015));tip=u*R*.28+V((0,0,H*(.77+.075*(k%3))))
   stem([q,tip*.46,tip],[.012*scale,.008*scale,.004*scale])
   if dead:continue
   for j in range(5 if master else 4 if near else 3):
    c=q.lerp(tip,.23+.62*j/max(1,(4 if master else 3 if near else 2)));leafat(c,a+j*1.9,R*(.86 if shape=='millet' else 1.03),R*.17,.18,'lance')
   if flowering:
    h=H*(.19 if shape=='millet' else .15);r=R*(.13 if shape=='millet' else .22)
    if shape=='millet':
     m.fruit(tip+V((0,0,h*.44)),r,r,h*.62,13,12 if master else 7 if near else 5)
     if master or near:
      for j in range(65 if master else 18):
       aa=j*2.39;t=(j+.4)/(65 if master else 18);c=tip+V((r*.84*math.cos(aa),r*.84*math.sin(aa),h*t));v=V((math.cos(aa),math.sin(aa),0));vv=V((-math.sin(aa),math.cos(aa),0));m.face([c-vv*.006,c+v*.008+V((0,0,.014)),c+vv*.006,c-V((0,0,.006))],10 if j%4==0 else 13,0)
    else:
     # Sorghum large branched rounded seed cluster, not finger millet spike.
     stem([tip,tip+V((0,0,h))],[.0035*scale,.0014*scale])
     for j in range(22 if master else 9 if near else 4):
      t=(j+.5)/(22 if master else 9 if near else 4);aa=j*2.39;radius=r*math.sin(t*PI)**.65;c=tip+V((radius*math.cos(aa),radius*math.sin(aa),h*t));center=tip+V((0,0,h*t));stem([center,c],[.0018*scale,.0012*scale]);m.fruit(c,r*.36,r*.33,h*.11,10,6 if master else 4)
  return m
 if shape=='maize':
  tip=V((R*.08,0,H*.91));q=V((0,0,.006));stem([q,tip*.46,tip],[.023*scale,.014*scale,.005*scale])
  if dead:return m
  for j in range(12 if master else 8 if near else 5):
   t=.18+.69*j/max(1,(11 if master else 7 if near else 4));c=q.lerp(tip,t);aa=j*2.41;ll=R*(1.38-.18*t)
   # Wide leaves, alternating long curved blade and textured leaf plane.
   leafat(c,aa,ll,ll*.31,.17 if j%2 else -.12,'lance',masked=(j%4==1))
  if flowering:
   for j in range(2 if master else 1):
    c=tip*(.50+j*.10)+V((.095*(-1 if j else 1),.035,0));m.fruit(c+V((0,0,.12*scale)),.060*scale,.055*scale,.15*scale,13,10 if master else 7)
    blade(m,c,c+V((.063,0,.26))*scale,.10*scale,seg,6,'lance',.10)
    blade(m,c,c+V((-.045,0,.24))*scale,.088*scale,seg,6,'lance',.09)
   for j in range(14 if master else 8 if near else 4):
    aa=j*TAU/(14 if master else 8 if near else 4);v=V((math.cos(aa),math.sin(aa),0));c=tip+V((0,0,H*.045));end=c+v*R*.25+V((0,0,H*.07))
    stem([tip,c,end],[.0039*scale,.0026*scale,.0017*scale])
    m.face([end-V((.004,0,0)),end+V((0,0,.022)),end+V((.004,0,0))],13,0)
  return m
 if shape in ('quinoa','buckwheat'):
  n=4 if master else 3 if near else 2
  for k in range(n):
   a=k*TAU/n;u=V((math.cos(a),math.sin(a),0));q=V((0,0,.01));tip=u*R*(.56 if shape=='buckwheat' else .23)+V((0,0,H*(.82+.07*(k%3))))
   stem([q,tip*.47,tip],[.012*scale,.007*scale,.003*scale])
   if dead:continue
   for j in range(5 if master else 3 if near else 2):
    t=.17+.63*j/max(1,(4 if master else 2 if near else 1));c=q.lerp(tip,t);aa=a+j*2.0;ll=R*.43
    leafat(c,aa,ll,ll*(.78 if shape=='buckwheat' else .66),.22,'arrow' if shape=='buckwheat' else 'tooth',masked=(shape=='buckwheat' and j%2==0))
   if flowering:
    if shape=='quinoa':
     h=H*.20;rr=R*.11
     for j in range(16 if master else 6 if near else 3):
      t=(j+.45)/(16 if master else 6 if near else 3);aa=j*2.1;v=V((math.cos(aa),math.sin(aa),0));c=tip+v*rr*(1-t)+V((0,0,h*t));center=tip+V((0,0,h*t));stem([center,c],[.0019*scale,.0012*scale]);m.fruit(c,rr*.48,rr*.46,h*.12,10 if j%3 else 13,6 if master else 4)
    else:
     for j in range(7 if master else 4 if near else 2):
      aa=j*TAU/7;flower(m,tip+V((.045*math.cos(aa),.045*math.sin(aa),.006)),.018*scale,d,11,'star')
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
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Cereal_Field_Flora_008.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
g=out/'Cereal_Field_Flora_008.glb';bpy.ops.export_scene.gltf(filepath=str(g),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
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
(out/'manifest.json').write_text(json.dumps({'pack':'Cereal Field Flora 008','records':records,'blender':bpy.app.version_string,'notes':'Original exterior botanical architecture, two shared atlases; no gameplay or physical FPS measurement.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ['MASTER','R0','R1','R2']]) for r in records])
