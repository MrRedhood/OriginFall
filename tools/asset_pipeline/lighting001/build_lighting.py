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
(2,'Branch fire torch','irregular branch torch with tapered flame',.21,1.08),
(4,'Bark-bundle torch','bound bark torch with broad flame',.28,.89),
(6,'Raised signal bonfire','elevated timber fire mound',1.36,1.8),
(7,'Covered ember carrier','portable closed ceramic vessel and subtle glow apertures',.38,.44),
(8,'Fat-burning stone lamp','low carved stone saucer and wick',.25,.16),
(9,'Shell oil lamp','scalloped asymmetrical shell with warm wick',.23,.14),
(11,'Fire basket beacon','open rod cage and pedestal',.60,1.05),
(12,'Ceremonial fire bowl','wide decorated footed bowl',.77,.81),
(13,'Clay wick lamp','round flattened ceramic reservoir with spout',.22,.14),
(14,'Bronze oil lamp','elongated patinated handled lamp and nozzle',.29,.19)]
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
def create(i,lod,lit=True):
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
 if far:
  for j,params in [(2,((0,0,.74),.36,.86)),(6,((0,0,.65),.20,.41)),(7,((0,0,.53),.24,.35))]:
   if i==j:marker(*params)
  return m
 if i==0:
  tube([(0,0,.02),(-.017,.01,.25),(.008,-.012,.54),(-.018,0,.81)],[.021,.025,.020,.037],5)
  tube([(-.018,0,.77),(.018,0,.83)],[.04,.041],4)
  flame((.007,0,.82),.065,.047,.27,1)
 elif i==1:
  tube([(0,0,.01),(.009,0,.58)],[.023,.026],5)
  lat((.01,0,0),[(.49,.044),(.65,.078),(.73,.072),(.77,.055)],6,s=12 if master else 8)
  for z in (.53,.63):
   lat((.01,0,z),[(0,.071),(.018,.071)],10,s=10 if near or master else 6,cap0=False,cap1=False)
  flame((.01,0,.73),.072,.055,.24)
 elif i==2:
  for a in range(4):
   x=(-1 if a%2==0 else 1)*.47;y=(-1 if a<2 else 1)*.43;tube([(x,y,.007),(x*.87,y*.86,.71)],[.056,.045],6,s=4)
  for j in range(4):
   y=-.34+j*.23;tube([(-.57,y,.67),(.57,y,.67)],[.056,.056],5,s=5)
  for j in range(6 if near or master else 4):
   a=j*TAU/(6 if near or master else 4);tube([(.45*math.cos(a),.38*math.sin(a),.74),(.10*math.cos(a),.10*math.sin(a),1.02)],[.066,.048],4,s=5)
  flame((-.13,.02,.88),.21,.17,.83);flame((.18,-.11,.90),.14,.12,.58,1) if near or master else None
 elif i==3:
  lat((0,0,0),[(.01,.086),(.04,.132),(.19,.158),(.24,.137),(.27,.102)],7)
  lat((0,0,.27),[(0,.13),(.025,.12),(.043,.053)],3)
  tube([(-.12,0,.18),(-.15,0,.33),(0,0,.42),(.15,0,.33),(.12,0,.18)],[.014]*5,10,s=6)
  for j in range(6 if near or master else 4):
   a=j*TAU/(6 if near or master else 4);rad=.167;v=V((math.cos(a),math.sin(a),0));u=V((-math.sin(a),math.cos(a),0));c=v*(rad-.007)+V((0,0,.19));m.face([c-u*.019,c+u*.019,c+u*.019+V((0,0,.025)),c-u*.019+V((0,0,.025))],2 if lit else 4,kind=1 if lit else 0)
 elif i==4:
  bowl((0,0,.008),.112,.058,1,.80)
  tube([(0,0,.052),(.043,0,.081)],[.010,.007],4)
  flame((.043,0,.076),.022,.014,.085,1)
 elif i==5:
  # asymmetric radial scalloped shell; ridges and flared concavity are actual geometry
  n=24 if master else 16 if near else 10;rows=[]
  for R,z in [(0.12,.009),(.58,.02),(1,.047),(.89,.05),(.46,.027),(.15,.023)]:
   rows.append([V((.102*R*math.cos(a)*(1+.13*math.sin(a*5)),.076*R*math.sin(a)*(1+.13*math.sin(a*5)),z+.012*R*math.cos(a))) for a in [k*TAU/n for k in range(n)]])
  for j in range(len(rows)-1):
   for k in range(n):l=(k+1)%n;m.face([rows[j][k],rows[j][l],rows[j+1][l],rows[j+1][k]],13 if k%2 else 2)
  m.face(rows[-1],2);tube([(.045,0,.04),(.075,0,.06)],[.006,.005],4);flame((.073,0,.055),.018,.014,.075,1)
 elif i==6:
  lat((0,0,0),[(.007,.15),(.04,.145),(.10,.075),(.48,.045),(.55,.12)],14)
  count=10 if master else 8 if near else 5
  for k in range(count):
   a=k*TAU/count;tube([(.12*math.cos(a),.12*math.sin(a),.49),(.25*math.cos(a),.25*math.sin(a),.67),(.27*math.cos(a),.27*math.sin(a),.82)],[.014]*3,14,s=4)
  lat((0,0,.8),[(0,.268),(.026,.273)],14,s=count,cap0=False,cap1=False)
  stone((0,0,.61),.19,.19,.06,4)
  flame((0,0,.64),.115,.095,.43)
 elif i==7:
  lat((0,0,0),[(.01,.19),(.05,.19),(.12,.11),(.25,.085),(.32,.16)],1)
  bowl((0,0,.29),.35,.25,7)
  lat((0,0,.47),[(0,.32),(.016,.331),(.03,.338)],10,cap0=False,cap1=False)
  flame((0,0,.48),.13,.10,.42);flame((-.14,0,.49),.07,.055,.27,1) if near or master else None
 elif i==8:
  bowl((0,0,.007),.085,.061,7)
  tube([(.045,0,.025),(.105,0,.042),(.125,0,.057)],[.030,.023,.019],7,6)
  tube([(.113,0,.056),(.13,0,.064)],[.006,.0035],4)
  flame((.13,0,.061),.017,.013,.073,1)
 elif i==9:
  before=len(m.v);bowl((0,0,.007),.071,.070,12,.82)
  for j in range(before,len(m.v)):
   x,y,z=m.v[j];m.v[j]=(x*1.25,y,z)
  tube([(.035,0,.03),(.105,0,.04),(.146,0,.047)],[.035,.026,.017],8)
  tube([(-.078,0,.035),(-.127,0,.065),(-.125,0,.13),(-.07,0,.14),(-.056,0,.077)],[.010]*5,12)
  tube([(.129,0,.051),(.145,0,.066)],[.007,.005],4)
  flame((.145,0,.066),.022,.016,.091,1)
 return m
root=scene.collection;col=bpy.data.collections.new('OriginFall lighting original masters');root.children.link(col);records=[];exports=[];masters=[]
for i,(n,name,desc,W,H) in enumerate(DATA):
 aid=f'LGT-{n:06}';sub=bpy.data.collections.new(aid+' '+name);col.children.link(sub);rec={'id':aid,'name':name,'description':desc,'nodes':{}}
 for label,lod,lit in [('MASTER','MASTER',True),('R0_lit','R0',True),('R1_lit','R1',True),('R0_off','R0',False),('R1_off','R1',False)]+([('R2_lit','R2',True)] if i in (2,6,7) else []):
  o=create(i,lod,lit).obj(aid+'_'+label,sub,(i%5*4,i//5*4,0) if label=='MASTER' else (0,0,0));o.data.calc_loop_triangles();rec['nodes'][label]={'triangles':len(o.data.loop_triangles),'emissive_faces':sum(f.material_index==1 for f in o.data.polygons)}
  if label=='MASTER':masters.append(o)
  else:exports.append(o);o.hide_set(True);o.hide_render=True
 records.append(rec)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Lighting_Primitive_001.blend'),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for o in exports:o.hide_set(False);o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=exports[0];bpy.ops.export_scene.gltf(filepath=str(out/'Lighting_Primitive_001.glb'),export_format='GLB',use_selection=True,export_normals=True,export_materials='EXPORT',export_lights=False)
(out/'manifest.json').write_text(json.dumps({'pack':'Lighting Primitive 001','records':records,'blender':bpy.app.version_string,'scope':'Exterior decorative visual emission only; no light objects, gameplay, fuel simulation, or terrain illumination. R2 cull for small props and all unlit.'},indent=2)+'\n')
