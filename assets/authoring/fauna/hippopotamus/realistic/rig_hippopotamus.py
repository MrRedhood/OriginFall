"""Original hippopotamus quadruped skin and in-place locomotion / behavior clips.
All art and animation authoring only; no gameplay logic.
"""
import bpy, math,sys,json
from pathlib import Path
from mathutils import Vector,Quaternion
from math import sin,cos,pi
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000018';title='Hippopotamus';scene=bpy.context.scene;scene.render.fps=24;S=1.0
meshes=[bpy.data.objects[aid+'_'+lod] for lod in ('MASTER','HQ','R0','R1')]
arm=bpy.data.armatures.new(title+' skeleton');rig=bpy.data.objects.new(aid+'_RIG',arm);scene.collection.objects.link(rig);rig.show_in_front=True
bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);bpy.context.view_layer.objects.active=rig;bpy.ops.object.mode_set(mode='EDIT');bones={}
def bone(n,h,t,parent=None):
 b=arm.edit_bones.new(n);b.head=Vector(h)*S;b.tail=Vector(t)*S
 if parent:b.parent=arm.edit_bones[parent]
 bones[n]=(Vector(h),Vector(t));return b
bone('root',(0,.04,1.04),(0,.04,1.34)).use_deform=False
bone('pelvis',(0,.87,1.00),(0,.40,1.04),'root')
bone('spine',(0,.40,1.04),(0,.02,1.05),'pelvis')
bone('chest',(0,.02,1.05),(0,-.73,1.04),'spine')
bone('neckA',(0,-.73,1.04),(0,-.96,1.02),'chest')
bone('neckB',(0,-.96,1.02),(0,-1.15,1.01),'neckA')
bone('head',(0,-1.15,1.01),(0,-1.99,.94),'neckB')
bone('jaw',(0,-1.13,.84),(0,-2.01,.745),'head')
bone('tailA',(0,1.20,.97),(0,1.43,.90),'pelvis')
bone('tailB',(0,1.43,.90),(0,1.57,.785),'tailA')
for k,sign in [('L',1),('R',-1)]:
 bone('ear'+k,(sign*.27,-.993,1.29),(sign*.34,-.993,1.42),'head')
 for name,points,parent in [('front',[(sign*.35,-.77,1.05),(sign*.445,-.825,.56),(sign*.45,-.79,.15),(sign*.45,-.95,.06)],'chest'),('hind',[(sign*.35,.88,1.02),(sign*.46,.825,.56),(sign*.465,.86,.15),(sign*.465,.70,.06)],'pelvis')]:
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
 p=p/S;x,y,z=p
 if region in ('head','mouth_upper','tooth_upper'):return {'head':1}
 if region in ('mouth_lower','tooth_lower'):return {'jaw':1}
 if region=='jaw':return blend({'head':1},{'jaw':1},smooth((-1.04-y)/.23))
 w=blend({'pelvis':1},{'spine':1},smooth((.90-y)/.70));w=blend(w,{'chest':1},smooth((.25-y)/1.02))
 if y>1.22 and abs(x)<.10 and z<1.03:
  q=nearest_segments(p,['tailA','tailB']);return blend(w,q,smooth((y-1.22)/.16))
 if y<-1.43 or (y<-1.22 and z>1.17):return {'head':1}
 if y<-.78 and z>.62:
  q=blend({'neckA':1},{'neckB':1},smooth((-.83-y)/.28));q=blend(q,{'head':1},smooth((-1.03-y)/.23))
  w=blend(w,q,smooth((-.78-y)/.31)*smooth((z-.61)/.21))
 if z>1.20 and y<-.65:w=blend(w,{'head':1},smooth((z-1.18)/.20)*smooth((-.65-y)/.50))
 if -.82>y>-1.18 and z>1.24 and .17<abs(x)<.44:
  earfactor=smooth((z-1.24)/.17)*smooth((abs(x)-.17)/.13)*smooth((-.82-y)/.14)*smooth((y+1.18)/.12)
  return blend(w,{'ear'+('L' if x>0 else 'R'):1},earfactor)
 if z<1.04 and abs(x)>.14 and -1.16<y<-.42 and (z<.55 or y>-1.01):
  side='L' if x>0 else 'R';keys=['front'+side+s for s in ('Upper','Lower','Paw')];q=nearest_segments(p,keys)
  return blend(w,q,1.0 if z<.48 and abs(x)>.24 else smooth((abs(x)-.13)/.29)*smooth((1.14-z)/.55))
 if z<1.05 and abs(x)>.14 and y>.35:
  side='L' if x>0 else 'R';keys=['hind'+side+s for s in ('Upper','Lower','Paw')];q=nearest_segments(p,keys)
  return blend(w,q,1.0 if z<.48 and abs(x)>.24 else smooth((abs(x)-.13)/.29)*smooth((1.13-z)/.56)*smooth((y-.35)/.27))
 return w
for o in meshes:
 o.hide_set(False);o.hide_render=False;reg={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')};regions=[next((reg[g.group] for g in v.groups if g.group in reg),'body') for v in o.data.vertices]
 for g in list(o.vertex_groups):o.vertex_groups.remove(g)
 groups={k:o.vertex_groups.new(name=k) for k in bones if k!='root'}
 for v,region in zip(o.data.vertices,regions):
  w=weights(v.co,region);w={k:t for k,t in w.items() if t>1e-5};w=dict(sorted(w.items(),key=lambda a:-a[1])[:4]);total=sum(w.values());assert total>0
  for k,t in w.items():groups[k].add([v.index],t/total,'REPLACE')
 o.parent=rig;mod=o.modifiers.new('Hippopotamus skinning','ARMATURE');mod.object=rig;o['asset_id']=aid;o['lod']=o.name.rsplit('_',1)[1]
# Use anatomical world-space hinge vectors transformed into each rest basis.
axis={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((1,0,0)) for n in bones};side={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((0,0,1)) for n in bones};spread={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((0,1,0)) for n in bones}
clips=['idle','walk','trot','run','graze_walk','alert','drink','bottom_walk','rest','rise','yawn_display','listen','surface_bob','hurt','death']
def pose(name,t):
 cyc=t*2*pi;p={n:Vector((0,0,0)) for n in bones};height=0
 def a(n,v):p[n]+=axis[n]*v
 def s(n,v):p[n]+=side[n]*v
 def sp(n,v):p[n]+=spread[n]*v
 def neck(v):a('neckA',v*.55);a('neckB',v*.45)
 def leg(k,h,dy,dz):
  A,B=bones[k+'Upper'];_,C=bones[k+'Lower'];v=B-A;w=C-B
  L1=math.hypot(v.y,v.z);L2=math.hypot(w.y,w.z);r1=math.atan2(v.z,v.y);r2=math.atan2(w.z,w.y);restbend=r2-r1
  while restbend>pi:restbend-=2*pi
  while restbend<-pi:restbend+=2*pi
  Y=C.y-A.y+dy;Z=C.z-A.z-h+dz
  dist=math.hypot(Y,Z);clamp=max(abs(L1-L2)+.015,min(L1+L2-.013,dist));Y*=clamp/max(dist,1e-6);Z*=clamp/max(dist,1e-6)
  elbow=(1 if restbend>=0 else -1)*math.acos(max(-1,min(1,(clamp*clamp-L1*L1-L2*L2)/(2*L1*L2))))
  shoulder=math.atan2(Z,Y)-math.atan2(L2*sin(elbow),L1+L2*cos(elbow));th1=shoulder-r1;th2=elbow-restbend
  a(k+'Upper',th1);a(k+'Lower',th2);a(k+'Paw',-(th1+th2))
 pulse=sin(pi*t)**2;keys=['hindL','frontL','hindR','frontR']
 neck(.018*sin(cyc));a('head',.012*sin(cyc));s('earL',.13*sin(cyc));s('earR',-.11*sin(cyc+.8));s('tailA',.20*sin(cyc));s('tailB',.30*sin(cyc+.4))
 if name in ('walk','trot','run','graze_walk','bottom_walk'):
  stride={'walk':.12,'trot':.16,'run':.22,'graze_walk':.07,'bottom_walk':.14}[name];lift={'walk':.04,'trot':.07,'run':.11,'graze_walk':.03,'bottom_walk':.10}[name]
  offsets={'walk':[0,pi*.5,pi,pi*1.5],'trot':[0,pi,pi,0],'run':[0,2.4,.55,3.0],'graze_walk':[0,pi*.5,pi,pi*1.5],'bottom_walk':[0,pi*.5,pi,pi*1.5]}[name]
  height=(-.045 if name=='run' else -.022)+.011*sin(cyc*2)
  for j,k in enumerate(keys):
   v=cyc+offsets[j];leg(k,height,stride*cos(v),lift*max(0,sin(v)))
  neck(.045*sin(cyc) if name=='run' else .023*sin(cyc));a('head',.02*sin(cyc+.5))
  if name=='graze_walk':neck(.24);a('head',.30);a('jaw',.04+.028*sin(cyc*3))
  if name=='bottom_walk':a('head',-.07);neck(-.04)
 elif name=='drink':
  v=pulse;height=-.04*v
  for k in keys:leg(k,height,-.025*v if k.startswith('front') else .02*v,0)
  neck(.25*v);a('head',.35*v);a('jaw',.04*v)
 elif name=='alert':neck(-.15*pulse);a('head',-.10*pulse);s('head',.12*sin(cyc)*pulse)
 elif name=='yawn_display':
  # Anatomically meaningful visible gape; rigid lower jaw independently opens with visible teeth.
  v=pulse;neck(-.18*v);a('head',-.25*v);a('jaw',.98*v);s('earL',.22*v);s('earR',-.20*v)
 elif name=='listen':neck(-.06*pulse);s('head',.23*sin(cyc)*pulse);s('earL',.32*sin(cyc+.8));s('earR',-.30*sin(cyc+.2))
 elif name in ('rest','rise'):
  v=smooth(t) if name=='rest' else 1-smooth(t);height=-.09*v;neck(.08*v);a('head',.10*v)
  for k in keys:leg(k,height,-.035*v if k.startswith('front') else .035*v,0)
 elif name=='surface_bob':
  # Visible surface breathing gesture; actual waterline, buoyancy and navigation are game-specific.
  height=.025*sin(cyc);neck(-.08*pulse);a('head',-.15*pulse);a('jaw',.02*pulse);s('earL',.23*sin(cyc))
 elif name=='hurt':
  height=-.025*pulse
  for k in keys:leg(k,height,.035*pulse if k=='frontL' else 0,.055*pulse if k=='frontL' else 0)
  neck(.07*pulse)
 elif name=='death':
  v=smooth(t);sp('root',1.48*v);height=-.12*v;neck(.10*v);a('jaw',.12*v)
  for k in keys:a(k+'Upper',.12*v);a(k+'Lower',-.15*v)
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

