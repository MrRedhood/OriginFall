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
IDS=list(range(132,142))
DATA=[
 ('Cacao tree','cocoa_bean','cacao_tree',3.6,1.85,13,0),
 ('Coffee shrub','coffee_cherry','coffee_shrub',1.8,.82,13,1),
 ('Tea shrub','tea_leaf','tea_shrub',1.0,.78,13,2),
 ('Sugarcane','sugarcane','sugarcane',2.8,.68,15,3),
 ('Sugar beet','sugar_beet','sugar_beet_rosette',.47,.45,15,4),
 ('Flax','flax_stalk','flax_blue_flower',.92,.21,15,5),
 ('Hemp','hemp_stalk','hemp_palmate',1.85,.52,15,6),
 ('Cotton','cotton_boll','cotton_white_boll',1.16,.56,15,7),
 ('Jute','jute_stalk','jute_straight_stem',2.05,.33,15,8),
 ('Sisal','sisal_leaf','sisal_sword_rosette',1.2,.86,15,9),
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

 # Original species archetypes; generic resource labels do not imply actual yields.
 def node(z,a=0,r=0):return V((r*math.cos(a),r*math.sin(a),z))
 def wide(q,a,l,w,up=.15,shape='oval'):
  q=V(q);tip=q+V((math.cos(a),math.sin(a),up))*l
  broadleaf(m,q,tip,w,7 if master else 2 if near and i==6 else 3 if near else 2,14 if dead else 8 if i==5 else i,shape,.08)
 if shape=='cacao_tree':
  trunk=[node(0),node(H*.32,.7,.035*R),node(H*.58,1.7,.10*R)]
  stem(trunk,[H*.04,H*.028,H*.018],True)
  arms=7 if master else 5 if near else 4
  for k in range(arms):
   a=k*2.399;root=node(H*(.46+.025*(k%2)),a,.035*R);midp=node(H*(.65+.04*(k%3)),a,R*.43);tip=node(H*(.85+.05*(k%2)),a,R*.87)
   stem([root,midp,tip],[H*.013,H*.006,H*.0025],True)
   if dead:continue
   for j in range(6 if master else 3 if near else 2):
    q=midp.lerp(tip,.13+.78*j/max(1,(6 if master else 3 if near else 2)-1));aa=a+j*2.4;u=V((math.cos(aa),math.sin(aa),.17))
    m.card(q,u,V((-math.sin(aa),math.cos(aa),.65)),R*1.18,R*1.02,i if flowering else i+10)
    m.card(q,u,V((-math.sin(aa),math.cos(aa),-.58)),R*1.04,R*.99,i if flowering else i+10)
    if master:wide(q,aa,R*.34,R*.14,.12)
  if flowering:
   for k in range(10 if master else 5 if near else 3):
    a=k*2.399;q=node(H*(.16+.06*k),a,H*.047);stem([node(q.z),q],[H*.003,H*.001],True)
    ribbed_fruit(m,q,H*.021,H*.043,11,14 if master else 8 if near else 5,4 if master else 3,5,.10)
  return m
 if shape in ('coffee_shrub','tea_shrub'):
  n=8 if master else 5 if near else 4
  for k in range(n):
   a=k*2.399;q=node(.01,a,R*.08);top=node(H*(.85+.09*(k%2)),a,R*(.34 if shape=='coffee_shrub' else .57))
   stem([q,q.lerp(top,.54),top],[H*.013,H*.009,H*.003],True)
   if dead:continue
   levels=6 if master else 4 if near else 2 if i==1 else 3
   for j in range(levels):
    h=(.24+.73*j/max(1,levels-1)) if shape=='coffee_shrub' else (.53+.45*j/max(1,levels-1));q=node(H*h,a,R*(.22+.54*h) if shape=='coffee_shrub' else R*(.31+.50*h))
    aa=a+(-1 if j%2 else 1)*.9;u=V((math.cos(aa),math.sin(aa),.10));v=V((-math.sin(aa),math.cos(aa),.5 if j%2 else -.48));c=q+u*R*.20
    m.card(c,u,v,R*1.12,R*.90,i if flowering else i+10)
    if near or master:m.card(c,u,V((-math.sin(aa),math.cos(aa),-.44 if j%2 else .48)),R*.92,R*.83,i if flowering else i+10)
    if shape=='coffee_shrub' and flowering and j%2==0:
     for z in range(3 if master else 2 if near else 1):
      p=q+u*R*(.13+.058*z);m.fruit(p,.024*scale,.020*scale,.021*scale,12,7 if master else 5)
    if shape=='tea_shrub' and master and flowering and j%3==0:flower(m,c+V((0,0,.055)),R*.048,d,10)
  return m
 if shape=='sugarcane':
  n=7 if master else 5 if near else 3
  for k in range(n):
   a=k*2.399;q=node(.007,a,R*.27);top=node(H*(.81+.065*(k%3)),a,R*.40)
   if harv:top=q+V((0,0,H*.13))
   levels=8 if master else 4 if near else 3
   stalk=[q.lerp(top,j/levels) for j in range(levels+1)]
   rad=H*.012;stem(stalk,[rad*(1-.4*j/levels) for j in range(levels+1)])
   if master or near:
    for p in stalk[1:-1]:m.tube([p-V((0,0,.008)),p+V((0,0,.008))],[rad*1.08,rad*1.08],15,5 if master else 4)
   if dead or harv:continue
   for j in range(7 if master else 4 if near else 3):
    t=.29+.68*j/max(1,(7 if master else 4 if near else 3)-1);p=q.lerp(top,t);aa=a+j*2.4
    wide(p,aa,R*(1.46+.24*(j%2)),R*.15,.32 if j>1 else -.28,'ruffled')
  return m
 if shape in ('sugar_beet_rosette','sisal_sword_rosette'):
  n=26 if master else 14 if near else 8
  for k in range(n):
   a=k*2.399;t=k/max(1,n-1);q=node(.015,a,R*.035)
   if shape=='sisal_sword_rosette':
    tip=node(H*(.35+.65*t),a,R*(1-.58*t));w=R*(.15-.06*t)
   else:tip=node(H*(.25+.68*t),a,R*(.98-.48*t));w=R*(.48-.14*t)
   if dead:tip=node(H*.10,a,R*.78)
   if harv:tip=node(H*.14,a,R*.22)
   broadleaf(m,q,tip,w,12 if master else 4 if near else 3,14 if dead else i,'lance' if shape=='sisal_sword_rosette' else 'ruffled',.14)
  if shape=='sugar_beet_rosette' and not harv:m.fruit(node(.03),R*.11,R*.12,H*.12,14 if dead else 11,8 if master else 5)
  return m
 # Flax, hemp, cotton and jute have explicitly distinct branching and foliage.
 n={'flax_blue_flower':9,'hemp_palmate':3,'cotton_white_boll':4,'jute_straight_stem':5}[shape]
 if mid:n=max(2,n-5 if shape=='flax_blue_flower' else n-2)
 if near and shape in ('flax_blue_flower','cotton_white_boll'):n-=2 if shape=='flax_blue_flower' else 1
 for k in range(n):
  a=k*2.399;q=node(.008,a,R*.24);top=node(H*(.82+.07*(k%3)),a,R*(.26 if shape!='cotton_white_boll' else .55))
  if harv:top=q+V((0,0,H*(.14 if shape in ('flax_blue_flower','hemp_palmate','jute_straight_stem') else .55)))
  stem([q,q.lerp(top,.49),top],[H*.012,H*.008,H*.0026])
  if dead or (harv and shape!='cotton_white_boll'):continue
  levels=6 if master else 4 if near else 2 if i==1 else 3
  for j in range(levels):
   t=.24+.70*j/max(1,levels-1);p=q.lerp(top,t);aa=a+j*2.4
   if shape=='hemp_palmate':
    reach=R*(1.03-.30*t);c=p+V((math.cos(aa),math.sin(aa),.03))*reach*.30
    stem([p,c],[H*.0035,H*.002])
    for v in range(7 if master else 5 if near else 3):
     ab=aa+(v-(7 if master else 5 if near else 3)//2)*.35
     wide(c,ab,reach*(.78-.11*abs(v-(7 if master else 5 if near else 3)//2)),reach*.22,.10,'tooth')
   elif shape=='flax_blue_flower':
    wide(p,aa,R*.56,R*.079,.35,'lance')
    if flowering and j>=levels-2:
     end=p+V((math.cos(aa),math.sin(aa),.50))*R*.30;stem([p,end],[H*.0025,H*.001])
     if master:flower(m,end,R*.17,d,5,'star')
     else:
      for pet in range(5):
       an=pet*TAU/5;u=V((math.cos(an),math.sin(an),0));v=V((-math.sin(an),math.cos(an),0));radius=R*.19
       m.face([end,end+u*radius*.70+v*radius*.23,end+u*radius,end+u*radius*.70-v*radius*.23],5,0)
   elif shape=='cotton_white_boll':
    end=p+V((math.cos(aa),math.sin(aa),.28))*R*.55;stem([p,end],[H*.006,H*.002])
    wide(end,aa,R*.42,R*.34,.12,'lobed')
    if flowering and j%2==0:
     cc=end+V((0,0,.04))
     for v in range(5 if master else 3 if near else 1):
      ab=v*2.4;m.fruit(cc+V((math.cos(ab)*R*.065,math.sin(ab)*R*.065,R*.025*(v%2))),R*.070,R*.066,R*.080,10,6 if master else 5)
   else:
    wide(p,aa,R*1.02,R*.36,.12,'tooth')
    if master:wide(p,aa+1.4,R*.45,R*.16,.2,'tooth')
    if flowering and j%2==1:m.fruit(p+V((0,0,.025)),R*.042,R*.049,R*.10,11,6 if master else 5)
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
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Plantation_Fiber_Flora_014.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
g=out/'Plantation_Fiber_Flora_014.glb';bpy.ops.export_scene.gltf(filepath=str(g),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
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
(out/'manifest.json').write_text(json.dumps({'pack':'Plantation and Fiber Flora 014','records':records,'blender':bpy.app.version_string,'notes':'Original exterior botanical architecture, two shared atlases; no gameplay or physical FPS measurement.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ['MASTER','R0','R1','R2']]) for r in records])
