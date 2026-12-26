"""Original exterior food appliances and portable objects for Android.
R0 close, R1 simplified, R2 intentionally no mesh (canonical).
The visible openings of cookware are surfaces of a portable object, not
an explorable building interior. No animation or gameplay implementation.
"""
import bpy,math,random,json,sys
from mathutils import Vector
from pathlib import Path
TAU=math.tau;PI=math.pi;V=lambda p:Vector(p)
args=sys.argv[sys.argv.index('--')+1:];out=Path(args[0]).resolve();out.mkdir(parents=True,exist_ok=True);tex=Path(args[1]).resolve()
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene;scene.unit_settings.system='METRIC'
mat=bpy.data.materials.new('OriginFall food natural materials');mat.use_nodes=True;mat.use_backface_culling=False
im=bpy.data.images.load(str(tex/'food_materials.jpg'));im.pack();nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.88;t=nt.nodes.new('ShaderNodeTexImage');t.image=im;nt.links.new(t.outputs['Color'],bs.inputs['Base Color'])
DATA=[
 (3,'Earth oven','covered earth/stone mound, sealed cover and external ash stones',1.9,.65),
 (4,'Hot-stone boiling basket','water-lined woven vessel with raised rim and immersed stones',.60,.46),
 (5,'Clay cooking pot','rounded terracotta vessel, two loop lugs, darkened foot and open mouth',.43,.42),
 (6,'Stone grinding slab','wide irregular flat grinding surface and oval handstone',.53,.18),
 (7,'Hand quern','two heavy circular millstones, feed opening and wooden rotary grip',.48,.23),
 (10,'Fermentation vessel','large shouldered ceramic storage jar with fitted clay lid and fiber binding',.48,.82),
 (12,'Clay griddle','low flat fired-clay disc, raised grip lugs and dark cooking surface',.45,.09),
 (13,'Spit roasting frame','two forked upright timber supports, wooden spit, cord bindings',1.65,1.1),
 (15,'Woven food basket','woven open carry basket with arch handle, coiled rim and reed band',.52,.56),
 (16,'Mortar and pestle','deep stone mortar bowl with asymmetric worn lip and oblong pestle',.31,.31),
]
class Mesh:
 def __init__(self,seed):self.r=random.Random(seed);self.v=[];self.f=[];self.uv=[]
 def face(self,p,t,coords=None):
  p=[V(x) for x in p]
  if sum((p[j]-p[0]).cross(p[j+1]-p[0]).length for j in range(1,len(p)-1))<1e-10:return
  n=len(self.v);self.v.extend(tuple(x) for x in p);self.f.append(tuple(range(n,n+len(p))))
  if coords is None:coords=[(0,0),(1,0),(1,1),(0,1)] if len(p)==4 else [(.5+.46*math.cos(j*TAU/len(p)),.5+.46*math.sin(j*TAU/len(p))) for j in range(len(p))]
  a=t%4;b=t//4;self.uv.append([((a+.015+.97*x)/4,1-(b+.015+.97*(1-y))/4) for x,y in coords])
 def lathe(self,c,rings,t,sides,phase=0,wobble=0,cap0=True,cap1=True,texture_t=None):
  c=V(c);rr=[]
  for j,(z,r) in enumerate(rings):
   row=[]
   for k in range(sides):
    a=phase+k*TAU/sides;r2=r*(1+wobble*(math.sin(a*3+.4)+.55*math.cos(a*5+j*.7)));row.append(c+V((r2*math.cos(a),r2*math.sin(a),z)))
   rr.append(row)
  for j in range(len(rr)-1):
   tile=t if texture_t is None else texture_t[j]
   for k in range(sides):
    l=(k+1)%sides;self.face([rr[j][k],rr[j][l],rr[j+1][l],rr[j+1][k]],tile,[(k/sides,j/(len(rr)-1)),((k+1)/sides,j/(len(rr)-1)),((k+1)/sides,(j+1)/(len(rr)-1)),(k/sides,(j+1)/(len(rr)-1))])
  if cap0:self.face(list(reversed(rr[0])),t)
  if cap1:self.face(rr[-1],t)
 def tube(self,points,radii,t,sides=6):
  p=[V(x) for x in points];rows=[];phase=self.r.random()*TAU
  for j,c in enumerate(p):
   axis=(p[min(j+1,len(p)-1)]-p[max(0,j-1)]).normalized();u=axis.cross(V((0,0,1)))
   if u.length<.1:u=axis.cross(V((0,1,0)))
   u.normalize();v=axis.cross(u)
   rows.append([c+radii[j]*(u*math.cos(phase+k*TAU/sides)+v*math.sin(phase+k*TAU/sides)) for k in range(sides)])
  for j in range(len(rows)-1):
   for k in range(sides):
    l=(k+1)%sides;self.face([rows[j][k],rows[j][l],rows[j+1][l],rows[j+1][k]],t,[(k/sides,j/(len(rows)-1)),((k+1)/sides,j/(len(rows)-1)),((k+1)/sides,(j+1)/(len(rows)-1)),(k/sides,(j+1)/(len(rows)-1))])
  self.face(list(reversed(rows[0])),t);self.face(rows[-1],t)
 def stone(self,c,rx,ry,rz,t,sides=7,rings=3,angle=0):
  c=V(c);rows=[];ph=self.r.random()*TAU
  for j in range(rings):
   z=-.63+1.29*j/max(1,rings-1);f=(1-z*z)**.5;row=[]
   for k in range(sides):
    a=k*TAU/sides+ph;x=rx*f*math.cos(a)*(1+self.r.uniform(-.12,.12));y=ry*f*math.sin(a)*(1+self.r.uniform(-.12,.12));row.append(c+V((x*math.cos(angle)-y*math.sin(angle),x*math.sin(angle)+y*math.cos(angle),rz*z*(1+self.r.uniform(-.07,.07)))))
   rows.append(row)
  for j in range(rings-1):
   for k in range(sides):
    l=(k+1)%sides;self.face([rows[j][k],rows[j][l],rows[j+1][l],rows[j+1][k]],t)
  self.face(list(reversed(rows[0])),t);self.face(rows[-1],t)
 def disk(self,c0,r,t,sides):
  c=V(c0);self.face([c+V((r*math.cos(k*TAU/sides),r*math.sin(k*TAU/sides),0)) for k in range(sides)],t)
 def obj(self,name,col,loc):
  me=bpy.data.meshes.new(name);vs=[];mapping={};rem=[]
  for p in self.v:
   k=tuple(round(a,8) for a in p)
   if k not in mapping:mapping[k]=len(vs);vs.append(p)
   rem.append(mapping[k])
  me.from_pydata(vs,[],[tuple(rem[v] for v in f) for f in self.f]);me.update();me.materials.append(mat)
  uv=me.uv_layers.new(name='AtlasUV')
  for f,c in zip(me.polygons,self.uv):
   f.use_smooth=True
   for j,xy in zip(f.loop_indices,c):uv.data[j].uv=xy
  o=bpy.data.objects.new(name,me);col.objects.link(o);o.location=loc;return o
def create(i,lod):
 aid,name,_,W,H=DATA[i];m=Mesh(320045+i*3881);r=m.r;master=lod=='MASTER';near=lod=='R0';mid=lod=='R1'
 N=32 if master else 20 if near else 12;U=10 if master else 6 if near else 4
 def lat(c,rings,t,sides=None,**kw):m.lathe(c,rings,t,sides or N,**kw)
 def tube(p,rs,t,s=None):m.tube(p,rs,t,s or U)
 def stone(c,rx,ry,rz,t=1,s=None,n=None,a=0):m.stone(c,rx,ry,rz,t,s or (10 if master else 7 if near else 5),n or (4 if master else 3 if near else 2),a)
 def arc_handle(c,R,z0,z1,t,reach=1):
  c=V(c);count=20 if master else 12 if near else 6
  pts=[c+V((R*math.cos(j*PI/count),0,z0+(z1-z0)*math.sin(j*PI/count))) for j in range(count+1)];tube(pts,[R*.055]*len(pts),t,8 if master else 6 if near else 4)
 if i==0:
  # Sealed low earth oven mound, with naturally irregular cap and rim; no
  # underground geometry. Stones along excavation rim, ash-dark exposed lid.
  R=W*.43
  lat((0,0,0),[(.008,R*.97),(.10,R*1.06),(.28,R*.81),(.44,R*.52),(.51,R*.25)],0,wobble=.085,cap0=True)
  lat((0,0,0),[(.507,R*.27),(.541,R*.27),(.569,R*.22)],14,sides=16 if master else 12 if near else 8,wobble=.04)
  n=15 if master else 9 if near else 5
  for k in range(n):
   a=k*TAU/n;rr=R*(.94+r.uniform(-.045,.045));stone((rr*math.cos(a),rr*math.sin(a),.095),R*.19,R*.13,.14,1 if k%2 else 2,a=a)
  if master or near:
   for k in range(5 if master else 3):
    a=k*1.7;stone((R*.17*math.cos(a),R*.17*math.sin(a),.562),.06,.052,.035,3)
 if i==1:
  # A waterproof-looking lined vessel, not a household interior. Reeds and
  # coiled lip, opaque visible liquid surface, stones partly submerged.
  R=W*.5;h=H
  rings=[(.006,R*.62),(.06,R*.68),(h*.43,R*.90),(h*.83,R*.99),(h*.94,R),(h,R*.98),(h,R*.91),(h*.83,R*.89),(h*.37,R*.74),(.065,R*.54)]
  if mid:rings=[(.006,R*.62),(h*.44,R*.88),(h*.94,R),(h,R*.91),(h*.62,R*.82),(.06,R*.54)]
  lat((0,0,0),rings,9,wobble=.012)
  lat((0,0,0),[(h*.91,R*.98),(h*.96,R*1.018),(h,R*.99),(h*.97,R*.91)],10,cap0=False,cap1=False)
  m.disk((0,0,h*.72),R*.88,11,N)
  for k in range(5 if master else 3 if near else 1):
   a=k*2.399;stone((R*.49*math.cos(a),R*.49*math.sin(a),h*.731),R*.23,R*.21,R*.19,1)
 if i==2:
  R=W*.5;h=H
  rings=[(.006,R*.56),(h*.08,R*.68),(h*.23,R*.88),(h*.43,R),(h*.61,R*.93),(h*.79,R*.70),(h*.90,R*.67),(h*.96,R*.78),(h,R*.77),(h,R*.66),(h*.87,R*.61),(h*.64,R*.80),(h*.35,R*.87),(.047,R*.49)]
  if mid:rings=[(.006,R*.56),(h*.36,R),(h*.74,R*.70),(h,R*.77),(h,R*.64),(h*.80,R*.60),(.05,R*.48)]
  lat((0,0,0),rings,7,wobble=.014,texture_t=[14 if j<2 else 7 for j in range(len(rings)-1)])
  for side in (-1,1):
   # Narrow coiled lugs project slightly beyond shoulder.
   p=[]
   for j in range(12 if master else 8 if near else 5):
    a=PI*j/(11 if master else 7 if near else 4);p.append((side*(R*.77+R*.25*math.sin(a)),0,h*(.60+.21*math.cos(a))))
   tube(p,[R*.068]*len(p),8,6 if master or near else 4)
 if i==3:
  # Irregular dual slab and worn handstone resting atop, no housing.
  stone((0,0,.085),W*.49,W*.34,.105,12,16 if master else 12 if near else 8,4 if master else 3 if near else 2,.16)
  stone((W*.04,W*.015,.155),W*.29,W*.18,.022,12,16 if master else 12 if near else 8,3 if master else 3 if near else 2,.2)
  stone((W*.04,W*.062,.192),W*.26,W*.105,.052,2,12 if master else 9 if near else 6,4 if master else 3 if near else 2,-.27)
 if i==4:
  # Two stacked quern stones, separate rim notch and a real feed aperture.
  R=W*.5;h=H
  lat((0,0,0),[(.006,R*.94),(.023,R),(.104,R*.98),(.115,R*.94)],12,wobble=.028)
  lat((0,0,0),[(.119,R*.94),(.132,R),(.192,R*.96),(.207,R*.93),(.211,R*.23),(.194,R*.18),(.131,R*.17)],1,wobble=.017)
  tube([(R*.68,0,.191),(R*.75,0,.259),(R*.75,0,.35)],[R*.09,R*.077,R*.07],5,8 if master else 6 if near else 4)
  if master or near:
   for k in range(6 if master else 3):
    a=k*TAU/(6 if master else 3);p=V((R*.28*math.cos(a),R*.28*math.sin(a),.212));q=V((R*.82*math.cos(a+.16),R*.82*math.sin(a+.16),.209));v=V((-math.sin(a),math.cos(a),0))*R*.018;m.face([p-v,q-v,q+v,p+v],3)
 if i==5:
  # Tall sealed jar, clay stopper/lid, rope band and small grip on lid.
  R=W*.5;h=H
  rings=[(.006,R*.54),(h*.06,R*.68),(h*.25,R*.89),(h*.50,R),(h*.69,R*.88),(h*.78,R*.66),(h*.87,R*.48),(h*.92,R*.54),(h*.945,R*.52)]
  if mid:rings=[(.006,R*.56),(h*.31,R*.92),(h*.59,R),(h*.82,R*.56),(h*.945,R*.52)]
  lat((0,0,0),rings,8,wobble=.02)
  lat((0,0,0),[(h*.91,R*.56),(h*.945,R*.62),(h*.974,R*.54),(h*.985,R*.20)],7,wobble=.018)
  lat((0,0,0),[(h*.982,R*.12),(h*1.035,R*.11),(h*1.05,R*.09)],7,sides=12 if master else 8 if near else 5)
  for z in [h*.76,h*.78] if master or near else [h*.77]:
   lat((0,0,0),[(z-.01,R*.69),(z,R*.735),(z+.01,R*.69)],10,cap0=False,cap1=False)
 if i==6:
  # Flat earthenware griddle with clearly shaped opposed hand grips.
  R=W*.5
  lat((0,0,0),[(.006,R*.91),(.024,R*.99),(.054,R),(.068,R*.98),(.076,R*.89),(.054,R*.86)],14,wobble=.017)
  m.disk((0,0,.053),R*.86,8,N)
  for side in (-1,1):
   tube([(side*R*.89,.015,.045),(side*R*1.14,.03,.057),(side*R*1.23,.004,.057),(side*R*.91,-.022,.048)],[R*.07]*4,7,6 if master else 5 if near else 4)
 if i==7:
  # Freestanding forked wood spit stand. Reuses a separate shared hearth
  # underneath when art integration chooses; never models another hearth.
  for side in (-1,1):
   x=side*W*.40;z=H*.89
   tube([(x,0,.006),(x*.995,.031,z*.61),(x,.02,z)],[.052,.045,.031],6)
   for ss in (-1,1):
    tube([(x,.02,z*.78),(x+ss*.085,.04,z*1.035)],[.035,.019],5)
    tube([(x,ss*.24,.006),(x,.024,z*.49)],[.039,.029],6)
   # rope winding indicated by actual raised coil intervals.
   for k in range(4 if master else 2 if near else 1):
    zz=z*.78+k*.022;tube([(x+.05,.023,zz),(x,.08,zz+.006),(x-.05,.02,zz+.011),(x,-.036,zz+.017),(x+.05,.023,zz+.020)],[.009]*5,10,5 if master else 4)
  tube([(-W*.55,0,H*.94),(-W*.40,0,H*.94),(W*.44,0,H*.94),(W*.57,0,H*.94)],[.021,.026,.026,.012],5,8 if master else 6 if near else 4)
 if i==8:
  # Portable open gathering basket, not raised storage-cache building.
  R=W*.5;h=H*.50
  rings=[(.006,R*.55),(.046,R*.69),(h*.40,R*.85),(h*.79,R*.98),(h*.93,R),(h,R*.98),(h,R*.89),(h*.67,R*.85),(.036,R*.52)]
  if mid:rings=[(.006,R*.55),(h*.55,R*.87),(h,R*.98),(h,R*.87),(.033,R*.52)]
  lat((0,0,0),rings,9,wobble=.018)
  lat((0,0,0),[(h*.91,R*.97),(h*.96,R*1.015),(h,R*.97),(h*.99,R*.88)],10,cap0=False,cap1=False)
  arc_handle((0,0,0),R*.91,h*.94,H*.98,10)
  if master or near:
   for z in [h*.18,h*.64]:
    lat((0,0,0),[(z-.007,R*(.70+z/h*.24)),(z,R*(.74+z/h*.24)),(z+.007,R*(.70+z/h*.24))],10,cap0=False,cap1=False)
 if i==9:
  # Worn deep stone mortar cavity (open vessel exterior surface) and separate
  # oblong handheld pestle at a natural resting angle.
  R=W*.48;h=H*.69
  rings=[(.006,R*.63),(.04,R*.74),(.09,R*.94),(h*.75,R),(h,R*.94),(h,R*.69),(h*.77,R*.63),(h*.43,R*.47),(.051,R*.28)]
  if mid:rings=[(.006,R*.63),(.08,R*.91),(h,R*.94),(h,R*.66),(.052,R*.26)]
  lat((0,0,0),rings,1,wobble=.032)
  tube([(-R*.18,0,.104),(R*.11,.014,h*.87),(R*.41,.028,h*1.30),(R*.48,.033,h*1.40)],[R*.22,R*.18,R*.13,R*.17],2,10 if master else 7 if near else 4)
 return m
root=scene.collection;col=bpy.data.collections.new('OriginFall outdoor food props source');root.children.link(col)
records=[];export=[];masters=[]
for i,(n,name,desc,W,H) in enumerate(DATA):
 aid=f'FOD-{n:06}';sub=bpy.data.collections.new(aid+' '+name);col.children.link(sub);loc=(i%5*5,i//5*5,0);rec={'id':aid,'name':name,'description':desc,'source':'docs/economy/food/originfall_food_production_cooking_consumption_master_plan_001_FOD_000001_000150.md.gz','source_sha':'ecf3746cf034f88f61e5402c9ee9f90e225d1b9b','scope':'Exterior-visible functional object, representative art only. No new resource ID, ingredient/production result, gameplay or indoor building model. R2 canonical cull with simulation untouched.','lods':{}}
 for tier in ('MASTER','R0','R1'):
  o=create(i,tier).obj(aid+'_'+tier,sub,loc if tier=='MASTER' else (0,0,0));o['asset_id']=aid;o['tier']=tier;o.data.calc_loop_triangles();rec['lods'][tier]={'triangles':len(o.data.loop_triangles),'vertices':len(o.data.vertices)}
  if tier=='MASTER':masters.append(o)
  else:export.append(o);o.hide_set(True);o.hide_render=True
 rec['lods']['R2']={'render':'CULLED','triangles':0};records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Food_Exterior_Props_001.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export[0];bpy.ops.export_scene.gltf(filepath=str(out/'Food_Exterior_Props_001.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
for o in export:o.select_set(False);o.hide_set(True);o.hide_render=True
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.54,.65,.76,1);world.node_tree.nodes['Background'].inputs[1].default_value=.9
def aim(o,p):o.rotation_euler=(V(p)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=2.4;sun.rotation_euler=(.45,-.5,-.65)
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=False;scene.render.resolution_x=420;scene.render.resolution_y=420;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True;scene.view_settings.view_transform='AgX'
for i,o in enumerate(masters):
 for q in masters:q.hide_render=True
 o.hide_render=False;span=max(o.dimensions);p=o.location+V((0,0,o.dimensions.z*.47));cam.location=p+V((span*.8,-span,span*.85));aim(cam,p);cam.data.ortho_scale=max(.15,span*1.38);scene.render.filepath=str(out/(o.name+'.png'));bpy.ops.render.render(write_still=True);o.hide_render=True
(out/'manifest.json').write_text(json.dumps({'pack':'Food Exterior Props 001','records':records,'blender':bpy.app.version_string,'notes':'Exterior portable food preparation props only. One shared natural material atlas. R2 no mesh per source.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ('MASTER','R0','R1')]) for r in records])
