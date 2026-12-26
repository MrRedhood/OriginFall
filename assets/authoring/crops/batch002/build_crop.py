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
MATS=[material('OriginFall Crop Opaque',tex/'crop_atlas.jpg',False),material('OriginFall Crop Cutout',tex/'crop_sprays.png',True)]
# Dimensions representative, source profile common-name archetype, not scientific calibrated stats.
IDS=[175,176,178,179,180,181,182,183,184,185,188,191]
DATA=[
 ('Pistachio',None,'pistachio',5.4,2.6,0,0),
 ('Almond',None,'almond',6.2,2.4,1,1),
 ('Sunflower',None,'sunflower',1.95,.48,2,2),
 ('Rapeseed',None,'rapeseed',1.22,.40,3,3),
 ('Sesame',None,'sesame',1.13,.32,4,4),
 ('Safflower',None,'safflower',.93,.37,5,5),
 ('Castor bean',None,'castor',2.1,.78,6,6),
 ('Oil palm',None,'oil_palm',9.6,3.8,7,7),
 ('Mustard seed',None,'mustard',1.08,.34,8,8),
 ('Niger seed',None,'niger',1.37,.39,9,9),
 ('Napier grass',None,'napier',2.8,.9,10,10),
 ('Vetiver',None,'vetiver',1.65,.48,11,11),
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
  me.from_pydata(verts,[],[tuple(remap[v] for v in f) for f in self.faces]);me.update();me.materials.append(MATS[0]);me.materials.append(MATS[1])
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
 name,_,shape,H,R,_,_=DATA[i];m=Mesh(175337+i*2111);rng=m.r
 master=lod=='MASTER';near=lod=='R0';mid=lod=='R1';far=lod=='R2'
 juvenile=state=='seedling';vegetative=state=='vegetative';flower=state=='flowering';harvest=state=='harvested';dead=state=='dead';stress=state=='stressed';mature=state=='mature'
 perennial=i in (0,1,7)
 if juvenile:H*=.23;R*=.27
 elif vegetative and not perennial:H*=.66;R*=.70
 elif flower and not perennial:H*=.9;R*=.92
 tile=15 if dead or stress else i
 def node(z,a=0,r=0):return V((r*math.cos(a),r*math.sin(a),z))
 def tube(ps,rs,t=None,sides=None):m.tube(ps,rs,tile if t is None else t,sides or (7 if master else 5 if near else 4 if mid else 3))
 def leaf(a,b,w,kind='lance',t=None):blade(m,a,b,w,7 if master else (1 if i==7 else 4) if near else 1,tile if t is None else t,kind,.10)
 def petals(c,axis,r,petalcolor,count=7,center=19):
  axis=V(axis).normalized();u=axis.cross(V((0,0,1)))
  if u.length<.01:u=axis.cross(V((0,1,0)))
  u.normalize();v=axis.cross(u);k=12 if master else 8 if near else 5 if mid else 4
  # Disc normal aligned to flower face, opaque real geometry.
  rim=[c+(u*math.cos(j*TAU/k)+v*math.sin(j*TAU/k))*r*.59 for j in range(k)]
  m.face(rim,center,0)
  for j in range(count):
   a=j*TAU/count;d=u*math.cos(a)+v*math.sin(a);side=-u*math.sin(a)+v*math.cos(a);q=c+d*r*.53;tip=c+d*r+axis*r*.10
   m.face([q-side*r*.11,q+side*r*.11,tip+side*r*.08,tip-side*r*.08],petalcolor,0)
 def card(c,a,w,h,idx):
  u=V((math.cos(a),math.sin(a),.06));e=rng.uniform(.45,.89);v=V((-math.sin(a)*math.sqrt(1-e*e),math.cos(a)*math.sqrt(1-e*e),e));roll=rng.uniform(-.55,.55);u,v=u*math.cos(roll)+v*math.sin(roll),v*math.cos(roll)-u*math.sin(roll);m.card(c,u,v,w,h,idx)
 if i in (0,1):
  # Pistachio rounded spreading crown; almond broader forked crown. Nut-
  # bearing mature foliage, cream almond blossom and separate woody states.
  trunk=R*(.067 if i==0 else .058);base=node(.008);q=node(H*(.25 if i==0 else .43),a=.3,r=R*.095);top=node(H*(.50 if i==0 else .69),a=.7,r=R*.08)
  tube([base,q,top],[trunk,trunk*.78,trunk*.43],15,10 if master else 7 if near else 5 if mid else 4)
  limbs=(10 if i==0 else 7) if master else (5 if i==0 else 4) if near else 3 if mid else 2
  if juvenile:limbs=3
  atlas=(0 if mature else 4 if flower else 6 if stress else 2)+i
  for j in range(limbs):
   a=j*2.399;start=q.lerp(top,.20+.58*j/max(1,limbs-1));tip=node(H*((.55+.17*((j+1)%4)/3) if i==0 else (.70+.20*((j+1)%4)/3)),a,R*((.90 if j%2 else .76) if i==0 else (.65 if j%2 else .84)));elbow=start.lerp(tip,.58)+node(H*(.04 if i==0 else .12),a,R*.05)
   tube([start,elbow,tip],[trunk*.55,trunk*.30,trunk*.075],15,6 if master else 5 if near else 4 if mid else 3)
   if dead:continue
   sprays=6 if master else 3 if near else 2 if mid else 2
   for k in range(sprays):
    b=a+k*2.399;c=elbow.lerp(tip,.32+.68*k/max(1,sprays-1))+node(H*.09,b,R*.25)
    n=6 if master else 3 if near else 2 if mid else 2
    for l in range(n):card(c+node(H*.025,l*2.399,R*.12),b+l*TAU/n,R*(.93 if i==0 else .58),R*(.84 if i==0 else 1.08),atlas)
   if mature and (near or master):
    for k in range(3 if master else 1):
     c=tip+node(-H*.032,a+k,R*.05);m.fruit(c,R*.018,R*.019,R*.029,13 if i==0 else 18,6 if master else 4)
  return m
 if i==7:
  # Oil palm has thick short-set stock and pinnate arching fronds; red-orange
  # fruit bunches under the crown, separate from coconut/date palms.
  trunk=R*.08;top=node(H*.64);tube([node(.005),node(H*.24),node(H*.49),top],[trunk*1.12,trunk,trunk*.91,trunk*.93],15,12 if master else 7 if near else 5 if mid else 4)
  if dead:return m
  fronds=18 if master else 7 if near else 4 if mid else 3
  if juvenile:fronds=4
  for k in range(fronds):
   a=k*2.399;t=k%3;start=top+node(H*.01,a,R*.08);p=top+node(H*(.20+.045*t),a,R*.47);end=top+node(H*(.03-.09*t),a,R*.98)
   tube([start,p,end],[R*.019,R*.013,R*.003],tile,5 if master else 4 if near else 3)
   n=15 if master else 8 if near else 5 if mid else 4
   for j in range(n):
    f=.14+.84*j/max(1,n-1);q=start.lerp(p,f*2) if f<.5 else p.lerp(end,(f-.5)*2);L=R*(.34-.17*f)
    for side in (-1,1):
     b=a+side*(1.12-.48*f);leaf(q,q+node(-H*.045,b,L),R*(.075 if near else .065),'lance')
  if flower:
   for k in range(3 if master else 2):
    a=k*2.399;c=top+node(-H*.042,a,R*.21);tube([top,c],[R*.013,R*.025],16,4)
    for j in range(5 if master else 3):
     b=a+j*2.399;p=c+node(-H*.023,b,R*.11);tube([c,p],[R*.018,R*.006],16,4 if master else 3)
  if mature:
   for k in range(5 if master else 2 if near else 1):
    a=k*2.399;c=top+node(-H*.042,a,R*.19)
    m.fruit(c,R*.105,R*.11,R*.12,14,12 if master else 7 if near else 4)
    if master or near:
     n=22 if master else 3
     for j in range(n):
      b=j*2.399;z=(j+.5)/n*2-1;rr=math.sqrt(max(0,1-z*z));p=c+node(z*R*.093,b,R*.092*rr);m.fruit(p,R*.030,R*.029,R*.041,14,5 if master else 4)
  return m
 if i in (10,11):
  # Napier tall leafy culms and dense seed panicles vs narrow upright vetiver
  # tussock, multiple thin panicles. Root mass remains below-ground.
  n=15 if master else 6 if near else 3 if mid else 2
  if juvenile:n=4
  if harvest:n=3
  for j in range(n):
   a=j*2.399;h=H*(.70+.27*j/max(1,n-1));base=node(.006,a,R*.075);end=node(h*.84,a,R*(.44 if i==10 else .22))
   if harvest:end=node(H*.09,a,R*.13)
   tube([base,base.lerp(end,.62),end],[H*.008,H*.005,H*.002],tile,4 if master or near else 3)
   if dead or harvest:continue
   cnt=7 if master else 3 if near else 2
   for k in range(cnt):
    b=a+k*2.399;root=base.lerp(end,.14+.67*k/max(1,cnt-1));tip=root+node(H*(.07 if i==10 else .18),b,R*(.58 if i==10 else .35));leaf(root,tip,R*(.13 if i==10 else .045))
   if mature or flower:
    if i==10:
     L=H*.12;rr=R*.050;tube([end,end+node(L*.21),end+node(L*.78),end+node(L)],[rr*.62,rr,rr*.78,rr*.26],13 if mature else 18,8 if master else 5 if near else 4)
    else:
     for q in range(7 if master else 3 if near else 2):
      b=a+q*2.399;p=end+node(H*.035,b,R*.13);tip=end+node(H*.10,b,R*.26);tube([end,p,tip],[R*.008,R*.009,R*.003],13 if mature else 18,4 if master else 3)
  return m
 # Individual tall oilseed plant habits with distinct seed/flower structures.
 n=1 if i in (2,6,8) else (4 if master else 2 if near else 1)
 if juvenile:n=1
 for j in range(n):
  a=j*2.399;h=H*(.88+.085*j/max(1,n-1));base=node(.005,a,R*.06);tip=node(h*.86,a,R*.15)
  if harvest:tip=node(H*.085,a,R*.12)
  tube([base,base.lerp(tip,.55),tip],[H*.019 if i in (2,6) else H*.012,H*.012 if i in (2,6) else H*.007,H*.005],tile,7 if master else 5 if near else 4 if mid else 3)
  if dead or harvest:continue
  cnt=13 if master else 6 if near else 3 if mid else 2
  for k in range(cnt):
   b=a+k*2.399;z=.13+.69*k/max(1,cnt-1);q=base.lerp(tip,z);pet=q+node(H*.025,b,R*.18);length=R*(.76 if i==2 else .58 if i==6 else .47)
   if i==6:
    # Deeply palmate castor leaf with seven radiating segments.
    for kk in range(9 if master else 7 if near else 5):
     aa=b+(kk-3)*.52;leaf(pet,pet+node(H*.03,aa,length),R*.18,'lance')
   else:leaf(pet,pet+node(H*.015,b,length),R*(.56 if i==2 else .30 if i==3 else .16 if i==8 else .12),'lobed' if i in (3,8) else 'oval' if i in (2,4) else 'lance')
  if i==2 and (flower or mature):
   c=tip+node(H*.095);axis=V((.6,-.75,.6));petals(c,axis,R*.48,12,(24 if master else 15 if near else 9 if mid else 7) if flower else (17 if master else 11 if near else 7 if mid else 5),19)
   if master:
    for k in range(81):
     b=k*2.399;rad=R*.27*math.sqrt((k+.4)/81);p=c+node(rad*.22,b,rad);m.fruit(p,R*.014,R*.014,R*.008,19,4)
  elif i in (3,8,9,5) and (flower or mature):
   # Rapeseed/mustard flowering racemes; mustard slender more upright with
   # pale siliques; niger smaller ray daisy; safflower spiny urn heads.
   branches=(10 if i==8 else 7) if master else (6 if i==8 else 4) if near else 2 if mid else 1
   for k in range(branches):
    b=a+k*2.399;c=base.lerp(tip,.58+.28*k/max(1,branches-1));p=c+node(H*.13,b,R*(.46 if i in (3,5,9) else .31));tube([c,p],[H*.004,H*.0025],tile,4 if master or near else 3)
    if i==5:
     m.fruit(p,R*.10,R*.10,R*.12,18,8 if master else 5 if near else 4)
     for l in range(10 if master else 5 if near else 3):
      aa=l*2.399;q=p+node(R*.10,aa,R*.057);m.face([q,q+node(R*.12,aa,R*.06),q+node(R*.055,aa+.9,R*.05)],17,0)
    elif i==9:petals(p,V((.1,-.22,1)),R*.12,12,11 if master else 8 if near else 6,19)
    elif flower or k%2==0:petals(p,V((.15,-.25,1)),R*(.072 if i==8 else .095),12,4,12)
    else:
     for l in range(5 if master else 2 if near else 1):
      q=c.lerp(p,(l+.6)/(5 if master else 2 if near else 1));tube([q,q+node(H*.07,b+l*.5,R*.13)],[R*.018,R*.011],13 if i==8 else 18,4 if near or master else 3)
  elif i in (4,6) and (flower or mature):
   cnt=13 if master else 6 if near else 3 if mid else 2
   for k in range(cnt):
    b=a+k*2.399;c=base.lerp(tip,.44+.51*k/max(1,cnt-1))+node(.03,b,R*.13)
    if i==4:
     if flower:petals(c,V((.2,-.2,1)),R*.09,16,5,16)
     else:tube([c,c+node(H*.065,b,R*.027),c+node(H*.093,b,R*.038)],[R*.034,R*.046,R*.021],18,7 if master else 5 if near else 4)
    else:
     if flower:petals(c,V((.2,-.2,1)),R*.075,16,5,16)
     else:
      m.fruit(c,R*.045,R*.043,R*.050,14,7 if master else 5 if near else 4)
      if master or near:
       for q in range(9 if master else 4):
        b=q*2.399;p=c+node(R*.035,b,R*.038);m.face([p,p+node(R*.026,b,R*.02),p+node(.01,b+.5,R*.01)],14,0)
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
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Crop_Oilseed_Orchard_Forage_002.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export_objs:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export_objs[0]
g=out/'Crop_Oilseed_Orchard_Forage_002.glb';bpy.ops.export_scene.gltf(filepath=str(g),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
b=g.read_bytes();length=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+length]);rest=b[20+length:]
foliage=next(m for m in j['materials'] if 'Cutout' in m['name']);foliage['alphaMode']='MASK';foliage['alphaCutoff']=.42;foliage['doubleSided']=True
ss=json.dumps(j,separators=(',',':')).encode();ss+=b' '*((-len(ss))%4);g.write_bytes(struct.pack('<4sII',b'glTF',2,20+len(ss)+len(rest))+struct.pack('<I4s',len(ss),b'JSON')+ss+rest)
for o in export_objs:o.select_set(False);o.hide_set(True);o.hide_render=True
nt=MATS[1].node_tree;bs=next(n for n in nt.nodes if n.type=='BSDF_PRINCIPLED');alpha=bs.inputs['Alpha']
src=alpha.links[0].from_socket;nt.links.remove(alpha.links[0]);cmp=nt.nodes.new('ShaderNodeMath');cmp.operation='GREATER_THAN';cmp.inputs[1].default_value=.42;nt.links.new(src,cmp.inputs[0]);nt.links.new(cmp.outputs[0],alpha)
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
(out/'manifest.json').write_text(json.dumps({'pack':'Crop Oilseed Orchard and Forage 002','records':records,'blender':bpy.app.version_string,'notes':'Original exterior botanical architecture, shared opaque and cutout atlases; no gameplay or physical FPS measurement.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ['MASTER','R0','R1','R2']]) for r in records])
