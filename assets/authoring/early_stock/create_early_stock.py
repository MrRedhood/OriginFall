"""Original timber and reed stock. One vertex-color material; no runtime texture residency."""
import bpy, math, random, json, os, sys, hashlib
from pathlib import Path
from mathutils import Vector
from math import pi, sin, cos
BASE=Path(__file__).resolve().parent
OUT=Path(sys.argv[sys.argv.index('--')+1]) if '--' in sys.argv else BASE/'batch'
OUT.mkdir(exist_ok=True,parents=True)
ROWS=json.loads((BASE/'catalog.json').read_text())
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
MAT=bpy.data.materials.new('OriginFall early stock (shared vertex color)'); MAT.use_nodes=True
p=MAT.node_tree.nodes.get('Principled BSDF'); p.inputs['Roughness'].default_value=.88
v=MAT.node_tree.nodes.new('ShaderNodeVertexColor');v.layer_name='Tint';MAT.node_tree.links.new(v.outputs['Color'],p.inputs['Base Color'])
C={
'bark':(.29,.183,.095),'bark_shade':(.112,.062,.029),'bark_ridge':(.42,.263,.13),
'wet_bark':(.22,.134,.067),'dry_bark':(.36,.301,.221),'dry_ridge':(.48,.402,.292),
'wood':(.62,.402,.202),'sapwood':(.76,.571,.32),'ring':(.49,.295,.144),
'drywood':(.54,.425,.278),'dryring':(.38,.294,.19),'freshsplit':(.67,.48,.255),'drysplit':(.57,.447,.302),
'bamboo':(.30,.385,.115),'bamboo_light':(.51,.54,.216),'bamboo_node':(.26,.29,.079),
'bamboo_cut':(.70,.56,.274),'cavity':(.082,.067,.037),
'reed':(.50,.48,.20),'reedlight':(.63,.59,.283),'reedgreen':(.365,.428,.145),'reednode':(.36,.315,.112),
'fiber':(.70,.59,.335),'fiberlight':(.79,.686,.418),'fibershade':(.51,.403,.202),
'thatch':(.57,.465,.228),'thatchlight':(.69,.57,.31),'thatchshade':(.43,.342,.165),
'willow':(.30,.247,.11),'willowlight':(.43,.357,.16),'willow_dark':(.22,.172,.075),
'cord':(.30,.235,.105),'cordlight':(.43,.337,.155)
}
def rgba(col,m=1):
 return tuple(max(0,min(1,k*m)) for k in (C[col] if isinstance(col,str) else col))+(1,)
class Mesh:
 def __init__(self):self.v=[];self.c=[];self.f=[];self.flat=set()
 def point(self,p,col,shade=1):
  self.v.append(tuple(p));self.c.append(rgba(col,shade));return len(self.v)-1
 def tri(self,a,b,c,flat=False):
  if flat:self.flat.add(len(self.f))
  self.f.append((a,b,c))
 def bridge(self,A,B,flat=False,reverse=False):
  for i in range(len(A)):
   j=(i+1)%len(A)
   if reverse:self.tri(A[i],B[j],A[j],flat);self.tri(A[i],B[i],B[j],flat)
   else:self.tri(A[i],A[j],B[j],flat);self.tri(A[i],B[j],B[i],flat)
 def cap(self,R,center,col,reverse=False):
  c=self.point(center,col)
  for i in range(len(R)):
   j=(i+1)%len(R)
   self.tri(R[j],R[i],c,True) if reverse else self.tri(R[i],R[j],c,True)
 def create(self,name):
  # stable centered local X/Y and ground-aligned min Z
  lo=[min(p[k] for p in self.v) for k in range(3)];hi=[max(p[k] for p in self.v) for k in range(3)]
  v=[(x-(lo[0]+hi[0])/2,y-(lo[1]+hi[1])/2,z-lo[2]) for x,y,z in self.v]
  me=bpy.data.meshes.new(name+'_mesh');me.from_pydata(v,[],self.f);me.update()
  attr=me.color_attributes.new(name='Tint',type='BYTE_COLOR',domain='POINT')
  for a,c in zip(attr.data,self.c):a.color=c
  me.color_attributes.active_color=attr
  ob=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(ob);me.materials.append(MAT)
  for f in me.polygons:f.use_smooth=f.index not in self.flat
  return ob

def basis(yaw):
 return Vector((cos(yaw),sin(yaw),0)),Vector((-sin(yaw),cos(yaw),0)),Vector((0,0,1))
def rod(m,center,L,R,yaw,detail,rng,col='bark',taper=.90,hollow=False,node_count=0,kind='log',segments=None,elliptic=1):
 """Circular natural stock section with intentionally shallow dark inset in hollow cut end."""
 A,U,V=basis(yaw);center=Vector(center)
 n=segments or [64,32,16,10][detail]
 # Retain natural bark ridges with sparse asymmetric radial structure.
 ridge=[1+rng.uniform(-.035,.035)+((.07 if i%4 in [1,2] else -.065 if i%4==0 else .01) if kind=='log' and detail<2 else 0) for i in range(n)]
 phase=rng.uniform(0,2*pi);curve=rng.uniform(-.06,.06)*L
 stations=[(-.5,1,False),(.5,taper,False)]
 if node_count:
  for j in range(node_count):
   x=-.37+j*.74/max(1,node_count-1)
   stations.extend([(x-.014,1,False),(x,1.12,True),(x+.014,1,False)] if detail<2 else [(x,1.10,True)])
 elif detail<2:stations.extend([(q,1-.035*q,False) for q in [-.43,-.32,-.22,-.12,.02,.14,.28,.39,.45] if detail==0 or q in [-.32,-.12,.14,.39]])
 stations.sort();rings=[]
 barklight={'bark':'bark_ridge','dry_bark':'dry_ridge','bamboo':'bamboo_light','reed':'reedlight','willow':'willowlight'}.get(col,col)
 nodcol='bamboo_node' if kind=='bamboo' else 'reednode'
 for x,scale,nd in stations:
  r=R*(1+(taper-1)*(x+.5))*(scale if nd else 1)
  b=center+A*(x*L)+U*(curve*sin((x+.5)*pi+phase))
  ring=[]
  for j in range(n):
   t=2*pi*j/n+(.022*sin(x*8+j*.5) if kind=='log' and detail<2 else 0);cr=r*ridge[j]*(1+.02*sin(x*14+j*.7))
   color=nodcol if nd else barklight if (j%4==1 and detail<3) else 'bark_shade' if kind=='log' and j%4==0 and detail<2 else col
   ring.append(m.point(b+U*(cos(t)*cr)+V*(sin(t)*cr*elliptic),color,1+rng.uniform(-.05,.05)))
  rings.append((ring,b,r))
 for (prev,_,_),(cur,_,_) in zip(rings,rings[1:]):m.bridge(prev,cur)
 for end,(edge,b,r) in enumerate([rings[0],rings[-1]]):
  rev=end==0;last=edge
  if hollow and detail<2:
   # Exposed cut rim and shallow opaque end recess; no modeled interior tube.
   rim=[(.84,0,'bamboo_cut'),(.66,-.010,'cavity')] if kind=='bamboo' else [(.68,-.004,'cavity')]
   for frac,offset,color in rim:
    p=b+A*((-1 if rev else 1)*offset)
    q=[m.point(p+U*cos(2*pi*j/n)*r*frac+V*sin(2*pi*j/n)*r*frac*elliptic,color) for j in range(n)]
    m.bridge(last,q,True,rev);last=q
   m.cap(last,p,'cavity',rev)
  elif kind=='log':
   wood='drywood' if col=='dry_bark' else 'wood';line='dryring' if col=='dry_bark' else 'ring'
   cut=b+A*((-1 if rev else 1)*.0005)
   # Sparse, irregular radial growth bands are real geometry and vertex tint,
   # baked in the shared material; only the high tiers retain multiple rings.
   levels=[(.94,'sapwood'),(.87,line),(.84,wood),(.75,line),(.72,wood),(.62,line),(.59,wood),(.44,line),(.41,wood),(.30,line),(.27,wood)] if detail==0 else ([(.92,'sapwood'),(.78,line),(.73,wood),(.56,line),(.51,wood),(.33,line),(.28,wood)] if detail==1 else [(.85,wood)])
   for frac,color in levels:
    q=[m.point(cut+U*cos(2*pi*j/n)*r*frac*(1+.025*cos(j*1.9))+V*sin(2*pi*j/n)*r*frac*elliptic,color) for j in range(n)]
    m.bridge(last,q,True,rev);last=q
   m.cap(last,cut,wood,rev)
  else:m.cap(last,b,'fiberlight' if kind=='fiber' else 'reedlight' if kind=='reed' else 'bamboo_cut' if kind=='bamboo' else 'wood',rev)

def wedge(m,center,L,R,yaw,roll,detail,rng,dry=False):
 """Split wood sector, natural angular split faces and bark retained on outer arc."""
 A,U,V=basis(yaw);center=Vector(center)
 E=[(0,0)]
 steps=[12,7,4,3][detail]
 opening=pi*.88
 for j in range(steps+1):
  theta=roll-opening/2+opening*j/steps
  rr=R*(1+rng.uniform(-.09,.09));E.append((rr*cos(theta),rr*sin(theta)))
 # polygon centroid; rest each log onto approximate lower face in final pack.
 n=len(E);long_stations=[(-.5,1),(.5,.8)] if detail>=2 else [(-.5,1),(-.23,1.025),(.08,.96),(.30,.92),(.5,.87)]
 rings=[]
 for x,sc in long_stations:
  b=center+A*L*x
  rings.append([(b+U*a*sc+V*z*sc) for a,z in E])
 # Separate strip vertices for actual flat split faces versus dark bark arc.
 colors=['drysplit' if dry else 'freshsplit']+['dry_bark' if dry else 'wet_bark']*(n-2)+['drysplit' if dry else 'freshsplit']
 for j in range(n):
  k=(j+1)%n;color=colors[j]
  # Fine longitudinal strips across split faces and bark arc give visible wood
  # fibres and irregular natural ridge shading while retaining one material.
  cuts=([0,.18,.25,.43,.52,.78,1] if j in [0,n-1] else [0,.34,.48,1]) if detail==0 else ([0,.28,.38,.70,1] if j in [0,n-1] else [0,.42,1]) if detail==1 else [0,1]
  for z0,z1 in zip(cuts,cuts[1:]):
   pair=[];strip=(.79 if round(z0*100)%5==3 else 1.15 if round(z0*100)%3==1 else 1)
   for i in range(len(rings)):
    light=strip*(1+rng.uniform(-.07,.07))
    pair.append((m.point(rings[i][j].lerp(rings[i][k],z0),color,light),m.point(rings[i][j].lerp(rings[i][k],z1),color,light*.94)))
   for a,b in zip(pair,pair[1:]):m.tri(a[0],a[1],b[1],True);m.tri(a[0],b[1],b[0],True)
 # Close cut ends with contrasting growth-sector marks instead of fake cylinders.
 for end,poly in enumerate([rings[0],rings[-1]]):
  rev=end==0;color='drywood' if dry else 'sapwood';line='dryring' if dry else 'ring'
  # Center at tip, outer arc, inner growth bands. Each sector visibly flat.
  root=poly[0];axis_shift=A*((-1 if rev else 1)*.0002)
  last=[m.point(v+axis_shift,color) for v in poly[1:]]
  for fraction,tone in ([(.73,line),(.60,color),(.39,line),(.28,color)] if detail==0 else [(.59,line),(.45,color)] if detail==1 else []):
   q=[m.point(root+(v-root)*fraction+axis_shift,tone) for v in poly[1:]]
   for j in range(len(q)-1):
    if rev:m.tri(last[j],q[j+1],last[j+1],True);m.tri(last[j],q[j],q[j+1],True)
    else:m.tri(last[j],last[j+1],q[j+1],True);m.tri(last[j],q[j+1],q[j],True)
   last=q
  tip=m.point(root+axis_shift,color)
  for j in range(len(last)-1):
   if rev:m.tri(last[j],tip,last[j+1],True)
   else:m.tri(last[j],last[j+1],tip,True)
  if dry and detail<2:
   # Tiny dark radial checks on exposed cut face (appearance, not condition).
   e=poly[(len(poly)//2)];q=poly[len(poly)//2+1]
   hairline=A*((-1 if rev else 1)*.0005)
   a=m.point(root.lerp(e,.47)+hairline,'dryring')
   b=m.point(root.lerp(e,.94)+hairline,'dryring')
   c=m.point(root.lerp(e.lerp(q,.095),.91)+hairline,'dryring')
   m.tri(a,c,b,True) if rev else m.tri(a,b,c,True)

def branch(m,pts,r,detail,color,rng,flatten=1.0):
 n=[10,7,5,4][detail];R=[]
 for i,p in enumerate(pts):
  p=Vector(p);T=Vector(pts[min(i+1,len(pts)-1)])-Vector(pts[max(i-1,0)])
  T.normalize();U=T.cross(Vector((0,0,1)))
  if U.length<.001:U=T.cross(Vector((0,1,0)))
  U.normalize();V=T.cross(U)
  rad=r*(1-.60*i/max(1,len(pts)-1))
  R.append([m.point(p+U*cos(2*pi*j/n)*rad+V*sin(2*pi*j/n)*rad*flatten,color,1+rng.uniform(-.10,.10)) for j in range(n)])
 for a,b in zip(R,R[1:]):m.bridge(a,b)
 m.cap(R[0],pts[0],'wood',True);m.cap(R[-1],pts[-1],'wood')

def tie(m,x,cy,cz,ry,rz,detail):
 # Closed exterior fibre binding around stock only; no separate ledger item.
 n=[24,16,10,8][detail];w=[.010,.010,.012,.014][detail];t=.003
 R=[]
 for j in range(n):
  a=2*pi*j/n;rad=Vector((0,cos(a),sin(a)));ctr=Vector((x,cy+cos(a)*ry,cz+sin(a)*rz))
  R.append([m.point(ctr+Vector((w/2*s,0,0))+rad*t*q,'cordlight' if j%3==0 else 'cord') for s,q in [(-1,-1),(1,-1),(1,1),(-1,1)]])
 for j in range(n):m.bridge(R[j],R[(j+1)%n],True)

def create_shape(kind,detail,seed):
 rng=random.Random(seed);m=Mesh()
 if kind=='oak':
  rod(m,(0,0,.18),1.16,.177,.04,detail,rng,'bark',taper=.86)
  # A single broken cut stump on the log, no second primary.
  if detail<2:branch(m,[(.21,.025,.26),(.24,.068,.38),(.28,.09,.45)],.055,detail,'bark',rng)
 elif kind in ('green','dry'):
  dry=kind=='dry';n=[9,7,6,5][detail] if dry else [7,6,5,4][detail]
  for i in range(n):
   if dry: y=(i%3-1)*.145;z=.09+(i//3)*.124; x=(i%2)*.036; yaw=.02*(i%3-1);R=.105+.009*(i%2);L=.65+rng.uniform(-.035,.08); roll=pi/2 if i%2==0 else pi*1.47
   else:y=(i%3-1)*.185;z=.115+i//3*.115;x=rng.uniform(-.08,.08);yaw=rng.uniform(-.30,.30);R=.125+rng.uniform(-.015,.02);L=.72+rng.uniform(-.09,.12);roll=rng.uniform(.3,2*pi)
   wedge(m,(x,y,z),L,R,yaw,roll,detail,rng,dry)
 elif kind=='bamboo':
  n=[7,5,4,4][detail]
  for i in range(n):
   y=(i%3-1)*.095;z=.045+i//3*.085
   rod(m,(rng.uniform(-.09,.09),y,z),1.45+rng.uniform(-.12,.2),.043+rng.uniform(-.004,.006),rng.uniform(-.045,.045),detail,rng,'bamboo' if i%3 else 'bamboo_light',taper=.87,hollow=True,node_count=5 if detail==0 else 4 if detail==1 else 3,kind='bamboo',segments=[20,10,8,6][detail])
  if detail<3:tie(m,-.41,0,.09,.151,.103,detail);tie(m,.40,0,.09,.151,.103,detail)
 elif kind=='reed':
  n=[36,16,10,8][detail]
  for i in range(n):
   row_size=[7,6,5,4][detail]; y=(i%row_size-(row_size-1)/2)*(.020 if detail<2 else .027 if detail==2 else .034)+rng.uniform(-.005,.005);z=.012+i//row_size*(.025 if detail<2 else .042)
   rod(m,(rng.uniform(-.065,.065),y,z),.79+rng.uniform(-.1,.15),(.009 if detail<2 else .012 if detail==2 else .015)+rng.uniform(-.002,.002),rng.uniform(-.06,.06),detail,rng,['reed','reedgreen','reedlight'][i%3],taper=.79,hollow=True,node_count=2 if detail<2 else 1,kind='reed',segments=[9,6,5,4][detail])
  if detail<3:tie(m,-.18,0,.053,.08,.062,detail)
 elif kind=='fiber':
  n=[46,24,14,10][detail]
  for i in range(n):
   y=(2*(i%7)/6-1)*.12+rng.uniform(-.008,.008);z=.015+(i%5)*.013;L=.43+rng.uniform(-.08,.12);phase=rng.uniform(-.02,.02)
   pts=[(-L/2,y,z),( -L*.25,y+phase,z+.005),(0,y*.62,z+.012),(L*.25,y+phase,z),(L/2,y*1.15,z-.006)]
   branch(m,pts,.007+rng.uniform(-.002,.002),detail,['fiber','fiberlight','fibershade'][i%3],rng,.35)
  if detail<3:tie(m,0,0,.047,.085,.045,detail)
 elif kind=='thatch':
  # Low profile terrace of tightly layered, aligned dry hollow stems.
  n=[52,24,16,10][detail]
  for i in range(n):
   row=i%13 if detail==0 else i%12 if detail==1 else i%8 if detail==2 else i%5
   row_size=13 if detail==0 else 12 if detail==1 else 8 if detail==2 else 5
   y=(row-(row_size-1)/2)*(.034 if detail<=1 else .055 if detail==2 else .083);z=.022+(i//row_size)*(.030 if detail<=1 else .045 if detail==2 else .065)
   rad=.018 if detail<=1 else .026 if detail==2 else .035
   rod(m,(rng.uniform(-.05,.05),y,z),.82+rng.uniform(-.05,.11),rad,rng.uniform(-.025,.025),detail,rng,['thatch','thatchlight','thatchshade'][i%3],taper=.82,hollow=True,node_count=0,kind='reed',segments=[8,6,6,6][detail],elliptic=.8)
  if detail<3:tie(m,-.23,0,.063,.246,.068,detail);tie(m,.22,0,.063,.246,.068,detail)
 elif kind=='willow':
  n=[24,14,10,8][detail]
  for i in range(n):
   y=(2*(i%7)/6-1)*.12+rng.uniform(-.02,.02);z=.012+(i%4)*.024;L=.62+rng.uniform(-.13,.17);bend=rng.uniform(-.035,.035);color=['willow','willowlight','willow_dark'][i%3]
   pts=[(-L/2,y,z),(-L*.24,y+bend,z+.012),(0,y*.83,z+.027),(L*.27,y-bend,z+.018),(L/2,y+bend,z+.046)]
   branch(m,pts,.009+rng.uniform(-.003,.003),detail,color,rng)
   if i%3==0 and detail<2:
    q=pts[2];branch(m,[q,(q[0]+L*.16,q[1]+.029,q[2]+.022),(q[0]+L*.32,q[1]+.064,q[2]+.041)],.004,detail,color,rng)
  if detail<3:tie(m,-.16,0,.065,.110,.06,detail)
 else:raise ValueError(kind)
 return m

manifest=[];groups={}
for a in ROWS:
 tiers={};obs=[]
 for d,tier in enumerate(['MASTER','R0','R1','R2']):
  # Stable structural seeds per asset; LODs use same archetype proportions.
  m=create_shape(a['shape'],d,int(a['id'][-6:])*9823)
  ob=m.create(a['id']+'_'+tier+'_MAIN');ob['stable_id']=a['id'];ob['asset_id']=a['id'];ob['tier']=tier;ob['resource_id']=a['resource_id'];ob['visual_status']='Exterior stock representation only; no units, ownership, active placement, or behavior.'
  obs.append(ob)
 # Align all mesh bounds to the same R0 stock volume without moving ground
 # origin. LODs are different representative pieces, not inventory counts.
 ref=obs[1]
 target=[max(v.co[k] for v in ref.data.vertices)-min(v.co[k] for v in ref.data.vertices) for k in range(3)]
 for ob in obs:
  dims=[max(v.co[k] for v in ob.data.vertices)-min(v.co[k] for v in ob.data.vertices) for k in range(3)]
  for v in ob.data.vertices:
   for k in range(3):v.co[k]*=target[k]/dims[k]
  ob.data.update()
  tiers[ob['tier']]={'MAIN':{'triangles':len(ob.data.polygons),'verts':len(ob.data.vertices),'bounds_m':target}}
 groups[a['id']]=obs
 manifest.append({**a,'tiers':tiers,'material_count':1,'texture_bytes':0,'resource_behavior':'No changes; canonical recipe references only. Quantity display does not create or consume stock.'})
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';sh=scene.display.shading;sh.light='STUDIO';sh.color_type='VERTEX';sh.show_shadows=True;sh.show_cavity=True;sh.cavity_type='BOTH';sh.show_object_outline=False
scene.render.resolution_x=400;scene.render.resolution_y=400;scene.render.resolution_percentage=100;scene.render.film_transparent=True
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
for a in manifest:
 aid=a['id']
 for tier in ['R0','R1','R2']:
  points=[]
  for b,obs in groups.items():
   for ob in obs:
    ob.hide_render=not(b==aid and ob['tier']==tier)
    if not ob.hide_render:points.extend(v.co.copy() for v in ob.data.vertices)
  lo=Vector([min(v[k] for v in points) for k in range(3)]);hi=Vector([max(v[k] for v in points) for k in range(3)])
  focus=(lo+hi)/2;ext=max(hi-lo);cam.location=focus+Vector((.95,.90,1.02))*ext*2.5
  cam.rotation_euler=(focus-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=ext*1.40;cam.data.clip_start=.0004;cam.data.clip_end=30
  scene.render.filepath=str(OUT/(aid+'_'+tier+'.png'));bpy.ops.render.render(write_still=True)
for aid,obs in groups.items():
 for ob in obs:ob.hide_render=False;ob.hide_set(not(aid==manifest[0]['id'] and ob['tier']=='R0'))
blend=OUT/'Early_Timber_Fiber_001.blend';bpy.ops.wm.save_as_mainfile(filepath=str(blend),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for obs in groups.values():
 for ob in obs:
  if ob['tier']!='MASTER':ob.hide_set(False);ob.select_set(True)
glb=OUT/'Early_Timber_Fiber_001.glb';bpy.ops.export_scene.gltf(filepath=str(glb),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
(OUT/'manifest.json').write_text(json.dumps({'batch':'early_timber_fiber_001','asset_count':len(manifest),'blender':bpy.app.version_string,'assets':manifest,'blend_sha256':hashlib.sha256(blend.read_bytes()).hexdigest(),'glb_sha256':hashlib.sha256(glb.read_bytes()).hexdigest()},indent=2)+'\n')
