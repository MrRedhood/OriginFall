"""Original domesticgoat quadruped skin and in-place locomotion / behavior clips.
All art and animation authoring only; no gameplay logic.
"""
import bpy, math,sys,json
from pathlib import Path
from mathutils import Vector,Quaternion
from math import sin,cos,pi
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='PAN-000052';title='DomesticGoat';scene=bpy.context.scene;scene.render.fps=24;S=0.48
meshes=[bpy.data.objects[aid+'_'+lod] for lod in ('MASTER','HQ','R0','R1')]
arm=bpy.data.armatures.new(title+' skeleton');rig=bpy.data.objects.new(aid+'_RIG',arm);scene.collection.objects.link(rig);rig.show_in_front=True
bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);bpy.context.view_layer.objects.active=rig;bpy.ops.object.mode_set(mode='EDIT');bones={}
def bone(n,h,t,parent=None):
 b=arm.edit_bones.new(n);b.head=Vector(h)*S;b.tail=Vector(t)*S
 if parent:b.parent=arm.edit_bones[parent]
 bones[n]=(Vector(h),Vector(t));return b
bone('root',(0,.08,1.36),(0,.08,1.66)).use_deform=False
bone('pelvis',(0,.88,1.28),(0,.45,1.35),'root')
bone('spine',(0,.45,1.35),(0,.02,1.39),'pelvis')
bone('chest',(0,.02,1.39),(0,-.65,1.47),'spine')
bone('neckA',(0,-.65,1.47),(0,-.91,1.49),'chest')
bone('neckB',(0,-.91,1.49),(0,-1.12,1.56),'neckA')
bone('neckC',(0,-1.12,1.56),(0,-1.28,1.61),'neckB')
bone('head',(0,-1.28,1.61),(0,-1.625,1.407),'neckC')
bone('tailA',(0,1.00,1.28),(0,1.085,1.34),'pelvis')
bone('tailB',(0,1.085,1.34),(0,1.15,1.42),'tailA')
bone('tailC',(0,1.15,1.42),(0,1.176,1.48),'tailB')
for k,sign in [('L',1),('R',-1)]:
 bone('ear'+k,(sign*.115,-1.155,1.63),(sign*.286,-1.06,1.775),'head')
 for name,points,parent in [('front',[(sign*.31,-.60,1.39),(sign*.321,-.65,.67),(sign*.327,-.66,.14),(sign*.327,-.71,.066)],'chest'),('hind',[(sign*.29,.86,1.32),(sign*.328,.92,.52),(sign*.328,.91,.14),(sign*.328,.87,.066)],'pelvis')]:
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
 vals.sort();small=vals[0][0]
 ww={key:math.exp(-(dist-small)/.095) for dist,key in vals}
 total=sum(ww.values());return {key:w/total for key,w in ww.items()}

def weights(p,region):
 p=p/S;x,y,z=p
 if region=='head':return {'head':1}
 w=blend({'pelvis':1},{'spine':1},smooth((.87-y)/.65));w=blend(w,{'chest':1},smooth((.26-y)/.83))
 if y>1.02 and z>1.25 and abs(x)<.16:
  q=nearest_segments(p,['tailA','tailB','tailC']);return blend(w,q,smooth((y-1.02)/.13))
 # Continuous neck-to-head weighting prevents neck/ear hard-boundary stretch.
 q=blend({'neckA':1},{'neckB':1},smooth((-.74-y)/.35));q=blend(q,{'neckC':1},smooth((-.97-y)/.29));q=blend(q,{'head':1},max(smooth((-1.04-y)/.25),smooth((z-1.33)/.46)*smooth((-.75-y)/.35)))
 w=blend(w,q,smooth((-.48-y)/.46)*smooth((z-.83)/.35))
 # Rigid horn apex and skull transition gradually across the neck; broad ears flex.
 w=blend(w,{'head':1},max(smooth((-1.09-y)/.28),smooth((z-1.48)/.35)*smooth((-.66-y)/.35)))
 ear=smooth((abs(x)-.10)/.12)*smooth((.40-abs(x))/.11)*smooth((-1.00-y)/.12)*smooth((y+1.30)/.12)*smooth((z-1.49)/.16)*smooth((1.91-z)/.16)
 w=blend(w,{'ear'+('L' if x>0 else 'R'):1},ear*.70)
 if z<1.50 and abs(x)>.035 and -1.12<y<-.20:
  side='L' if x>0 else 'R';keys=['front'+side+s for s in ('Upper','Lower','Paw')];q=nearest_segments(p,keys)
  return blend(w,q,smooth((abs(x)-.035)/.25)*smooth((1.50-z)/.74)*smooth((-.20-y)/.30)*smooth((y+1.12)/.30))
 if z<1.42 and abs(x)>.04 and y>-.03:
  side='L' if x>0 else 'R';keys=['hind'+side+s for s in ('Upper','Lower','Paw')];q=nearest_segments(p,keys)
  return blend(w,q,max(smooth((.86-z)/.42)*smooth((y-.03)/.20),smooth((abs(x)-.04)/.24)*smooth((1.48-z)/.68)*smooth((y+.03)/.35)))
 return w
for o in meshes:
 o.hide_set(False);o.hide_render=False;reg={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')};regions=[next((reg[g.group] for g in v.groups if g.group in reg),'body') for v in o.data.vertices]
 for g in list(o.vertex_groups):o.vertex_groups.remove(g)
 groups={k:o.vertex_groups.new(name=k) for k in bones if k!='root'}
 for v,region in zip(o.data.vertices,regions):
  w=weights(v.co,region);w={k:t for k,t in w.items() if t>1e-5};w=dict(sorted(w.items(),key=lambda a:-a[1])[:4]);total=sum(w.values());assert total>0
  for k,t in w.items():groups[k].add([v.index],t/total,'REPLACE')
 o.parent=rig;mod=o.modifiers.new('DomesticGoat skinning','ARMATURE');mod.object=rig;o['asset_id']=aid;o['lod']=o.name.rsplit('_',1)[1]
# Use anatomical world-space hinge vectors transformed into each rest basis.
axis={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((1,0,0)) for n in bones};side={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((0,0,1)) for n in bones};spread={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((0,1,0)) for n in bones}
clips=['idle','walk','trot','run','graze_walk','alert','drink','ledge_step','rest','rise','climb_step','listen','hop','hurt','death']
def pose(name,t):
 cyc=t*2*pi;p={n:Vector((0,0,0)) for n in bones};height=0
 def a(n,v):p[n]+=axis[n]*v
 def s(n,v):p[n]+=side[n]*v
 def sp(n,v):p[n]+=spread[n]*v
 def neck(v):
  for j,k in enumerate(('neckA','neckB','neckC')):a(k,v*[.47,.33,.20][j])
 def leg(k,h,dy,dz):
  A,B=bones[k+'Upper'];_,C=bones[k+'Lower'];v=B-A;w=C-B
  L1=math.hypot(v.y,v.z);L2=math.hypot(w.y,w.z);r1=math.atan2(v.z,v.y);r2=math.atan2(w.z,w.y);restbend=r2-r1
  while restbend>pi:restbend-=2*pi
  while restbend<-pi:restbend+=2*pi
  Y=C.y-A.y+dy;Z=C.z-A.z-h+dz
  dist=math.hypot(Y,Z);clamp=max(abs(L1-L2)+.014,min(L1+L2-.012,dist));Y*=clamp/max(dist,1e-6);Z*=clamp/max(dist,1e-6)
  elbow=(1 if restbend>=0 else -1)*math.acos(max(-1,min(1,(clamp*clamp-L1*L1-L2*L2)/(2*L1*L2))))
  shoulder=math.atan2(Z,Y)-math.atan2(L2*sin(elbow),L1+L2*cos(elbow));th1=shoulder-r1;th2=elbow-restbend
  a(k+'Upper',th1);a(k+'Lower',th2);a(k+'Paw',-(th1+th2))
 pulse=sin(pi*t)**2;keys=['hindL','frontL','hindR','frontR']
 neck(.035*sin(cyc));a('head',.025*sin(cyc));s('earL',.14*sin(cyc));s('earR',-.11*sin(cyc+.8));s('tailA',.18*sin(cyc));s('tailB',.27*sin(cyc+.4));s('tailC',.32*sin(cyc+.8))
 if name in ('walk','trot','run','graze_walk'):
  stride={'walk':.16,'trot':.22,'run':.20,'graze_walk':.09}[name];lift={'walk':.055,'trot':.10,'run':.10,'graze_walk':.045}[name]
  offsets={'walk':[0,pi*.5,pi,pi*1.5],'trot':[0,pi,pi,0],'run':[0,2.4,.55,3.0],'graze_walk':[0,pi*.5,pi,pi*1.5]}[name]
  height=(-.055 if name=='run' else -.028)+.014*sin(cyc*2)
  for j,k in enumerate(keys):
   v=cyc+offsets[j];leg(k,height,stride*cos(v),lift*max(0,sin(v)))
  neck(.10*sin(cyc) if name=='run' else .045*sin(cyc));a('head',.04*sin(cyc+.5))
  if name=='graze_walk':a('neckA',.27);a('neckB',.13);a('neckC',.08);a('head',-.10+.05*sin(cyc*2))
 elif name=='drink':
  v=pulse;height=-.065*v
  for k in keys:leg(k,height,-.03*v if k.startswith('front') else .02*v,0)
  sp('frontLUpper',-.075*v);sp('frontRUpper',.075*v);sp('frontLPaw',.075*v);sp('frontRPaw',-.075*v)
  a('neckA',.35*v);a('neckB',.18*v);a('neckC',.09*v);a('head',-.10*v)
 elif name=='ledge_step':
  # Cautious high forehoof placement and lowered head to inspect a steep ledge.
  v=pulse;height=-.025*v;neck(.17*v);a('head',.12*v)
  for k in keys:leg(k,height,.11*v if k=='frontL' else -.02*v,.13*v if k=='frontL' else 0)
  s('earL',.12*v);s('earR',-.16*v)
 elif name=='alert':neck(-.16*pulse);s('head',.23*sin(cyc)*pulse)
 elif name=='climb_step':
  # Deliberate forequarter elevation and alternating high steps, allowing future terrain contact.
  v=pulse;height=-.035*v;neck(-.17*v);a('head',-.14*v)
  for j,k in enumerate(keys):
   phase=cyc+j*pi*.5;leg(k,height,.13*cos(phase)*v,.14*max(0,sin(phase))*v)
  a('chest',-.10*v)
 elif name=='listen':neck(-.10*pulse);s('head',.34*sin(cyc)*pulse);s('earL',.33*sin(cyc+.8));s('earR',-.31*sin(cyc+.2))
 elif name in ('rest','rise'):
  v=smooth(t) if name=='rest' else 1-smooth(t);height=-.065*v;neck(.16*v);a('head',.08*v)
  for k in keys:leg(k,height,-.035*v if k.startswith('front') else .035*v,0)
 elif name=='hop':
  # Compact in-place jump anticipation and release. Translation handled by gameplay later.
  v=pulse;height=-.055*v;neck(-.11*v);a('head',-.07*v)
  for k in keys:leg(k,height,-.055*v if k.startswith('front') else .063*v,.05*v if k.startswith('front') else .025*v)
 elif name=='hurt':
  height=-.03*pulse
  for k in keys:leg(k,height,.04*pulse if k=='frontL' else 0,.08*pulse if k=='frontL' else 0)
  neck(.10*pulse)
 elif name=='death':
  v=smooth(t);sp('root',1.48*v);height=-.15*v;neck(.14*v)
  for k in keys:a(k+'Upper',.14*v);a(k+'Lower',-.18*v)
 return p,height

rig.animation_data_create()
for name in clips:
 duration={'walk':48,'trot':32,'run':24,'graze_walk':64}.get(name,72)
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

