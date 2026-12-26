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
MATS=[material('OriginFall Crop Opaque',tex/'crop_atlas.jpg',False)]
# Dimensions representative, source profile common-name archetype, not scientific calibrated stats.
IDS=[149,150,151,152,153,154,156,164,169,173]
DATA=[
 ('Spelt',None,'spelt',1.12,.22,0,0),
 ('Pearl millet',None,'pearl_millet',1.72,.44,1,1),
 ('Finger millet',None,'finger_millet',.95,.35,2,2),
 ('Black gram',None,'black_gram',.53,.34,3,3),
 ('Lupin',None,'lupin',.98,.40,4,4),
 ('Adzuki bean',None,'adzuki',.65,.38,5,5),
 ('Winged bean',None,'winged_bean',1.84,.43,6,6),
 ('Zucchini',None,'zucchini',.62,.66,7,7),
 ('Strawberry cultivated',None,'cultivated_strawberry',.34,.35,8,8),
 ('Kiwi fruit',None,'kiwi',2.45,.94,9,9),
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
  x,y,X,Y=uvrect(tile,8 if kind else 4,4 if kind else 5)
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
  me.from_pydata(verts,[],[tuple(remap[v] for v in f) for f in self.faces]);me.update();me.materials.append(MATS[0])
  uv=me.uv_layers.new(name='AtlasUV')
  for f,m,c in zip(me.polygons,self.mat,self.uv):
   f.material_index=m;f.use_smooth=(m==0)
   for idx,uvc in zip(f.loop_indices,c):uv.data[idx].uv=uvc
  ob=bpy.data.objects.new(name,me);col.objects.link(ob);ob.location=loc;return ob
def blade(m,root,tip,width,segments,tile,shape='lance',curv=.10):
 root,tip=V(root),V(tip);D=tip-root;lat=D.cross(V((0,0,1)))
 if lat.length<.001:lat=V((1,0,0))
 lat.normalize();norm=lat.cross(D).normalized();L=D.length
 if segments==1:
  c=root+D*.45+V((0,0,L*curv));m.face([root,c-lat*width*.50,tip,c],tile,0,[(.5,0),(0,.45),(.5,1),(.5,.45)]);m.face([root,c,tip,c+lat*width*.50],tile,0,[(.5,0),(.5,.45),(.5,1),(1,.45)]);return
 rows=[]
 for j in range(segments+1):
  t=j/segments;w=max(.001,width*math.sin(PI*t)**(.57 if shape in ('oval','ruffled','lobed') else .89))
  if shape=='ruffled':w*=.88+.12*math.cos(j*2.4)
  elif shape=='lobed':w*=.68+.32*abs(math.sin(PI*t*4.5))
  c=root+D*t+V((0,0,L*curv*math.sin(PI*t)));edge=norm*w*.115
  rows.append((c-lat*w*.5+edge,c,c+lat*w*.5+edge))
 for j in range(segments):
  a,b=rows[j],rows[j+1];t=j/segments;T=(j+1)/segments
  m.face([a[0],b[0],b[1],a[1]],tile,0,[(0,t),(0,T),(.5,T),(.5,t)])
  m.face([a[1],b[1],b[2],a[2]],tile,0,[(.5,t),(.5,T),(1,T),(1,t)])
def create(i,lod,state='mature'):
 name,_,shape,H,R,_,_=DATA[i];m=Mesh(149367+i*2131);rng=m.r
 master=lod=='MASTER';near=lod=='R0';mid=lod=='R1';far=lod=='R2'
 juvenile=state=='seedling';vegetative=state=='vegetative';flower=state=='flowering';harvest=state=='harvested';dead=state=='dead';stress=state=='stressed'
 mature=state=='mature';stunted=juvenile or vegetative
 H*=.25 if juvenile else .68 if vegetative else .88 if flower else 1
 R*=.40 if juvenile else .78 if vegetative else .92 if flower else 1
 tile=15 if dead or stress else i
 def node(z,a=0,r=0):return V((r*math.cos(a),r*math.sin(a),z))
 def tube(ps,rs,t=None,sides=None):m.tube(ps,rs,tile if t is None else t,sides or (7 if master else 5 if near else 4 if mid else 3))
 def leaf(a,b,w,kind='lance',t=None):blade(m,a,b,w,7 if master else (5 if i in (7,8,9) else 3) if near else 1,tile if t is None else t,kind,.11)
 def blossom(c,a,rad,t=13,n=5):
  for j in range(n):
   b=a+j*TAU/n;end=c+node(rad*.12,b,rad);blade(m,c,end,rad*.75,2 if master else 1,t,'oval',.02)
 def pod(start,end,w,t,wing=False):
  D=end-start;c=start.lerp(end,.47)
  tube([start,c,end],[w*.35,w,w*.23],t,7 if master else 5 if near else 3)
  if wing:
   u=D.cross(V((0,0,1)))
   if u.length<.01:u=V((1,0,0))
   u.normalize();v=D.normalized().cross(u)
   for j in range(4):
    z=(u*math.cos(j*PI/2)+v*math.sin(j*PI/2))*w*1.8;m.face([start,c+z,c],t,0);m.face([c+z,end,c],t,0)
 if i<=2:
  n=6 if master else 3 if near else 2 if mid else 1
  if juvenile:n=2
  for k in range(n):
   a=k*2.399;h=H*(.81+.13*(k%3));base=node(.004,a,R*.09);end=node(h*.80,a,R*.34)
   if harvest:end=node(H*.085,a,R*.12)
   rad=H*(.009 if i==1 else .004)
   tube([base,base.lerp(end,.56),end],[rad,rad*.85,rad*.42],tile,4 if master or near else 3)
   if dead or harvest:continue
   for j in range(5 if master else 3 if near else 2):
    b=a+j*2.399;q=base.lerp(end,.19+.68*j/(4 if master else 2));tip=q+node(H*(.15 if stress else .17),b,R*(.64 if i==1 else .56));leaf(q,tip,R*(.28 if i==1 else .14))
   if stunted:continue
   grain=13 if flower else 10 if i==0 else 11
   if i==0:
    # Lax, elongated spelt spike; paired glumes plus slender awns.
    L=H*.20;c=end+node(L*.45);r=R*.11
    tube([end,c,end+node(L)],[r*.30,r*.54,r*.20],grain,5 if near or master else 3)
    for j in range(12 if master else 6 if near else 4 if mid else 3):
     z=end+node(L*(.10+.78*j/(11 if master else 5 if near else 3 if mid else 2)))
     b=a+j*PI;q=z+node(L*.10,b,r*1.5);m.face([z-node(0,b+PI/2,r*.42),q,z+node(L*.074)],grain,0);m.face([z+node(0,b+PI/2,r*.42),q,z+node(L*.074)],grain,0)
     if near or master:m.face([q,q+node(L*.17,b,r*.50),q+node(L*.015)],grain,0)
   elif i==1:
    # Thick cylindrical bristled pearl millet panicle.
    L=H*.17;rr=R*.15;top=end+node(L)
    tube([end,end+node(L*.16),end+node(L*.78),top],[rr*.64,rr,rr*.90,rr*.40],grain,10 if master else 7 if near else 4)
    if master or near:
     for j in range(38 if master else 10):
      b=j*2.399;q=end+node(L*(.12+.72*j/(37 if master else 9)),b,rr);m.face([q,q+node(L*.032,b,rr*.2),q+node(L*.021,b+.4,rr*.05)],grain,0)
   else:
    # Five radial digits each a seed-bearing spike, not a monolithic cylinder.
    for j in range(7 if master else 5 if near else 4 if mid else 3):
     b=a+j*TAU/(7 if master else 5 if near else 4 if mid else 3);p=end+node(H*.09,b,R*.24);q=end+node(H*.16,b,R*.47)
     tube([end,p,q],[R*.026,R*.028,R*.012],grain,5 if master else 4 if near else 3)
  return m
 if i in (3,4,5,6):
  # Legumes: individually folded leaflets, flowers/racemes and anatomical pods.
  n=4 if master else 3 if near else 2 if mid else 1
  if i==4 and near:n=3
  if i==3 and not juvenile:n=3 if master or near else 1
  if i==5 and not juvenile:n=4 if master else 3 if near else 2
  if i==6:n=2 if master or near else 1
  if juvenile:n=2 if near or master else 1
  for k in range(n):
   a=k*2.399;h=H*((.84 if i==5 else .76)+.15*k/max(1,n-1));base=node(.005,a,R*.08);tip=node(h,a,R*(.18 if i==3 else .38 if i==5 else .32 if i!=6 else .13));bend=base.lerp(tip,.56)+node(0,a+.7,R*.15)
   if harvest:tip=node(H*.095,a,R*.12);bend=base.lerp(tip,.5)
   tube([base,bend,tip],[H*.018,H*.012,H*.0045],tile,5 if master else 4 if near else 3)
   if dead or harvest:continue
   sets=7 if master else (5 if i==6 else 3) if near else 2
   if i==4:sets=5 if master else 2 if near else 1
   for j in range(sets):
    f=.23+.59*j/max(1,sets-1);q=base.lerp(bend,f*2) if f<.50 else bend.lerp(tip,(f-.50)*2);b=a+j*2.399;pet=q+node(.025*H,b,R*.13)
    leaflets=7 if i==4 and master else 5 if i==4 else 3
    for z in range(leaflets):
     aa=b+(z-(leaflets-1)/2)*(TAU/leaflets if i==4 else .85);L=R*(.40 if i==4 else .45);p=pet+node(.035*H,aa,L)
     leaf(pet,p,R*(.105 if i==4 else .22),'oval')
   if stunted:continue
   if flower or i==4:
    for j in range(8 if master else 4 if near else 3 if mid else 2):
     b=a+j*2.399;c=tip+node(H*.05*j/(7 if master else 3),b,R*.11);blossom(c,b,R*.10,16 if i==4 else 17,4 if master or near else 3)
   if mature:
    for j in range(6 if master else 3 if near else 1):
     b=a+j*2.399;c=tip+node(-H*(.17+.12*j/max(1,5 if master else 2)),b,R*.10);q=c+node(-H*(.10 if i==3 else .20 if i==5 else .12),b,R*(.22 if i==3 else .09))
     pod(c,q,R*(.05 if i!=6 else .07),12 if i==3 else 11 if i in (4,5) else 13,i==6)
  return m
 if i in (7,8):
  # Bush zucchini with heavy elongated fruit, strawberry low trifoliate crown.
  n=13 if master else 7 if near else 4 if mid else 3
  if harvest:n=8 if master else 5 if near else 4 if mid else 3
  if juvenile:n=3
  for k in range(n):
   a=k*2.399;root=node(.014,a,R*.07);p=node(H*(.52+.30*(k%4)/3),a,R*.52)
   if dead:p=node(H*.08,a,R*.22)
   tube([root,p],[R*.026,R*.016],tile,4 if master or near else 3)
   if dead:continue
   if i==7:leaf(p,p+node(-H*.07,a,R*.43),R*.55,'lobed')
   else:
    for z in range(3):
     b=a+(z-1)*1.02;leaf(p,p+node(H*.05,b,R*.35),R*.26,'ruffled')
  if flower:
   for j in range(4 if master else 2 if near else 1):
    a=j*2.399;c=node(H*.31,a,R*.49);blossom(c,a,R*.17,18 if i==7 else 17,5)
  if mature:
   for j in range(4 if master else 2 if near else 1):
    a=j*2.399;c=node(H*.11 if i==7 else H*.25,a,R*(.42 if i==7 else .50))
    if i==7:
     q=c+node(.025,a,R*.42);tube([c,c.lerp(q,.23),c.lerp(q,.80),q],[R*.08,R*.13,R*.115,R*.07],19,10 if master else 7 if near else 5 if mid else 4)
    else:m.fruit(c,R*.10,R*.10,R*.12,14,9 if master else 6 if near else 4)
  return m
 # Kiwi: same plant as a woody climbing vine, no trellis model.
 n=5 if master else 3 if near else 2 if mid else 1
 for k in range(n):
  a=k*2.399;q=node(.012,a,R*.07);p=node(H*.88,a,R*.34);b=q.lerp(p,.45)+node(0,a+.8,R*.30)
  tube([q,b,p],[R*.032,R*.020,R*.012],15,6 if master else 4 if near else 3)
  if dead:continue
  for j in range(10 if master else 4 if near else 3):
   f=.24+.69*j/max(1,9 if master else 3 if near else 2);u=q.lerp(b,f*2) if f<.50 else b.lerp(p,(f-.50)*2);aa=a+j*2.399;v=u+node(H*.035,aa,R*.44)
   leaf(u,v,R*.39,'oval')
   if mature and j%2==0:
    c=u+node(-H*.045,aa,R*.22);m.fruit(c,R*.055,R*.050,R*.072,15,8 if master else 5 if near else 4)
   if flower and j%2==0:blossom(u+node(.01,aa,R*.20),aa,R*.09,17,5)
 return m
root=scene.collection;collection=bpy.data.collections.new('OriginFall flora exterior source');root.children.link(collection)
records=[];export_objs=[];masters=[]
for i,(name,resource,shape,H,R,bark,tile) in enumerate(DATA):
 aid=f'CRP-{IDS[i]:06}';col=bpy.data.collections.new(aid+' '+name);collection.children.link(col)
 pos=(i%5*16,i//5*16,0)
 rec={'id':aid,'name':name,'resource_reference':resource,'archetype':shape,'source':'docs/ecology/botany/originfall_plants_trees_crops_ecology_master_catalog_001_PLT_000001_000293.md.gz','source_sha':'5ce6a5efd6f919767334951fd34a3380197a7be4','scope':'Representative common-name visual archetype, not calibrated species statistics. Mature primary only. Distinct standing crop archetype with separate seedling, vegetative, flowering, stressed, harvested, dead exterior states; species/common-name cultivar art is illustrative, source resource IDs pending. Not simulation.','lods':{},'states':{}}
 for lod in ['MASTER','R0','R1','R2']:
  obj=create(i,lod).obj(aid+'_'+lod,col,pos if lod=='MASTER' else (0,0,0));obj['asset_id']=aid;obj['tier']=lod;obj.data.calc_loop_triangles();rec['lods'][lod]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)}
  if lod=='MASTER':masters.append(obj)
  else:export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 for state in ['seedling','vegetative','flowering','stressed','harvested','dead']:
  obj=create(i,'R1',state).obj(aid+'_'+state,col,(0,0,0));obj['asset_id']=aid;obj['state']=state;obj.data.calc_loop_triangles();rec['states'][state]={'triangles':len(obj.data.loop_triangles),'vertices':len(obj.data.vertices)};export_objs.append(obj);obj.hide_set(True);obj.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Crop_Field_Orchard_001.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
g=out/'Crop_Field_Orchard_001.glb';bpy.ops.export_scene.gltf(filepath=str(g),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
for o in export_objs:o.select_set(False);o.hide_set(True);o.hide_render=True
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.54,.66,.78,1);world.node_tree.nodes['Background'].inputs[1].default_value=.85
def aim(o,p):o.rotation_euler=(V(p)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=2;sun.rotation_euler=(.45,-.5,-.65)
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
scene.render.engine='CYCLES';scene.cycles.samples=10;scene.cycles.use_denoising=False;scene.render.resolution_x=420;scene.render.resolution_y=420;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True;scene.view_settings.view_transform='AgX'
for i,master in enumerate(masters):
 aid=f'CRP-{IDS[i]:06}';base=master.location;span=max(master.dimensions)
 for q in masters:q.hide_render=True
 for label in ['MASTER']:
  ob=bpy.data.objects[aid+'_'+label];ob.location=base;ob.hide_set(False);ob.hide_render=False
  pt=base+V((0,0,master.dimensions.z*.49));cam.location=pt+V((span*.75,-span,span*(.90 if IDS[i] in (164,169) else .48)));aim(cam,pt);cam.data.ortho_scale=max(.35,span*1.35)
  scene.render.resolution_x=420 if label in ['MASTER','R0'] else 256;scene.render.resolution_y=scene.render.resolution_x;scene.cycles.samples=10 if label in ['MASTER','R0'] else 9
  scene.render.filepath=str(out/f'{aid}_{label}.png');bpy.ops.render.render(write_still=True);ob.hide_render=True
  if ob!=master:ob.location=(0,0,0)
(out/'manifest.json').write_text(json.dumps({'pack':'Crop Field and Orchard 001','records':records,'blender':bpy.app.version_string,'notes':'Original exterior botanical architecture, one shared opaque atlas; no gameplay or physical FPS measurement.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ['MASTER','R0','R1','R2']]) for r in records])
