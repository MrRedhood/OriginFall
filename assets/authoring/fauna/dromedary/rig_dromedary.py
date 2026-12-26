"""Original dromedary quadruped skin and in-place locomotion / behavior clips.
All art and animation authoring only; no gameplay logic.
"""
import bpy, math,sys,json
from pathlib import Path
from mathutils import Vector,Quaternion
from math import sin,cos,pi
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000021';title='Dromedary';scene=bpy.context.scene;scene.render.fps=24;S=1.0
meshes=[bpy.data.objects[aid+'_'+lod] for lod in ('MASTER','HQ','R0','R1')]
arm=bpy.data.armatures.new(title+' skeleton');rig=bpy.data.objects.new(aid+'_RIG',arm);scene.collection.objects.link(rig);rig.show_in_front=True
bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);bpy.context.view_layer.objects.active=rig;bpy.ops.object.mode_set(mode='EDIT');bones={}
def morph(p):
 x,y,z=p
 def sm(q):
  q=max(0,min(1,q));return q*q*(3-2*q)
 t=sm((-y-1.05)/.60)*sm((z-1.55)/.60)
 return Vector((x,y+.025*t,z+.265*t))
def unmorph(p):
 # Fixed point inverse for the small monotonic neck deformation; clamp base region.
 q=p.copy()
 for _ in range(16):q=p-(morph(q)-q)
 return q
def bone(n,h,t,parent=None):
 b=arm.edit_bones.new(n);b.head=morph(h)*S;b.tail=morph(t)*S
 if parent:b.parent=arm.edit_bones[parent]
 bones[n]=(morph(h),morph(t));return b
bone('root',(0,.06,1.64),(0,.06,1.94)).use_deform=False
bone('pelvis',(0,.86,1.63),(0,.38,1.64),'root')
bone('spine',(0,.38,1.64),(0,.02,1.65),'pelvis')
bone('chest',(0,.02,1.65),(0,-.83,1.69),'spine')
bone('neckA',(0,-.83,1.69),(0,-1.13,1.77),'chest')
bone('neckB',(0,-1.13,1.77),(0,-1.45,2.02),'neckA')
bone('neckC',(0,-1.45,2.02),(0,-1.56,2.27),'neckB')
bone('neckD',(0,-1.56,2.27),(0,-1.66,2.47),'neckC')
bone('head',(0,-1.66,2.47),(0,-2.13,2.268),'neckD')
bone('jaw',(0,-1.72,2.36),(0,-2.135,2.23),'head')
bone('tailA',(0,1.18,1.63),(0,1.33,1.19),'pelvis')
bone('tailB',(0,1.33,1.19),(0,1.38,.72),'tailA')
bone('tailC',(0,1.38,.72),(0,1.39,.53),'tailB')
for k,sign in [('L',1),('R',-1)]:
 bone('ear'+k,(sign*.103,-1.55,2.55),(sign*.181,-1.47,2.71),'head')
 for name,points,parent in [('front',[(sign*.18,-.78,1.68),(sign*.282,-.83,.76),(sign*.285,-.85,.14),(sign*.285,-1.01,.06)],'chest'),('hind',[(sign*.19,.86,1.63),(sign*.297,.94,.55),(sign*.30,.89,.14),(sign*.30,.72,.06)],'pelvis')]:
  prefix=name+k;bone(prefix+'Upper',points[0],points[1],parent);bone(prefix+'Lower',points[1],points[2],prefix+'Upper');bone(prefix+'Paw',points[2],points[3],prefix+'Lower')
bpy.ops.object.mode_set(mode='OBJECT')
def smooth(t):
 t=max(0,min(1,t));return t*t*(3-2*t)
def blend(a,b,t):return {k:(1-t)*a.get(k,0)+t*b.get(k,0) for k in a.keys()|b.keys()}
def nearest_segments(p,keys):
 vals=[]
 for key in keys:
  a,b=bones[key];v=b-a;t=max(0,min(1,(p-a).dot(v)/v.length_squared))
  dist=(p-(a+v*t)).length;vals.append((dist,key))
 vals.sort();a,b=vals[:2];g=math.exp(-max(0,b[0]-a[0])/.085);return {a[1]:1/(1+g),b[1]:g/(1+g)}
def weights(p,region):
 p=unmorph(p/S);x,y,z=p
 if region=='head':return {'head':1}
 w=blend({'pelvis':1},{'spine':1},smooth((.84-y)/.64));w=blend(w,{'chest':1},smooth((.26-y)/.91))
 # Hump remains rigidly integrated with upper torso; smooth along length.
 if y>1.18 and z<1.66 and abs(x)<.11:
  q=nearest_segments(p,['tailA','tailB','tailC']);return blend(w,q,smooth((y-1.18)/.14))
 if y<-1.72:
  return blend({'head':1},{'jaw':1},smooth((2.30-z)/.10)*smooth((-1.72-y)/.25)*smooth((y+2.23)/.07))
 if y<-.84 and z>1.48:
  q=blend({'neckA':1},{'neckB':1},smooth((-1.03-y)/.29));q=blend(q,{'neckC':1},smooth((z-1.91)/.32)*smooth((-1.23-y)/.27));q=blend(q,{'neckD':1},smooth((z-2.15)/.30));q=blend(q,{'head':1},smooth((z-2.35)/.16)*smooth((-1.52-y)/.18))
  w=blend(w,q,smooth((-.84-y)/.34)*smooth((z-1.45)/.26))
 if z>2.48 and -1.63<y<-1.40 and .08<abs(x)<.22:
  e=smooth((z-2.52)/.19)*smooth((abs(x)-.09)/.13)*smooth((y+1.63)/.11)*smooth((-1.40-y)/.08)
  return blend({'head':1},{'ear'+('L' if x>0 else 'R'):1},e)
 if z>2.42 and y<-1.56:w=blend(w,{'head':1},smooth((z-2.40)/.13)*smooth((-1.56-y)/.18))
 if z<1.68 and abs(x)>.08 and -1.24<y<-.42 and (z<.65 or y>-1.08):
  side='L' if x>0 else 'R';keys=['front'+side+s for s in ('Upper','Lower','Paw')];q=nearest_segments(p,keys)
  return blend(w,q,1.0 if z<.87 and abs(x)>.105 else smooth((abs(x)-.075)/.22)*smooth((1.78-z)/.68))
 if z<1.67 and abs(x)>.08 and y>.36:
  side='L' if x>0 else 'R';keys=['hind'+side+s for s in ('Upper','Lower','Paw')];q=nearest_segments(p,keys)
  return blend(w,q,smooth((abs(x)-.075)/.10)*smooth((1.40-z)/.39)*smooth((y-.33)/.12))
 return w
for o in meshes:
 o.hide_set(False);o.hide_render=False;reg={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')};regions=[next((reg[g.group] for g in v.groups if g.group in reg),'body') for v in o.data.vertices]
 for g in list(o.vertex_groups):o.vertex_groups.remove(g)
 groups={k:o.vertex_groups.new(name=k) for k in bones if k!='root'}
 for v,region in zip(o.data.vertices,regions):
  w=weights(v.co,region);w={k:t for k,t in w.items() if t>1e-5};w=dict(sorted(w.items(),key=lambda a:-a[1])[:4]);total=sum(w.values());assert total>0
  for k,t in w.items():groups[k].add([v.index],t/total,'REPLACE')
 o.parent=rig;mod=o.modifiers.new('Dromedary skinning','ARMATURE');mod.object=rig;o['asset_id']=aid;o['lod']=o.name.rsplit('_',1)[1]
# Use anatomical world-space hinge vectors transformed into each rest basis.
axis={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((1,0,0)) for n in bones};side={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((0,0,1)) for n in bones};spread={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((0,1,0)) for n in bones}
clips=['idle','walk','fast_pace','run','graze_walk','alert','drink','chew','rest','rise','browse_high','listen','tail_swish','hurt','death']
def pose(name,t):
 cyc=t*2*pi;p={n:Vector((0,0,0)) for n in bones};height=0
 def a(n,v):p[n]+=axis[n]*v
 def s(n,v):p[n]+=side[n]*v
 def sp(n,v):p[n]+=spread[n]*v
 def neck(v):
  for j,k in enumerate(('neckA','neckB','neckC','neckD')):a(k,v*[.37,.30,.21,.12][j])
 def leg(k,h,dy,dz):
  A,B=bones[k+'Upper'];_,C=bones[k+'Lower'];v=B-A;w=C-B
  L1=math.hypot(v.y,v.z);L2=math.hypot(w.y,w.z);r1=math.atan2(v.z,v.y);r2=math.atan2(w.z,w.y);restbend=r2-r1
  while restbend>pi:restbend-=2*pi
  while restbend<-pi:restbend+=2*pi
  Y=C.y-A.y+dy;Z=C.z-A.z-h+dz;dist=math.hypot(Y,Z);clamp=max(abs(L1-L2)+.015,min(L1+L2-.014,dist));Y*=clamp/max(dist,1e-6);Z*=clamp/max(dist,1e-6)
  elbow=(1 if restbend>=0 else -1)*math.acos(max(-1,min(1,(clamp*clamp-L1*L1-L2*L2)/(2*L1*L2))))
  shoulder=math.atan2(Z,Y)-math.atan2(L2*sin(elbow),L1+L2*cos(elbow));th1=shoulder-r1;th2=elbow-restbend
  a(k+'Upper',th1);a(k+'Lower',th2);a(k+'Paw',-(th1+th2))
 pulse=sin(pi*t)**2;keys=['hindL','frontL','hindR','frontR']
 neck(.028*sin(cyc));a('head',.015*sin(cyc));s('earL',.13*sin(cyc));s('earR',-.11*sin(cyc+.8));s('tailA',.14*sin(cyc));s('tailB',.22*sin(cyc+.4));s('tailC',.27*sin(cyc+.8))
 if name in ('walk','fast_pace','run','graze_walk'):
  stride={'walk':.26,'fast_pace':.33,'run':.41,'graze_walk':.10}[name];lift={'walk':.06,'fast_pace':.10,'run':.18,'graze_walk':.04}[name]
  offsets={'walk':[0,.42,pi,pi+.42],'fast_pace':[0,.36,pi,pi+.36],'run':[0,2.4,.55,3.0],'graze_walk':[0,.55,pi,pi+.55]}[name]
  height=(-.06 if name=='run' else -.032)+.014*sin(cyc*2)
  for j,k in enumerate(keys):
   v=cyc+offsets[j];leg(k,height,stride*cos(v),lift*max(0,sin(v)))
  neck(.065*sin(cyc) if name=='run' else .035*sin(cyc));a('head',.04*sin(cyc+.5))
  if name=='graze_walk':a('neckA',.60);a('neckB',.31);a('neckC',.22);a('neckD',.10);a('head',-.12);a('jaw',.04+.03*sin(cyc*3))
 elif name=='drink':
  v=pulse;height=-.10*v
  for k in keys:leg(k,height,-.05*v if k.startswith('front') else .025*v,0)
  a('neckA',.81*v);a('neckB',.40*v);a('neckC',.25*v);a('neckD',.13*v);a('head',-.18*v)
 elif name=='alert':neck(-.17*pulse);a('head',-.12*pulse);s('head',.18*sin(cyc)*pulse)
 elif name=='chew':
  v=pulse;a('jaw',.085*sin(cyc*4)*v);s('jaw',.035*sin(cyc*4+.3)*v);a('head',.04*sin(cyc*2)*v);s('earL',.16*v)
 elif name=='browse_high':
  v=pulse;neck(-.26*v);a('head',-.20*v);a('jaw',.045*sin(cyc*4)*v);s('head',.17*sin(cyc)*v)
 elif name=='listen':neck(-.08*pulse);s('head',.30*sin(cyc)*pulse);s('earL',.31*sin(cyc+.8));s('earR',-.29*sin(cyc+.2))
 elif name in ('rest','rise'):
  # Bounded kneeling preview: forelegs fold first and body lowers; simplified in-place rig.
  v=smooth(t) if name=='rest' else 1-smooth(t);height=-.30*v;neck(.25*v);a('head',.09*v)
  for k in keys:leg(k,height,-.17*v if k.startswith('front') else .12*v,0)
 elif name=='tail_swish':
  v=pulse;s('tailA',.50*sin(cyc*2)*v);s('tailB',.68*sin(cyc*2+.4)*v);s('tailC',.74*sin(cyc*2+.8)*v)
 elif name=='hurt':
  height=-.028*pulse
  for k in keys:leg(k,height,.05*pulse if k=='frontL' else 0,.09*pulse if k=='frontL' else 0)
  neck(.08*pulse)
 elif name=='death':
  v=smooth(t);sp('root',1.48*v);height=-.19*v;neck(.12*v);a('jaw',.04*v)
  for k in keys:a(k+'Upper',.13*v);a(k+'Lower',-.15*v)
 return p,height

rig.animation_data_create()
for name in clips:
 duration={'walk':48,'fast_pace':32,'run':24,'graze_walk':64}.get(name,72)
 action=bpy.data.actions.new(name);rig.animation_data.action=action
 for f in range(1,duration+2,4):
  phase=(f-1)/duration;poses,h=pose(name,phase)
  for n,b in rig.pose.bones.items():
   b.rotation_mode='XYZ';b.rotation_euler=poses[n];b.location=(0,h*S,0) if n=='root' else (0,0,0);b.keyframe_insert('rotation_euler',frame=f,group=n);b.keyframe_insert('location',frame=f,group=n)
 body=meshes[2]
 for f in range(1,duration+2,4):
  scene.frame_set(f);bpy.context.view_layer.update();ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();mn=min((ev.matrix_world@v.co).z for v in me.vertices);ev.to_mesh_clear()
  rb=rig.pose.bones['root'];rb.location.y+=.006-mn;rb.keyframe_insert('location',frame=f,group='root')
 track=rig.animation_data.nla_tracks.new();track.name=name;track.strips.new(name,1,action);track.mute=True;rig.animation_data.action=None
for b in rig.pose.bones:b.rotation_euler=(0,0,0);b.location=(0,0,0)
scene.frame_set(1)
for o in meshes:o.hide_render=not o.name.endswith('MASTER');o.hide_set(not o.name.endswith('MASTER'))
bpy.ops.wm.save_as_mainfile(filepath=str(out/(title+'_rigged.blend')),compress=True)
for tr in rig.animation_data.nla_tracks:tr.mute=False
def export(tiers,name):
 bpy.ops.object.select_all(action='DESELECT')
 for o in meshes:o.hide_set(o.name.rsplit('_',1)[1] not in tiers);o.hide_render=o.hide_get();o.select_set(not o.hide_get())
 rig.hide_set(False);rig.select_set(True);bpy.context.view_layer.objects.active=rig
 bpy.ops.export_scene.gltf(filepath=str(out/name),export_format='GLB',use_selection=True,export_yup=True,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_animations=True,export_animation_mode='NLA_TRACKS',export_skins=True,export_cameras=False)
export(['R0','R1'],title+'_mobile.glb');export(['HQ'],title+'_HQ.glb')
print('RIG_EXPORT_OK',aid,len(arm.bones),clips,flush=True)
