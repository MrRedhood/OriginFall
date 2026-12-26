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
 (125,'Refrigerated display counter','outdoor-facing insulated market counter, sloping opaque blue-glass facade, closed service base and shelf divisions',1.78,1.27),
 (132,'Fruit juice press','portable lever-operated basket press silhouette, circular slatted barrel and collection tray',1.45,1.52),
 (136,'Public drinking-water fountain','compact two-height public pedestal fountain with metal bowls and spout silhouettes',1.18,1.15),
 (147,'Solar thermal community kitchen','outdoor collector on braced frame beside insulated thermal storage and communal cooking station; visual only',3.75,2.15),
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
 aid,name,_,W,H=DATA[i];m=Mesh(125315+i*5811);r=m.r;master=lod=='MASTER';near=lod=='R0';mid=lod=='R1'
 N=32 if master else 18 if near else 10;U=10 if master else 6 if near else 4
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
  # Exterior-facing refrigerated display with opaque reflective glazing art,
  # no blended glass shader, no display inventory and no functional cooler.
  X=W*.92;Y=W*.44;z=.08;hb=H*.42;top=H-z
  box((0,0,z+hb*.5),(X,Y,hb),15)
  box((0,0,z+.045),(X*1.02,Y*1.03,.09),14)
  box((0,0,z+hb+.029),(X*1.025,Y*1.025,.06),12)
  # Display fascia gently slopes from generous lower base to narrow roof.
  a=-Y*.50;b=-Y*.24;z0=z+hb+.06;z1=H
  m.face([(-X*.5,a,z0),(X*.5,a,z0),(X*.5,b,z1),(-X*.5,b,z1)],11)
  for side in (-1,1):
   x=side*X*.5;m.face([(x,a,z0),(x,Y*.50,z0),(x,Y*.50,z1),(x,b,z1)],11)
   beam((x,a,z0),(x,b,z1),.036,12);beam((x,Y*.50,z0),(x,Y*.50,z1),.036,12)
  box((0,Y*.135,z1),(X,Y*.73,.048),12)
  box((0,Y*.48,(z0+z1)*.5),(X,.045,z1-z0),2)
  for j in range(3 if master or near else 2):
   x=-X*.32+j*X*.32 if not mid else (-X*.25+j*X*.50);beam((x,a,z0),(x,b,z1),.028,12)
  box((0,-Y*.50-.013,z+hb*.23),(X*.61,.035,hb*.13),3)
  for j in range(14 if master else 8 if near else 4):
   x=-X*.28+j*X*.56/max(1,13 if master else 7 if near else 3);box((x,-Y*.50-.034,z+hb*.23),(.012,.018,hb*.107),14)
  for side in (-1,1):box((side*X*.24,Y*.51,z+hb*.60),(X*.42,.03,hb*.64),2)
 if i==1:
  # Portable lever-style basket press, visually distinct from screw press
  # FOD025. Symbolic exterior mechanics, no specifications or recipe.
  X=W*.70;Y=W*.52;z=.10;R=W*.23
  box((0,0,z*.5),(X,Y,z),6)
  lat((0,0,z),[(.003,R*.95),(.07,R),( .49,R*.99),(.52,R*.96),(.52,R*.83),(.10,R*.82)] if not mid else [(.003,R*.95),(.49,R*.99),(.52,R*.83),(.10,R*.82)],5,wobble=.015,sides=28 if master else 16 if near else 10)
  loops=3 if master or near else 1
  for j in range(loops):
   h=z+.12+.34*j/max(1,loops-1);lat((0,0,h),[(0,R*1.00),(.026,R*1.025),(.048,R) ],14,sides=20 if master else 12 if near else 8,cap0=False,cap1=False)
  for side in (-1,1):beam((-X*.35,side*Y*.30,.085),(-X*.35,side*Y*.30,H*.78),.105,6)
  box((-X*.35,0,H*.78),(.16,Y*.73,.12),5)
  # Long pivoting lever, not another ring-shaped screw drive.
  beam((-X*.55,0,H*.75),(X*.63,0,H*.91),.11,5)
  tube([(0,0,H*.80),(0,0,.68)],[.038,.047],6,8 if master else 6 if near else 4)
  lat((0,0,.62),[(0,R*.79),(.05,R*.82),(.09,R*.75)],5,sides=18 if master else 12 if near else 8)
  basin(X*.30,-Y*.43,z*.61,X*.38,Y*.27,.14,5,None,.038)
 if i==2:
  # Dual-height public outdoor fixture; no actual potable-water connection,
  # stream generation or accessibility/legal claim.
  X=W*.57;Y=W*.43
  box((0,0,.08),(X*.84,Y*.81,.14),1)
  box((0,0,.54),(X*.48,Y*.52,.94),2)
  for j in (-1,1):
   x=j*X*.39;h=H*(.84 if j==1 else .65);R=W*.19
   box((x,.07,h-.20),(R*.73,R*.64,.36),12)
   rings=[(.006,R*.69),(.045,R*.94),(.10,R),( .112,R*.98),(.112,R*.79),(.048,R*.65),(.017,R*.22)]
   if mid:rings=[(.006,R*.69),(.09,R),( .112,R*.98),(.112,R*.76),(.018,R*.25)]
   lat((x,.01,h),rings,15,wobble=.006,sides=28 if master else 16 if near else 9)
   # Dark drain-recess cap, simple generic spout, no flowing water.
   m.disk((x,.01,h+.025),R*.12,3,12 if master else 8 if near else 6)
   tube([(x,R*.72,h+.09),(x,R*.72,h+.18),(x,R*.28,h+.18),(x,R*.20,h+.13)],[.015]*4,14,8 if master else 6 if near else 4)
 if i==3:
  # Broad reflector panel and generic closed thermal cabinet form. This is
  # a visual archetype, no focus/temperature/pressure or energy design.
  X=W*.85;Y=W*.39;z=.20
  cx=-X*.28;C=X*.49;cy=0;sy=Y*.78;low=H*.51;span=H*.51
  for side in (-1,1):
   beam((cx+side*C*.40,-sy*.48,.006),(cx+side*C*.40,0,low),.08,14)
   beam((cx+side*C*.40,sy*.48,.006),(cx+side*C*.40,0,low),.08,14)
  n=16 if master else 10 if near else 5
  for j in range(n):
   x=-1+2*j/n;xx=-1+2*(j+1)/n
   p=(cx+C*.5*x,-sy*.5,low+span*.24*x*x);q=(cx+C*.5*xx,-sy*.5,low+span*.24*xx*xx)
   pp=(p[0],sy*.5,p[2]+span*.05);qq=(q[0],sy*.5,q[2]+span*.05)
   m.face([p,q,qq,pp],15)
   if master or (near and j%2==0):beam(p,pp,.018,12)
  beam((cx-C*.5,-sy*.5,low+span*.24),(cx+C*.5,-sy*.5,low+span*.24),.055,14)
  beam((cx-C*.5,sy*.5,low+span*.29),(cx+C*.5,sy*.5,low+span*.29),.055,14)
  # Closed insulated thermal-storage cabinet, and communal work surface.
  tx=X*.24;T=X*.35
  box((tx,0,.10),(T,Y*.68,.18),12)
  box((tx,0,H*.29),(T*.94,Y*.60,H*.40),8)
  box((tx,-Y*.34,H*.29),(T*.76,.06,H*.29),12)
  box((tx,-Y*.39,H*.29),(.23,.06,.055),14)
  box((tx,0,H*.51),(T,Y*.68,.08),15)
  lat((tx-T*.18,0,H*.55),[(.006,T*.17),(.14,T*.20),(.17,T*.18)],14,sides=18 if master else 12 if near else 8)
  lat((tx-T*.18,0,H*.72),[(.003,T*.18),(.03,T*.17),(.052,T*.05)],12,sides=16 if master else 10 if near else 6)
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
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Food_Public_Service_004.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in export:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=export[0];bpy.ops.export_scene.gltf(filepath=str(out/'Food_Public_Service_004.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
for o in export:o.select_set(False);o.hide_set(True);o.hide_render=True
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.54,.65,.76,1);world.node_tree.nodes['Background'].inputs[1].default_value=.9
def aim(o,p):o.rotation_euler=(V(p)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=2.4;sun.rotation_euler=(.45,-.5,-.65)
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=False;scene.render.resolution_x=420;scene.render.resolution_y=420;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True;scene.view_settings.view_transform='AgX'
for i,o in enumerate(masters):
 for q in masters:q.hide_render=True
 o.hide_render=False;span=max(o.dimensions);p=o.location+V((0,0,o.dimensions.z*.47));cam.location=p+V((span*.8,-span,span*.85));aim(cam,p);cam.data.ortho_scale=max(.15,span*1.38);scene.render.filepath=str(out/(o.name+'.png'));bpy.ops.render.render(write_still=True);o.hide_render=True
(out/'manifest.json').write_text(json.dumps({'pack':'Food Public Service 004','records':records,'blender':bpy.app.version_string,'notes':'Exterior portable food preparation props only. One shared natural material atlas. R2 no mesh per source.'},indent=2)+'\n')
print('DONE',[(r['id'],[r['lods'][l]['triangles'] for l in ('MASTER','R0','R1')]) for r in records])
