"""OriginFall's ten named fictional magic art references. Original Blender source.
Only folio is a new physical primary; nine effect-only definitions plus one folio animation.
No runtime event, healing, farming, water, crafting, or mana state is implemented here.
"""
import bpy,json,pathlib,math
from mathutils import Vector
from math import pi,sin,cos
ROOT=pathlib.Path(__file__).resolve().parents[3]
rows=json.loads(pathlib.Path(__file__).with_name('magic_queue.json').read_text())
MAT={}
colors={'leather':(.15,.06,.025),'gold':(.70,.42,.105),'paper':(.79,.71,.50),'ink':(.086,.051,.025),'teal':(.055,.39,.33),'jade':(.15,.65,.28),'pale':(.63,.89,.56),'cyan':(.02,.50,.77),'ice':(.60,.81,.92),'violet':(.30,.15,.70),'amber':(.95,.41,.035),'rose':(.80,.18,.18),'silver':(.49,.67,.68),'darkgreen':(.04,.23,.11)}
def mat(k,em=False):
 name=k+'_light' if em else k
 if name in MAT:return MAT[name]
 m=bpy.data.materials.new(name);m.diffuse_color=(*colors[k],1);m.use_nodes=True;p=m.node_tree.nodes['Principled BSDF'];p.inputs['Base Color'].default_value=(*colors[k],1);p.inputs['Metallic'].default_value=.50 if k=='gold' else 0.03;p.inputs['Roughness'].default_value=.42 if em else .69
 if em:p.inputs['Emission Color'].default_value=(*colors[k],1);p.inputs['Emission Strength'].default_value=1.25
 MAT[name]=m;return m
def attach(o,k,em=False):o.data.materials.append(mat(k,em));return o
def box(p,d,k,em=False,rot=0,bevel=False):
 bpy.ops.mesh.primitive_cube_add(size=1,location=p,rotation=(0,0,rot));o=bpy.context.object;o.dimensions=d;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 if bevel:
  b=o.modifiers.new('Soft raised edges','BEVEL');b.width=min(d)*.18;b.segments=2;bpy.ops.object.modifier_apply(modifier=b.name)
 return attach(o,k,em)
def mesh(name,verts,faces,k,em=False):
 m=bpy.data.meshes.new(name);m.from_pydata(verts,[],faces);m.update();o=bpy.data.objects.new(name,m);bpy.context.collection.objects.link(o);return attach(o,k,em)
def gem(p,r,z,k,em=True):
 x,y,h=p
 v=[(x,y,h-z*.5),(x,y,h+z*.5)]+[(x+r*cos(i*pi/3),y+r*sin(i*pi/3),h) for i in range(6)]
 f=[(0,2+(i+1)%6,2+i) for i in range(6)]+[(1,2+i,2+(i+1)%6) for i in range(6)]
 return mesh('faceted light',v,f,k,em)
def ring(r,w,z,k,start=0,end=2*pi,n=20,vertical=False,em=True):
 n=n*2
 verts=[];faces=[]
 for i in range(n+1):
  a=start+(end-start)*i/n
  for v in [r-w/2,r+w/2]:
   verts.append((v*cos(a),z,v*sin(a)) if vertical else (v*cos(a),v*sin(a),z))
 for i in range(n):
  faces.append((2*i,2*i+1,2*i+3,2*i+2)) # double-sided PBR material
 return mesh('thin emissive band',verts,faces,k,em)
def ribbon(points,width,k,em=True):
 # Catmull-Rom interpolated low-cost ribbon, three segments per edge.
 orig=[Vector(p) for p in points];smooth=[]
 for i in range(len(orig)-1):
  p0=orig[max(0,i-1)];p1=orig[i];p2=orig[i+1];p3=orig[min(len(orig)-1,i+2)]
  for step in range(3):
   t=step/3;smooth.append(tuple(.5*((2*p1)+(-p0+p2)*t+(2*p0-5*p1+4*p2-p3)*t*t+(-p0+3*p1-3*p2+p3)*t*t*t)))
 smooth.append(tuple(orig[-1]));points=smooth
 verts=[]
 for i,(x,y,z) in enumerate(points):
  tang=Vector(points[min(i+1,len(points)-1)])-Vector(points[max(i-1,0)])
  perp=tang.cross(Vector((0,1,0))).normalized()*width*(1-.5*i/max(1,len(points)-1))
  if perp.length<1e-6:perp=Vector((width,0,0))
  verts.extend([(x+perp.x,y+perp.y,z+perp.z),(x-perp.x,y-perp.y,z-perp.z)])
 faces=[]
 for i in range(len(points)-1):faces.append((2*i,2*i+1,2*i+3,2*i+2))
 return mesh('tapered ribbon',verts,faces,k,em)
def leaf(p,size,angle,k,em=True):
 x,y,z=p
 v=[(0,0,0),(-size*.24,0,size*.38),(0,-size*.045,size*.52),(size*.24,0,size*.38),(0,0,size)]
 a=angle; vv=[(x+vx*cos(a)-vz*sin(a),y+vy,z+vx*sin(a)+vz*cos(a)) for vx,vy,vz in v]
 return mesh('leaf silhouette',vv,[(0,1,2),(0,2,3),(1,4,2),(2,4,3)],k,em)
def join(objects,name,origin=(0,0,0)):
 bpy.ops.object.select_all(action='DESELECT')
 for o in objects:o.select_set(True)
 bpy.context.view_layer.objects.active=objects[0];bpy.ops.object.join();o=bpy.context.object
 bpy.ops.object.transform_apply(location=False,rotation=True,scale=True);bpy.context.scene.cursor.location=origin;bpy.ops.object.origin_set(type='ORIGIN_CURSOR');o.name=name;o.data.name=name
 return o
def motion(o,kind,amp=1):
 # Explicit deterministic 2s preview animation, anonymous render-only clip.
 for f in [1,13,25,37,49]:
  q=(f-1)/48
  if kind=='turn':o.rotation_euler.z=2*pi*q*amp; o.keyframe_insert(data_path='rotation_euler',frame=f)
  elif kind=='pulse':
   s=1+amp*sin(2*pi*q);o.scale=(s,s,s);o.keyframe_insert(data_path='scale',frame=f)
  elif kind=='float':
   o.location.z=amp*sin(2*pi*q);o.keyframe_insert(data_path='location',frame=f);o.rotation_euler.y=.13*sin(2*pi*q);o.keyframe_insert(data_path='rotation_euler',frame=f)
  elif kind=='flow':
   o.location.z=amp*(1-cos(2*pi*q));o.keyframe_insert(data_path='location',frame=f)
  elif kind=='widen':
   s=.85+amp*(1-cos(2*pi*q));o.scale=(s,s,1);o.keyframe_insert(data_path='scale',frame=f)
 if o.animation_data and o.animation_data.action:
  o.animation_data.action.name=o.name+'_motion'
  for c in o.animation_data.action.fcurves:
   for k in c.keyframe_points:k.interpolation='LINEAR'
def root_empty(n):
 o=bpy.data.objects.new(n,None);bpy.context.collection.objects.link(o);o.empty_display_size=.2
 return o
def child(root,n,objs,anim=None,amp=1):
 o=join(objs,root.name+'_'+n)
 o.parent=root
 if anim:motion(o,anim,amp)
 return o
def folio(r1=False):
 # Book exterior: bound hide, dense pages and two visible abstract illuminated leaves.
 o=[box((0,0,.025),(.53,.37,.045),'leather',bevel=not r1),box((0,0,.060),(.49,.345,.037),'paper',bevel=not r1)]
 # Separate inclined page geometry with a gently raised central binding.
 for t in [-1,1]:
  x0=.014*t;x1=.235*t
  v=[(x0,-.161,.101),(x1,-.161,.083),(x1,.161,.083),(x0,.161,.101)]
  o.append(mesh('Parchment surface',v,[(0,1,2,3)] if t==1 else [(3,2,1,0)],'paper'))
  o.append(box((t*.125,0,.105),(.175,.298,.002),'gold'))
  o.append(box((t*.125,0,.108),(.165,.287,.003),'paper'))
  for j in range(3 if r1 else 7):
   y=.11-j*.031*(2 if r1 else 1)
   o.append(box((t*.13,y,.113),(.135-(j%3)*.023,.004,.002),'ink'))
  if not r1:
   for y in [-.13,.13]:
    for x in [t*.043,t*.207]:o.append(box((x,y,.115),(.026,.026,.005),'gold',rot=pi/4))
 o.append(box((0,0,.052),(.029,.37,.07),'leather',bevel=not r1))
 for y in [-.125,0,.125]:o.append(box((0,y,.086),(.041,.015,.012),'gold'))
 return o
def effect(i,root):
 if i==1:
  g=[gem((x,y,.17),.013,.052,'gold') for x,y in [(-.14,.08),(-.04,-.04),(.10,.085),(.16,-.082)]]
  child(root,'ILLUMINATION',g,'float',.035)
  child(root,'GLYPH',[ring(.081,.006,.14,'amber',0,pi*1.7,12),gem((0,0,.15),.026,.055,'amber')],'pulse',.12)
 elif i==2:
  child(root,'LEY_ORBIT',[ring(.55,.026,.20,'cyan',0,2*pi,24),ring(.42,.018,.47,'gold',0,pi*1.8,18)]+[gem((.55*cos(j*pi/3),.55*sin(j*pi/3),.20),.04,.13,'ice') for j in range(6)],'turn',1)
  child(root,'LEY_CROWN',[ring(.27,.018,.82,'cyan',0,2*pi,16),gem((0,0,.92),.06,.18,'gold')],'pulse',.15)
 elif i==3:
  child(root,'RESTORATION_ARCS',[ribbon([(t*.52,0,.16),(t*.64,0,.43),(t*.46,0,.76),(t*.20,0,1.02)],.033,'jade') for t in [-1,1]]+[gem((x,y,z),.04,.14,'pale') for x,y,z in [(-.3,0,.67),(.31,0,.67),(0,0,1.12)]],'float',.10)
  child(root,'RESTORATION_HALO',[ring(.48,.036,.075,'pale',0,2*pi,20)],'pulse',.14)
 elif i==4:
  child(root,'BLOOMS',[leaf((.36*cos(j*pi/3),.36*sin(j*pi/3),.18),.34,(-1)**j*.62,'jade') for j in range(6)]+[gem((.36*cos(j*pi/3),.36*sin(j*pi/3),.49),.035,.10,'gold') for j in range(6)],'float',.09)
  child(root,'CANOPY_SHIMMER',[ring(.54,.025,.055,'pale',pi*.1,pi*1.88,16)],'widen',.13)
 elif i==5:
  # Slender cyan motion ribbons and individual light droplets; no fluid simulation.
  child(root,'CURVED_STREAM',[ribbon([(-.38,0,.66),(-.22,0,.63),(-.04,0,.51),(.11,0,.31),(.18,0,.08)],.043,'cyan'),ribbon([(-.37,.02,.65),(-.21,.02,.62),(-.04,.02,.49),(.10,.02,.29),(.18,.02,.09)],.013,'ice')],'pulse',.06)
  child(root,'DROPLETS',[gem((-.11,0,.45),.024,.09,'ice'),gem((.11,0,.24),.027,.10,'ice'),gem((.24,0,.11),.030,.10,'cyan')],'flow',-.065)
  child(root,'RIPPLE',[ring(.18,.015,.025,'ice',0,2*pi,16),ring(.28,.010,.026,'cyan',0,pi*1.75,14)],'widen',.13)
 elif i==6:
  child(root,'RUNIC_GLYPHS',[box((x,y,z),(.038,.011,.005),'amber',True,rot=pi/4 if y>0 else -pi/4) for x,z in [(-.16,.083),(-.025,.083),(.16,.145)] for y in [-.012,.012]]+[gem((.16,0,.19),.018,.05,'gold')],'pulse',.11)
  child(root,'TOOL_ORBIT',[ring(.27,.021,.06,'gold',0,2*pi,18)],'turn',1)
 elif i==7:
  child(root,'WARD_RING',[ring(1.1,.045,.044,'cyan',j*pi/3+.04,(j+1)*pi/3-.04,5) for j in range(6)]+[gem((1.1*cos(j*pi/3),1.1*sin(j*pi/3),.15),.048,.22,'ice') for j in range(6)],'turn',1)
  child(root,'WARD_INNER',[ring(.87,.029,.035,'gold',0,2*pi,24)]+[box((.87*cos(j*pi/3),.87*sin(j*pi/3),.055),(.10,.032,.012),'gold',True,rot=j*pi/3+pi/4) for j in range(6)],'pulse',.035)
 elif i==8:
  # Abstract floating leaf-bodied spirit symbol, not a humanoid species or autonomous being.
  child(root,'GROVE_SPIRIT',[gem((0,0,.63),.13,.34,'pale')]+[leaf((t*.02,0,.55),.42,t*.88,'jade') for t in [-1,1]]+[leaf((0,.01,.37),.36,pi,'darkgreen',True),leaf((0,0,.43),.28,.14,'pale')]+[gem((t*.26,0,.48),.028,.10,'gold') for t in [-1,1]],'float',.12)
  child(root,'SPIRIT_WAKE',[ring(.28,.018,.07,'jade',0,pi*1.7,16)],'widen',.12)
 elif i==9:
  child(root,'ELIXIR_SHIMMER',[gem((x,0,.20),.028,.11,'violet') for x in [-.19,-.065,.065,.19]]+[gem((x,.06,.27),.018,.055,'amber') for x in [-.19,.065]],'float',.055)
  child(root,'RACK_GLOW',[ring(.28,.018,.035,'violet',0,pi*1.8,20)],'pulse',.15)
 elif i==10:
  child(root,'SURGE_PULSE',[ring(.40,.054,.035,'amber',0,2*pi,16),ring(.66,.03,.040,'rose',0,2*pi,20)]+[gem((.57*cos(j*pi/3),.57*sin(j*pi/3),.23),.045,.20,'violet') for j in range(6)],'widen',.32)
  child(root,'SURGE_RAYS',[ribbon([(0,0,.14),(.11*cos(a),.11*sin(a),.36),(.29*cos(a),.29*sin(a),.58)],.035,'amber') for a in [0,pi*.5,pi,pi*1.5]],'float',.10)
 else:raise ValueError(i)
def stats(o):
 o.data.calc_loop_triangles()
 return len(o.data.loop_triangles)
def export(objs,filename,animated):
 bpy.ops.object.select_all(action='DESELECT')
 for o in objs:o.select_set(True)
 bpy.ops.export_scene.gltf(filepath=str(ROOT/filename),export_format='GLB',use_selection=True,export_animations=animated,export_animation_mode='SCENE',export_frame_range=True,export_force_sampling=True,export_apply=True)
def main():
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 sc=bpy.context.scene;sc.render.fps=24;sc.frame_start=1;sc.frame_end=49
 rec=[]
 for row in rows:
  i=int(row['queue_id'][-3:]);r=dict(row);r['source']='assets/blender/magic/OriginFall_Magic_Visuals.blend'
  if i==1:
   props=[];r['primary']={'id':row['primary_id'],'pack':'assets/runtime/magic/Illuminated_Research_Folio.glb','lod_nodes':{},'triangles':{}}
   for t in [0,1]:
    label='R'+str(t);o=join(folio(t==1),row['primary_id']+'_'+label);props.append(o);r['primary']['lod_nodes'][label]=[o.name];r['primary']['triangles'][label]=stats(o)
   export(props,r['primary']['pack'],False)
   for j,o in enumerate(props):o.location=(0,-2.8-j*.8,0);o.hide_render=(j==1);o.hide_set(j==1)
  root=root_empty(row['effect_id']);effect(i,root)
  sc.frame_set(1)
  children=list(root.children);r['effect']={'id':row['effect_id'],'root':root.name,'pack':'assets/runtime/magic/'+row['effect_id']+'.glb','mesh_nodes':[o.name for o in children],'triangles':sum(stats(o) for o in children),'materials': sorted({m.name for o in children for m in o.data.materials}),'duration_seconds':2.0,'animated_nodes':[o.name for o in children if o.animation_data],'activation_policy':'preview / asset reference only; native triggers not connected','composition':'place relative to verified visual anchor; cosmetic effect, no authoritative state changes'}
  assert r['effect']['triangles']<=750,r
  export([root]+children,r['effect']['pack'],True)
  root.location=((i-1)%5*3.2,(i-1)//5*3.2,0);rec.append(r)
  print('MAGIC_EXPORTED',r['effect_id'],r['effect']['triangles'],flush=True)
 sc.frame_set(13)
 bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'assets/blender/magic/OriginFall_Magic_Visuals.blend'))
 (ROOT/'docs/assets/magic_visuals_manifest.json').write_text(json.dumps({'schema':1,'records':rec},indent=2)+'\n')
if __name__=='__main__':main()
