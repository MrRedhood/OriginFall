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
 (18,'Winnowing station','low open trestle and broad woven winnowing tray, receiving basket',1.35,1.02),
 (25,'Oilseed hand press','timber screw-press frame, cylindrical pressing vessel and cross handle',.90,1.40),
 (27,'Sugarcane crusher','paired exposed grooved rollers, timber support and side crank, catch trough',1.55,1.45),
 (29,'Salt evaporation pans','rectangular terraced shallow salt-brine pans, stone embankment and pale crust',3.8,.36),
 (33,'Fruit grading station','sloping three-zone calibration bench with slatted receiving bins',1.65,1.05),
 (34,'Vegetable washing line','long open trough with water and separate raised perforated rinse basket',2.05,1.04),
 (37,'Butchery block','thick clean worn chopping block on stump base and low side work tray',.71,.83),
 (46,'Shellfish purification facility','outdoor paired shallow stone-lined tank module, liftable baskets and simple water channel',3.1,1.05),
 (48,'Milk cooling station','lidded milk churns seated within exterior water bath and raised service platform',1.4,1.05),
 (53,'Egg washing and grading station','outdoor farm-service bench with distinct circular grading cups and a wash basin',1.6,.96),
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
 aid,name,_,W,H=DATA[i];m=Mesh(181204+i*4881);r=m.r;master=lod=='MASTER';near=lod=='R0';mid=lod=='R1'
 N=28 if master else 16 if near else 10;U=10 if master else 6 if near else 4
 def lat(c,rings,t,sides=None,**kw):m.lathe(c,rings,t,sides or N,**kw)
 def tube(p,rs,t,s=None):m.tube(p,rs,t,s or U)
 def stone(c,rx,ry,rz,t=1,s=None,n=None,a=0):m.stone(c,rx,ry,rz,t,s or (10 if master else 7 if near else 5),n or (4 if master else 3 if near else 2),a)
 def box(c,s,t,angle=0):
  c=V(c);sx,sy,sz=[v/2 for v in s];co,si=math.cos(angle),math.sin(angle)
  def p(x,y,z):return c+V((x*co-y*si,x*si+y*co,z))
  pts=[p(-sx,-sy,-sz),p(sx,-sy,-sz),p(sx,sy,-sz),p(-sx,sy,-sz),p(-sx,-sy,sz),p(sx,-sy,sz),p(sx,sy,sz),p(-sx,sy,sz)]
  for k in ((0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)):m.face([pts[j] for j in k],t)
 def beam(p,q,th,t=5):
  p,q=V(p),V(q);axis=(q-p).normalized();u=axis.cross(V((0,0,1)))
  if u.length<.1:u=axis.cross(V((0,1,0)))
  u.normalize();v=axis.cross(u)
  pts=[p+u*th/2*s+v*th/2*z for s,z in [(-1,-1),(1,-1),(1,1),(-1,1)]];end=[q+(x-p) for x in pts]
  for k in range(4):l=(k+1)%4;m.face([pts[k],pts[l],end[l],end[k]],t)
  m.face(list(reversed(pts)),t);m.face(end,t)
 def basin(cx,cy,z,X,Y,h,t=5,bottom=11,th=.045):
  # Open water/empty external basin; intentionally no fluid/sanitation simulation.
  box((cx,cy,z+th*.5),(X,Y,th),t)
  for side in (-1,1):
   box((cx,cy+side*(Y-th)*.5,z+h*.5),(X,th,h),t)
   box((cx+side*(X-th)*.5,cy,z+h*.5),(th,Y-2*th,h),t)
  if bottom is not None:box((cx,cy,z+h*.61),(X-2*th,Y-2*th,.016),bottom)
 def stand(cx,cy,z,X,Y,t=5,th=.055):
  for side in (-1,1):
   for ss in (-1,1):beam((cx+side*X*.38,cy+ss*Y*.34,.006),(cx+side*X*.43,cy+ss*Y*.38,z),th,t)
  for side in (-1,1):beam((cx+side*X*.43,cy-Y*.38,z*.58),(cx+side*X*.43,cy+Y*.38,z*.58),th*.75,t)
 def basket(c,R,h,t=9,sides=None):
  lat(c,[(.007,R*.62),(h*.45,R*.88),(h*.9,R),(h,R*.98),(h,R*.88),(.046,R*.56)],t,sides=sides or N,wobble=.017)
 def rim(c,R,h,t=10,sides=None):
  lat(c,[(h*.91,R*.98),(h*.96,R*1.018),(h,R*.99),(h*.97,R*.90)],t,sides=sides or N,cap0=False,cap1=False)
 if i==0:
  # Broad shallow woven winnowing tray, catches on low trestle with portable
  # basket beneath. Tray is empty; no decorative generated grain inventory.
  X=W*.78;Y=W*.58;z=H*.67;stand(0,0,z,X,Y,6,.060)
  box((0,0,z),(X,Y,.046),5)
  R=W*.38;lat((0,0,z+.027),[(.008,R*.63),(.040,R*.91),(.10,R),( .112,R*.99),(.111,R*.91),(.035,R*.64)],9,sides=8 if mid else N,wobble=.015);
  if not mid:rim((0,0,z+.027),R,.112)
  basket((.39,-.34,0),.19,.28,9,12 if master else 8 if near else 6)
 if i==1:
  # External hand screw press archetype; no engineering specifications.
  X=W*.79;Y=W*.69;z=.23
  box((0,0,z*.5),(X,Y,z),6)
  for s in (-1,1):
   box((s*X*.42,0,H*.47),(.12,Y*.33,H*.82),6)
  box((0,0,H*.87),(X,Y*.50,.14),5)
  R=W*.23
  lat((0,0,z),[(.005,R*.97),(.03,R),(.36,R*.99),(.39,R*.94),(.39,R*.84),(.08,R*.83)],5,wobble=.011,sides=20 if master else 12 if near else 8)
  lat((0,0,z),[(.383,R*.96),(.414,R*.96),(.425,R*.87)],14,sides=16 if master else 10 if near else 6)
  tube([(0,0,z+.42),(0,0,H*.92),(0,0,H*1.04)],[.044,.044,.033],6)
  for k in range(7 if master else 4 if near else 1):
   zz=z+.48+k*(H*.29)/(6 if master else 3 if near else 1);lat((0,0,zz),[(0,.041),(.011,.055),(.022,.041)],15,sides=8 if master else 6 if near else 4,cap0=False,cap1=False)
  tube([(-W*.30,0,H*.97),(0,0,H*.97),(W*.30,0,H*.97)],[.020,.025,.020],5)
  basin(0,-Y*.61,z*.39,W*.47,Y*.32,.12,5,None,.03)
 if i==2:
  # Paired grooved rollers in a separate open crusher frame.
  X=W*.70;Y=W*.49;z=H*.64;stand(0,0,z,X,Y,6,.105);box((0,0,z),(X,Y,.075),5)
  for side in (-1,1):box((side*X*.32,0,z+.15),(.14,Y*.72,.26),6)
  radius=.115
  for side in (-1,1):
   yy=side*.145
   tube([(-X*.43,yy,z+.18),(X*.43,yy,z+.18)],[radius,radius],14,16 if master else 12 if near else 8)
   for k in range(12 if master else 7 if near else 2):
    a=k*TAU/(12 if master else 7 if near else 2);y=yy+radius*math.cos(a);zz=z+.18+radius*math.sin(a)
    beam((-X*.36,y,zz),(X*.36,y,zz),.014,15)
  tube([(X*.44,.145,z+.18),(X*.58,.145,z+.18),(X*.58,.32,z+.30),(X*.67,.32,z+.30)],[.022,.022,.019,.033],14)
  basin(0,-Y*.53,z*.78,X*.75,Y*.40,.13,5,None,.045)
 if i==3:
  # Engineered rectangular embanked evaporation pans, distinct from naturally
  # patterned salt-flat harvest station. Opaque shallow water/salt crust proxy.
  X=W*.45;Y=W*.60
  for j in (-1,1):
   cx=j*X*.51;z=.015+(j+1)*.035
   basin(cx,0,z,X,Y,.16,2,11 if j==-1 else 13,.105)
   for side in (-1,1):
    box((cx,side*(Y*.5+.014),z+.18),(X,.15,.10),0)
   if master or near:
    for k in range(7 if master else 3):
     a=k*2.399;x=cx+X*.40*math.cos(a);y=Y*.39*math.sin(a);stone((x,y,z+.115),.09,.075,.030,13,7 if master else 5,2)
  box((0,-Y*.5-.14,.075),(X*.53,.19,.14),5)
 if i==4:
  # Grading zones divided into slatted chutes, not generic building host.
  X=W*.79;Y=W*.51;z=H*.67;stand(0,0,z,X,Y,6,.070)
  box((0,0,z),(X,Y,.052),5)
  # Sloped open guide rails and progressively wider output partitions.
  for j in range(3):
   y=(j-1)*Y*.30;cx=-X*.06
   beam((-X*.45,y,z+.20),(X*.40,y,z+.035),.043,5)
   beam((-X*.45,y+Y*.21,z+.20),(X*.40,y+Y*.21,z+.035),.043,5)
  slats=17 if master else 10 if near else 5
  for j in range(slats):
   f=j/(slats-1);x=-X*.44+X*.84*f;zz=z+.20*(1-f)+.04*f
   box((x,0,zz),(.027,Y*.78,.028),5)
  for side in (-1,1):box((X*.49,side*Y*.25,z*.72),(X*.17,.11,.23),5)
  basin(X*.55,0,z*.60,X*.24,Y*.89,.18,5,None,.035)
 if i==5:
  # Water trough and distinct perforated rinse basket external to farm shed.
  X=W*.80;Y=W*.44;z=H*.64;stand(0,0,z,X,Y,6,.071);basin(-X*.12,0,z,X*.72,Y,.22,5,11,.05)
  basin(X*.39,0,z+.02,X*.30,Y*.87,.20,9,None,.045)
  slats=10 if master else 6 if near else 4
  for j in range(slats):
   x=X*.27+X*.24*j/max(1,slats-1);box((x,0,z+.086),(.035,Y*.74,.030),5)
  tube([(-X*.40,Y*.56,z+.02),(-X*.40,Y*.56,z+.35),(-X*.40,Y*.28,z+.35),(-X*.40,Y*.20,z+.26)],[.025]*4,14)
 if i==6:
  # Clean chopping block and support; no gore/animal remains, no tools.
  R=W*.41;z=H*.76
  lat((0,0,0),[(.006,R*.72),(.055,R*.75),(z*.70,R*.67),(z*.78,R*.86),(z,R*.98),(z+.055,R*.96)],6,wobble=.045)
  lat((0,0,0),[(z+.04,R*.98),(z+.08,R),(z+.113,R*.93)],5,wobble=.035)
  # Top wood growth-ring marks as shallow colored texture bands; not geometry cutting guides.
  if master or near:
   for rr in (.26,.47,.68):
    lat((0,0,z+.114),[(0,R*rr),(.0015,R*(rr+.015))],6,sides=18 if master else 12,cap0=False,cap1=False)
  box((R*1.18,0,z*.47),(R*.65,R*1.08,.07),5);stand(R*1.18,0,z*.47,R*.64,R*1.07,6,.045)
 if i==7:
  # Paired exterior tanks with decorative pipe silhouette and removable basket
  # placeholders; explicitly not a purification design or actual treatment.
  X=W*.44;Y=W*.56;z=.12
  for side in (-1,1):
   cx=side*X*.58;basin(cx,0,z,X,Y,.65,2,11,.09)
   box((cx,-Y*.51,.08),(X*.9,.23,.15),2)
   if side==1:
    for n in range(3 if master else 2 if near else 1):
     xx=cx+(-.22+.22*n)*X;basket((xx,0,z+.18),X*.14,.38,9,14 if master else 9 if near else 6)
  tube([(-X*.58,Y*.47,z+.49),(0,Y*.58,z+.49),(X*.58,Y*.47,z+.49)],[.045,.049,.045],14)
  box((0,Y*.55,z+.18),(.32,.26,.34),14)
 if i==8:
  # Exterior milk cooling bath and two lidded portable metal churns.
  X=W*.75;Y=W*.57;z=.10;basin(0,0,z,X,Y,.42,5,11,.065)
  for side in (-1,1):
   cx=side*X*.23;R=X*.16;h=H*.66
   lat((cx,0,z+.13),[(.006,R*.84),(.07,R),(h*.65,R*.97),(h*.78,R*.80),(h*.89,R*.70),(h*.95,R*.74)] if not mid else [(.006,R*.84),(.07,R),(h*.70,R*.94),(h*.95,R*.74)],14,wobble=.006,sides=20 if master else 12 if near else 6)
   lat((cx,0,z+.13),[(h*.91,R*.80),(h*.96,R*.82),(h,R*.73)],15,sides=16 if master else 10 if near else 5)
   tube([(cx-R*.25,0,z+.13+h),(cx-R*.10,0,z+.13+h+.07),(cx+R*.10,0,z+.13+h+.07),(cx+R*.25,0,z+.13+h)] if not mid else [(cx-R*.25,0,z+.13+h),(cx,0,z+.13+h+.07),(cx+R*.25,0,z+.13+h)],[R*.07]*4,14,6 if master else 5 if near else 4)
  box((0,-Y*.55,.073),(X*.9,.19,.14),5)
 if i==9:
  # Distinct egg cup grading tray and compact basin on outdoor workbench;
  # empty cup holders imply no manufactured eggs or inventory.
  X=W*.78;Y=W*.54;z=H*.69;stand(0,0,z,X,Y,6,.064);box((0,0,z),(X,Y,.045),5)
  basin(-X*.28,0,z+.025,X*.33,Y*.79,.19,14,11,.035)
  box((X*.18,0,z+.060),(X*.49,Y*.78,.066),5)
  n=5 if master else 4 if near else 3
  for j in range(n):
   for k in range(2 if master or near else 1):
    x=X*(-.01+.34*j/(n-1));y=(k-.5)*Y*.35 if not mid else 0;R=Y*(.075+.018*j/(n-1))
    lat((x,y,z+.09),[(.004,R*.82),(.027,R),(.050,R*.95),(.05,R*.70),(.015,R*.55)] if not mid else [(.004,R*.82),(.05,R*.95),(.05,R*.62)],9,sides=12 if master else 9 if near else 6)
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
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Food_Exterior_Processing_002.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export[0];bpy.ops.export_scene.gltf(filepath=str(out/'Food_Exterior_Processing_002.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
for o in export:o.select_set(False);o.hide_set(True);o.hide_render=True
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.54,.65,.76,1);world.node_tree.nodes['Background'].inputs[1].default_value=.9
def aim(o,p):o.rotation_euler=(V(p)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=2.4;sun.rotation_euler=(.45,-.5,-.65)
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=False;scene.render.resolution_x=420;scene.render.resolution_y=420;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True;scene.view_settings.view_transform='AgX'
for i,o in enumerate(masters):
 for q in masters:q.hide_render=True
 o.hide_render=False;span=max(o.dimensions);p=o.location+V((0,0,o.dimensions.z*.47));cam.location=p+V((span*.8,-span,span*.85));aim(cam,p);cam.data.ortho_scale=max(.15,span*1.38);scene.render.filepath=str(out/(o.name+'.png'));bpy.ops.render.render(write_still=True);o.hide_render=True
(out/'manifest.json').write_text(json.dumps({'pack':'Food Exterior Processing 002','records':records,'blender':bpy.app.version_string,'notes':'Exterior portable food preparation props only. One shared natural material atlas. R2 no mesh per source.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ('MASTER','R0','R1')]) for r in records])
