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
IDS=list([157, 158, 159, 161, 162, 163, 165, 166, 168, 169])
DATA=[
 ('Fir','fir_log','fir',12.6,2.7,13,0),
 ('Cedar','cedar_log','cedar',10.5,3.6,11,1),
 ('Larch','larch_log','larch',11.2,2.85,13,2),
 ('Teak','teak_log','teak',8.2,3.15,13,3),
 ('Mahogany','mahogany_log','mahogany',10.0,4.0,13,4),
 ('Bamboo','bamboo_culm','bamboo',5.2,1.20,15,5),
 ('Rubber tree','rubber_latex','rubber',8.4,2.7,10,6),
 ('Cork oak','cork_bark','cork_oak',7.4,3.5,11,7),
 ('Rattan palm','rattan_cane','rattan',2.8,1.20,15,8),
 ('Ebony','ebony_log','ebony',8.9,2.5,13,9),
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



 def node(z,a=0,r=0):return V((r*math.cos(a),r*math.sin(a),z))
 def leaf(q,a,l,w,up=.14,form='oval'):
  q=V(q);tip=q+V((math.cos(a),math.sin(a),up))*l
  broadleaf(m,q,tip,w,8 if master else 3 if near else 2,14 if dead else i,form,.11)
 if shape=='bamboo':
  # Thick culm grove, segmented nodes and feathered foliage at differing heights.
  n=7 if master else 3 if near else 3
  for k in range(n):
   a=k*2.399;q=node(.01,a,R*.42);top=node(H*(.86+.09*(k%3)),a,R*.55)
   if harv:top=q+V((0,0,H*.09))
   r=H*.013;steps=10 if master else 5 if near else 3;ps=[q.lerp(top,j/steps) for j in range(steps+1)]
   stem(ps,[r*(1-.48*j/steps) for j in range(steps+1)])
   if master or near:
    for p in ps[1:-1]:m.tube([p-V((0,0,.015)),p+V((0,0,.015))],[r*.96,r*.96],15,5 if master else 4)
   if dead or harv:continue
   for j in range(6 if master else 3 if near else 2):
    p=q.lerp(top,.40+.55*j/max(1,(6 if master else 3 if near else 2)-1));aa=a+j*2.4;v=V((math.cos(aa),math.sin(aa),.16));end=p+v*R*.53
    stem([p,end],[r*.22,r*.06])
    for l in range(7 if master else 4 if near else 3):leaf(end,aa+l*TAU/(7 if master else 4 if near else 3),R*.70,R*.13,.05,'lance')
  return m
 if shape=='rattan':
  # Climbing palm vines with a crooked, slender support arch, leaves pinnate;
  # support visual not a duplicate separate host species.
  paths=[]
  for k in range(3 if master else 2):
   a=k*2.399;ps=[node(.01,a,R*.16),node(H*.28,a+.9,R*.35),node(H*.55,a+1.4,R*.43),node(H*.85,a+2.2,R*.60)]
   stem(ps,[H*.016,H*.012,H*.008,H*.004])
   if dead:continue
   if harv:continue
   for j in range(6 if master else 3 if near else 2):
    p=ps[-3].lerp(ps[-1],.14+.75*j/max(1,(6 if master else 3 if near else 2)-1));aa=a+j*2.399;u=V((math.cos(aa),math.sin(aa),.12));q=p+u*R*.68
    stem([p,q],[H*.0025,H*.0014])
    for k2 in range(10 if master else 5 if near else 4):
     c=p.lerp(q,.18+.73*k2/max(1,(10 if master else 5 if near else 4)-1))
     leaf(c,aa+.83,R*.36,R*.10,.05,'lance')
     if master or near:leaf(c,aa-.83,R*.33,R*.093,-.07,'lance')
  return m
 def branch(ps,rs):m.tube(ps,rs,14 if dead else bark,7 if master else 5 if near else 3)
 needle=shape in ('fir','cedar','larch')
 radius=H*(.042 if shape=='cork_oak' else .031 if shape=='mahogany' else .026 if shape in ('teak','rubber') else .023)
 trunk=[node(.01),node(H*.31,.7,R*.035),node(H*.62,1.2,R*.035),node(H*.95,.4,R*.02)]
 if shape=='cork_oak':trunk=[node(.01),node(H*.26,.85,R*.075),node(H*.48,1.6,R*.10),node(H*.77,.5,R*.14)]
 branch(trunk,[radius,radius*.73,radius*.42,radius*.06])
 if shape=='mahogany':
  for k in range(4 if master else 2 if near else 0):
   a=k*TAU/4;branch([node(.03,a,R*.24),node(H*.14,a,R*.12),node(H*.23,a,R*.02)],[radius*.52,radius*.42,radius*.20])
 n={'fir':8,'cedar':7,'larch':7,'teak':6,'mahogany':7,'rubber':6,'cork_oak':7,'ebony':7}[shape]
 if mid:n=max(3,n-4 if needle else n-3)
 for k in range(n):
  a=k*2.399+i*.43;t=k/max(1,n-1)
  if shape=='fir':z=.13+.70*t;ze=min(.99,z+.10);reach=R*(1.0-.81*t);rr=max(R*.23,reach*1.10)
  elif shape=='cedar':z=.29+.53*t;ze=min(.99,z+.08);reach=R*(1.02-.45*t);rr=R*.95
  elif shape=='larch':z=.23+.60*t;ze=min(.99,z+.13);reach=R*(.94-.61*t);rr=max(R*.25,reach*1.11)
  elif shape=='teak':z=.33+.40*t;ze=.77+.15*(k%3)/2;reach=R*(.99-.23*t);rr=R*.93
  elif shape=='mahogany':z=.44+.27*t;ze=.84+.10*(k%2);reach=R*(.99-.19*(k%2));rr=R*.98
  elif shape=='rubber':z=.29+.42*t;ze=min(.99,z+.20);reach=R*(.94-.15*t);rr=R*.80
  elif shape=='cork_oak':z=.24+.31*t;ze=.77+.09*(k%3)/2;reach=R*(1.05-.15*(k%2));rr=R*.90
  else:z=.39+.45*t;ze=min(.99,z+.14);reach=R*(.85-.22*t);rr=R*.95
  start=node(H*z,a,R*.035);mp=node(H*(z+(ze-z)*.40),a,reach*.50);tip=node(H*ze,a,reach)
  if mid:branch([start,tip],[radius*.32,radius*.04])
  else:branch([start,mp,tip],[radius*.34,radius*.20,radius*.05])
  if dead:continue
  g=5 if master else 3 if near and n<=6 else 2
  for j in range(g):
   p=mp.lerp(tip,.10+.81*j/max(1,g-1));aa=a+(-1 if j%2 else 1)*(.57+.09*j)
   end=p+V((math.cos(aa),math.sin(aa),.09))*rr*.17
   if master:branch([p,end],[radius*.08,radius*.025])
   count=8 if master else 5 if near else 3
   for k2 in range(count):
    yaw=aa+k2*TAU/count+rng.uniform(-.22,.21);u=V((math.cos(yaw),math.sin(yaw),-.06 if needle else rng.uniform(-.16,.23)));tilt=.23+.57*(k2%3)/2
    v=V((-math.sin(yaw)*math.cos(tilt),math.cos(yaw)*math.cos(tilt),math.sin(tilt)))
    m.card(end+u*rr*.12+V((0,0,rr*.05*(k2%3-1))),u,v,rr,rr*(.73 if needle else .90),i if flowering else i+10)
 if needle and not dead:
  tiers=4 if master else 3 if near else 2
  for j in range(tiers):
   t=j/max(1,tiers-1);z=H*(.25+.62*t if shape!='cedar' else .40+.47*t);r=R*(1.1-(.80 if shape=='fir' else .65 if shape=='larch' else .40)*t)
   for k in range(4 if master else 3 if near else 2):
    a=k*TAU/(4 if master else 3 if near else 2)+j*.78;u=V((math.cos(a),math.sin(a),-.12));v=V((-math.sin(a)*.42,math.cos(a)*.42,.89));m.card(node(z,a,r*.38),u,v,r*1.1,r*.83,i if flowering else i+10)
 if needle and not dead:
  levels=6 if master else 4 if near else 3
  for j in range(levels):
   t=j/max(1,levels-1)
   z=H*(.25+.65*t if shape=='fir' else .43+.49*t if shape=='cedar' else .32+.58*t)
   r=R*(1.04-(.79 if shape=='fir' else .48 if shape=='cedar' else .65)*t)
   for k in range(5 if master else 4 if near else 3):
    a=k*TAU/(5 if master else 4 if near else 3)+j*.73;u=V((math.cos(a),math.sin(a),-.03 if shape=='cedar' else .10));v=V((-math.sin(a)*.52,math.cos(a)*.52,.85))
    m.card(node(z,a,r*.17),u,v,r*1.12,r*(.74 if shape=='cedar' else 1.03),i if flowering else i+10)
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
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Timber_Palm_Flora_016.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
g=out/'Timber_Palm_Flora_016.glb';bpy.ops.export_scene.gltf(filepath=str(g),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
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
(out/'manifest.json').write_text(json.dumps({'pack':'Timber and Palm Flora 016','records':records,'blender':bpy.app.version_string,'notes':'Original exterior botanical architecture, two shared atlases; no gameplay or physical FPS measurement.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ['MASTER','R0','R1','R2']]) for r in records])
