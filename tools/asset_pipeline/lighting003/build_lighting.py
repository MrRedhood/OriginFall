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
mat=bpy.data.materials.new('OriginFall lighting natural materials');mat.use_nodes=True;mat.use_backface_culling=False
im=bpy.data.images.load(str(tex/'lighting_materials.jpg'));im.pack();nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.88;t=nt.nodes.new('ShaderNodeTexImage');t.image=im;nt.links.new(t.outputs['Color'],bs.inputs['Base Color'])
em=bpy.data.materials.new('OriginFall decorative emission only');em.use_nodes=True
ei=bpy.data.images.load(str(tex/'lighting_emission.png'));ei.pack();en=em.node_tree;eb=en.nodes.get('Principled BSDF');eb.inputs['Roughness'].default_value=.9;eb.inputs['Emission Strength'].default_value=1.0;et=en.nodes.new('ShaderNodeTexImage');et.image=ei;en.links.new(et.outputs['Color'],eb.inputs['Base Color']);en.links.new(et.outputs['Color'],eb.inputs['Emission Color'])
DATA=[
(34,'Lighthouse oil lantern','exterior octagonal lighthouse lantern module, not tower',1.28,1.52),
(35,'Oil-fed street post','ornate pole carrying historic crowned oil lantern',.64,2.66),
(36,'Reflector wall lantern','wall-mounted shallow circular metal reflector and amber center',.43,.52),
(37,'Coal-gas streetlamp','cast globe streetlamp on fluted post',.54,2.50),
(38,'Gas wall sconce','small globe sconce on wall plate and curved support',.36,.57),
(40,'Kerosene hurricane lantern','portable hurricane lamp with glass and side guards',.28,.42),
(42,'Miner safety lantern','closed framed portable cylinder with protective mesh visual',.18,.33),
(43,'Early carbon-arc streetlight','high street mast with curved suspended white luminaire',.83,3.90),
(44,'Incandescent porch bulb','small warm bulb under wall-mounted shade',.29,.37),
(46,'Rail signal lamp','closed trackside visual signal housing and red/green alternate',.48,1.61)]
class Mesh:
 def __init__(self,seed):self.r=random.Random(seed);self.v=[];self.f=[];self.uv=[];self.m=[]
 def face(self,p,t,coords=None,kind=0):
  p=[V(x) for x in p]
  if sum((p[j]-p[0]).cross(p[j+1]-p[0]).length for j in range(1,len(p)-1))<1e-10:return
  n=len(self.v);self.v.extend(tuple(x) for x in p);self.f.append(tuple(range(n,n+len(p))));self.m.append(kind)
  if coords is None:coords=[(0,0),(1,0),(1,1),(0,1)] if len(p)==4 else [(.5+.46*math.cos(j*TAU/len(p)),.5+.46*math.sin(j*TAU/len(p))) for j in range(len(p))]
  div=2 if kind else 4;a=t%div;b=t//div;self.uv.append([((a+.025+.95*x)/div,1-(b+.025+.95*(1-y))/div) for x,y in coords])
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
  me.from_pydata(vs,[],[tuple(rem[v] for v in f) for f in self.f]);me.update();me.materials.append(mat);me.materials.append(em)
  uv=me.uv_layers.new(name='AtlasUV')
  for f,c in zip(me.polygons,self.uv):
   f.use_smooth=True;f.material_index=self.m[f.index]
   for j,xy in zip(f.loop_indices,c):uv.data[j].uv=xy
  o=bpy.data.objects.new(name,me);col.objects.link(o);o.location=loc;return o
def create(i,lod,lit=True,green=False):
 aid,name,_,W,H=DATA[i];m=Mesh(17265+i*993);r=m.r;master=lod=='MASTER';near=lod=='R0';far=lod=='R2';N=24 if master else 12 if near else 8;U=8 if master else 6 if near else 4
 def lat(c,rings,t,s=None,**kw):m.lathe(c,rings,t,s or N,**kw)
 def tube(p,rs,t,s=None):m.tube(p,rs,t,s or U)
 def stone(c,rx,ry,rz,t=1,s=None,n=None,a=0):m.stone(c,rx,ry,rz,t,s or (10 if master else 7 if near else 5),n or (4 if master else 3 if near else 2),a)
 def flame(c,rx,ry,h,t=0):
  if not lit:return
  c=V(c);n=16 if master else 12 if near else 5;rows=[]
  profile=[(0,.31,0),(.12,.77,-.04),(.30,1,.04),(.50,.70,.09),(.68,.42,-.10),(.87,.16,.17),(.96,.055,.42)] if master or near else [(0,.31,0),(.17,.80,-.04),(.34,.95,.04),(.56,.62,.02),(.78,.20,.07),(.94,.055,.32)]
  for j,(z,R,dx) in enumerate(profile):
   rows.append([c+V((rx*(R*math.cos(k*TAU/n)*(1+.09*math.sin(k*TAU/n*3+j*.7))+dx),ry*R*math.sin(k*TAU/n),h*z)) for k in range(n)])
  for j in range(len(rows)-1):
   for k in range(n):
    l=(k+1)%n;v0=profile[j][0];v1=profile[j+1][0];m.face([rows[j][k],rows[j][l],rows[j+1][l],rows[j+1][k]],t,[(k/n,v0),((k+1)/n,v0),((k+1)/n,v1),(k/n,v1)],1)
  for k in range(n):m.face([rows[-1][k],rows[-1][(k+1)%n],c+V((rx*.49,0,h))],t,[(0,.94),(1,.94),(.5,1)],1)
 def bowl(c,R,h,t,ratio=1):
  # Exterior vessel rim/concave visible surface.
  before=len(m.v);lat(c,[(0,R*.38),(.07*h,R*.5),(.67*h,R*.91),(h,R),(h,R*.87),(.46*h,R*.60),(.28*h,R*.23)],t,cap0=True,cap1=True)
  if ratio!=1:
   for j in range(before,len(m.v)):
    x,y,z=m.v[j];m.v[j]=(x,c[1]+(y-c[1])*ratio,z)
 def marker(c,rad,h):
  c=V(c)
  for k in range(3):
   a=k*PI/3;u=V((math.cos(a)*rad,math.sin(a)*rad,0));m.face([c-u,c+u,c+V((0,0,h))],0,[(0,0),(1,0),(.5,1)],1)
 def box(c,s,t):
  c=V(c);x,y,z=[a*.5 for a in s];p=[c+V(v) for v in [(-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),(-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)]]
  for k in ((0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)):m.face([p[j] for j in k],t)
 def pane(c,rad,z0,z1,sides,frame_t,top_ratio=1,shape_x=1,shape_y=1,frame_fraction=.075,glow=0):
  # Opaque tinted illumination proxy, no alpha blend or interior geometry.
  c=V(c);row0=[];row1=[]
  for j in range(sides):
   a=TAU*(j+.5)/sides;v=V((shape_x*math.cos(a),shape_y*math.sin(a),0));row0.append(c+rad*v+V((0,0,z0)));row1.append(c+top_ratio*rad*v+V((0,0,z1)))
  for j in range(sides):
   k=(j+1)%sides;m.face([row0[j],row0[k],row1[k],row1[j]],glow if lit else 11,kind=1 if lit else 0)
   tube([row0[j],row1[j]],[rad*frame_fraction,rad*frame_fraction],frame_t,4 if master or near else 3)
 def coal(c,R,z):
  c=V(c)
  for j in range(6 if master or near else 4):
   a=j*TAU/(6 if master or near else 4)+r.uniform(-.2,.2);p=c+V((R*.48*math.cos(a),R*.48*math.sin(a),z+r.uniform(-.005,.003)));S=R*r.uniform(.20,.30);n=6 if master or near else 4;row=[p+V((S*r.uniform(.75,1.2)*math.cos(k*TAU/n),S*r.uniform(.70,1.17)*math.sin(k*TAU/n),-.025)) for k in range(n)]
   top=[p+V((S*.68*math.cos(k*TAU/n+.13),S*.65*math.sin(k*TAU/n+.13),.006+r.uniform(-.007,.007))) for k in range(n)]
   for k in range(n):m.face([row[k],row[(k+1)%n],top[(k+1)%n],top[k]],4)
   m.face(top,2 if lit else 4,kind=1 if lit else 0)
 def globe(c,rings,glow=0,sides=None):
  c=V(c);n=sides or (20 if master else 14 if near else 8);rr=[]
  for z,R in rings:rr.append([c+V((R*math.cos(j*TAU/n),R*math.sin(j*TAU/n),z)) for j in range(n)])
  for j in range(len(rr)-1):
   for k in range(n):
    l=(k+1)%n;m.face([rr[j][k],rr[j][l],rr[j+1][l],rr[j+1][k]],glow if lit else 13,[(k/n,j/(len(rr)-1)),((k+1)/n,j/(len(rr)-1)),((k+1)/n,(j+1)/(len(rr)-1)),(k/n,(j+1)/(len(rr)-1))],1 if lit else 0)
 def lens(c,R,glow=0):
  n=18 if master else 12 if near else 8;c=V(c);m.face([c+V((R*math.cos(k*TAU/n),0,R*math.sin(k*TAU/n))) for k in range(n)],glow if lit else 4,kind=1 if lit else 0)
 def post(h,R=.08):
  lat((0,0,0),[(.01,R*2.2),(.06,R*2.2),(.13,R*1.45),(.27,R*1.3),(h*.25,R*.9),(h*.85,R*.65),(h,R*.69)],14,s=10 if master or near else 6)
 def marker2(c,R,h,glow=0):
  c=V(c)
  for j in range(3):
   a=j*PI/3;u=V((math.cos(a)*R,math.sin(a)*R,0));m.face([c-u,c+u,c+V((0,0,h))],glow,kind=1)
 if far:
  for j,params in [(0,((0,0,.30),.38,.75,0)),(1,((0,0,2.0),.17,.39,0)),(3,((0,0,2.08),.17,.36,0)),(7,((0,-.42,3.46),.18,.24,1)),(9,((0,-.16,1.15),.08,.14,3 if green else 2))]:
   if i==j:marker2(*params)
  return m
 if i==0:
  # Exterior-only octagonal glazing cap plus visible annular balcony; distinct
  # lighthouse module from handheld/hanging lantern. No tower or optical machinery.
  lat((0,0,0),[(.01,.77),(.055,.77),(.095,.65)],14,s=8)
  lat((0,0,.095),[(0,.61),(.11,.56)] if not near and not master else [(0,.61),(.08,.58),(.11,.56)],14,s=8)
  pane((0,0,0),.56,.20,1.05,8,14,1,1,1,.07,0)
  lat((0,0,1.05),[(0,.64),(.07,.65),(.27,.29),(.31,.13)],14,s=8)
  lat((0,0,1.36),[(0,.14),(.12,.035)] if not near and not master else [(0,.14),(.07,.10),(.12,.035)],12,s=8)
  for j in range(8):
   a=j*TAU/8+.4;b=(j+1)*TAU/8+.4;u=V((math.cos(a),math.sin(a),0));v=V((math.cos(b),math.sin(b),0));p=u*.76;q=v*.76
   if master or near:
    tube([p+V((0,0,.08)),p+V((0,0,.40))],[.014,.014],14,4)
    tube([p+V((0,0,.40)),q+V((0,0,.40))],[.015,.015],14,4)
   else:
    m.face([p+V((0,0,.385)),q+V((0,0,.385)),q+V((0,0,.415)),p+V((0,0,.415))],14)
    t=V((-math.sin(a),math.cos(a),0))*.010;m.face([p-t+V((0,0,.08)),p+t+V((0,0,.08)),p+t+V((0,0,.40)),p-t+V((0,0,.40))],14)
 elif i==1:
  post(2.05,.08)
  lat((0,0,.22),[(0,.12),(.08,.15),(.16,.10)],12,s=10 if near or master else 6)
  lat((0,0,2.0),[(0,.075),(.06,.15),(.12,.18)],14,s=6)
  pane((0,0,0),.18,2.12,2.50,6,14,.77,1,1,.08,0)
  lat((0,0,2.48),[(0,.15),(.025,.18),(.13,.09),(.15,.04)],12,s=6)
  tube([(0,0,2.63),(0,0,2.68)],[.024,.010],14,5)
 elif i==2:
  # Wall attachment at positive-Y, decorative reflector faces outward.
  box((0,.065,.25),(.14,.045,.25),14)
  tube([(0,.045,.20),(0,-.04,.29),(0,-.065,.34)],[.019,.017,.016],14,6)
  n=18 if master else 12 if near else 8;rows=[]
  for y,R in [(-.055,.045),(-.09,.14),(-.13,.205),(-.155,.21),(-.155,.185),(-.12,.10)]:
   rows.append([V((R*math.cos(k*TAU/n),y,.32+R*math.sin(k*TAU/n))) for k in range(n)])
  for j in range(len(rows)-1):
   for k in range(n):l=(k+1)%n;m.face([rows[j][k],rows[j][l],rows[j+1][l],rows[j+1][k]],14 if j<3 else 2)
  lens((0,-.158,.32),.08,0)
 elif i==3:
  post(2.05,.075)
  lat((0,0,2.02),[(0,.08),(.045,.12),(.08,.15)],14,s=10 if near or master else 6)
  globe((0,0,0),[(2.10,.12),(2.16,.20),(2.27,.225),(2.39,.17),(2.45,.065)],0)
  lat((0,0,2.44),[(0,.09),(.02,.13),(.055,.045)],14,s=10 if near or master else 6)
 elif i==4:
  box((0,.10,.23),(.11,.045,.31),12)
  tube([(0,.07,.16),(0,-.09,.12),(0,-.19,.23),(0,-.195,.30)],[.018,.021,.018,.015],14,s=6 if near or master else 4)
  lat((0,-.195,.27),[(0,.035),(.055,.09)],12,s=12 if near or master else 6)
  globe((0,-.195,0),[(.32,.075),(.36,.123),(.44,.13),(.52,.075),(.55,.039)],0)
  lat((0,-.195,.55),[(0,.05),(.023,.065),(.04,.02)],14,s=10 if near or master else 6)
 elif i==5:
  lat((0,0,0),[(.01,.087),(.03,.113),(.078,.103),(.104,.077)],12)
  globe((0,0,0),[(.10,.05),(.135,.073),(.20,.07),(.26,.045),(.30,.032)],0,sides=12 if near or master else 6)
  lat((0,0,.29),[(0,.054),(.035,.06),(.063,.04)],14,s=12 if near or master else 8)
  for ss in (-1,1):
   tube([(ss*.07,0,.06),(ss*.125,0,.12),(ss*.136,0,.28),(ss*.058,0,.34)],[.013,.011,.011,.012],14,s=6 if near or master else 4)
  tube([(-.054,0,.35),(-.035,0,.405),(.035,0,.405),(.054,0,.35)],[.007]*4,14,5 if near or master else 4)
 elif i==6:
  lat((0,0,0),[(.01,.075),(.04,.077),(.07,.065)],12,s=12 if near or master else 8)
  globe((0,0,0),[(.07,.055),(.12,.060),(.21,.060),(.245,.052)],0,sides=12 if near or master else 6)
  lat((0,0,.245),[(0,.072),(.025,.071),(.05,.055),(.06,.030)],14,s=12 if near or master else 8)
  # Visual sparse protective cage, no actual functional safety design.
  n=10 if near or master else 5
  for j in range(n):
   a=j*TAU/n;tube([(.069*math.cos(a),.069*math.sin(a),.06),(.069*math.cos(a),.069*math.sin(a),.25)],[.005,.005],14,4)
  for z in (.13,.20) if near or master else (.17,):
   lat((0,0,z),[(0,.071),(.008,.071)],14,s=n,cap0=False,cap1=False)
  tube([(-.023,0,.30),(-.02,0,.33),(.02,0,.33),(.023,0,.30)],[.005]*4,12,4)
 elif i==7:
  post(3.56,.12)
  tube([(0,0,3.48),(0,-.07,3.72),(0,-.40,3.77),(0,-.54,3.55)],[.055,.044,.036,.028],14,s=6 if near or master else 4)
  lat((0,-.54,3.48),[(0,.22),(.07,.24),(.15,.095)],14,s=12 if near or master else 8)
  globe((0,-.54,0),[(3.25,.05),(3.31,.125),(3.40,.15),(3.49,.16)],1,sides=14 if near or master else 8)
 elif i==8:
  box((0,.095,.21),(.105,.045,.19),14)
  tube([(0,.07,.20),(0,-.06,.24),(0,-.10,.27)],[.017,.017,.015],14,s=6 if near or master else 4)
  lat((0,-.10,.24),[(0,.13),(.028,.14),(.08,.06),(.09,.035)],14,s=12 if near or master else 8)
  globe((0,-.10,0),[(.11,.022),(.13,.054),(.18,.064),(.22,.041),(.24,.026)],0,sides=12 if near or master else 7)
 elif i==9:
  post(1.1,.045)
  box((0,0,1.28),(.27,.20,.48),14)
  for j,z in enumerate((1.18,1.38)):
   # Pure exterior graphic, one active color at a time.
   center=(0,-.102,z);n=12 if near or master else 8
   for k in range(n):
    a=k*TAU/n;b=(k+1)*TAU/n;p=[V((.10*math.cos(a),-.105,z+.10*math.sin(a))),V((.10*math.cos(b),-.105,z+.10*math.sin(b))),V((.087*math.cos(b),-.147,z+.087*math.sin(b))),V((.087*math.cos(a),-.147,z+.087*math.sin(a)))];m.face(p,14)
   lit0=lit;lit=lit and ((j==0 and green) or (j==1 and not green));lens((0,-.149,z),.078,3 if green else 2);lit=lit0
  box((0,.04,1.55),(.29,.24,.045),14)
 return m
root=scene.collection;col=bpy.data.collections.new('OriginFall lighting original masters');root.children.link(col);records=[];exports=[];masters=[]
for i,(n,name,desc,W,H) in enumerate(DATA):
 aid=f'LGT-{n:06}';sub=bpy.data.collections.new(aid+' '+name);col.children.link(sub);rec={'id':aid,'name':name,'description':desc,'nodes':{}}
 for label,lod,lit in [('MASTER','MASTER',True),('R0_lit','R0',True),('R1_lit','R1',True),('R0_off','R0',False),('R1_off','R1',False)]+([('R2_lit','R2',True)] if i in (0,1,3,7,9) else [])+([('R0_green','R0',True),('R1_green','R1',True),('R2_green','R2',True)] if i==9 else []):
  o=create(i,lod,lit,green=label.endswith("green")).obj(aid+'_'+label,sub,(i%5*4,i//5*4,0) if label=='MASTER' else (0,0,0));o.data.calc_loop_triangles();rec['nodes'][label]={'triangles':len(o.data.loop_triangles),'emissive_faces':sum(f.material_index==1 for f in o.data.polygons)}
  if label=='MASTER':masters.append(o)
  else:exports.append(o);o.hide_set(True);o.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Lighting_Industrial_003.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in exports:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=exports[0];bpy.ops.export_scene.gltf(filepath=str(out/'Lighting_Industrial_003.glb'),export_format='GLB',use_selection=True,export_normals=True,export_materials='EXPORT',export_lights=False)
(out/'manifest.json').write_text(json.dumps({'pack':'Lighting Industrial 003','records':records,'blender':bpy.app.version_string,'scope':'Exterior decorative visual emission only; no light objects, gameplay, fuel simulation, or terrain illumination. R2 cull for small props and all unlit.'},indent=2)+'\n')
