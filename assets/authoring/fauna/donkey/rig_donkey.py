"""Original donkey quadruped skin and in-place locomotion / behavior clips.
All art and animation authoring only; no gameplay logic.
"""
import bpy, math,sys,json
from pathlib import Path
from mathutils import Vector,Quaternion
from math import sin,cos,pi
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='PAN-000024';title='Donkey';scene=bpy.context.scene;scene.render.fps=24;S=.74
meshes=[bpy.data.objects[aid+'_'+lod] for lod in ('MASTER','HQ','R0','R1')]
arm=bpy.data.armatures.new(title+' skeleton');rig=bpy.data.objects.new(aid+'_RIG',arm);scene.collection.objects.link(rig);rig.show_in_front=True
bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);bpy.context.view_layer.objects.active=rig;bpy.ops.object.mode_set(mode='EDIT');bones={}
def bone(n,h,t,parent=None):
 b=arm.edit_bones.new(n);b.head=Vector(h)*S;b.tail=Vector(t)*S
 if parent:b.parent=arm.edit_bones[parent]
 bones[n]=(Vector(h),Vector(t));return b
bone('root',(0,.06,1.13),(0,.06,1.43)).use_deform=False
bone('pelvis',(0,.72,1.12),(0,.36,1.14),'root')
bone('spine',(0,.36,1.14),(0,.02,1.17),'pelvis')
bone('chest',(0,.02,1.17),(0,-.53,1.26),'spine')
bone('neckA',(0,-.53,1.26),(0,-.77,1.55),'chest')
bone('neckB',(0,-.77,1.55),(0,-.94,1.74),'neckA')
bone('neckC',(0,-.94,1.74),(0,-1.08,1.91),'neckB')
bone('head',(0,-1.08,1.91),(0,-1.51,1.64),'neckC')
bone('tailA',(0,.90,1.17),(0,1.08,.83),'pelvis')
bone('tailB',(0,1.08,.83),(0,1.13,.37),'tailA')
bone('tailC',(0,1.13,.37),(0,1.14,.24),'tailB')
for k,sign in [('L',1),('R',-1)]:
 bone('ear'+k,(sign*.095,-.985,2.018),(sign*.214,-.90,2.53),'head')
 for name,points,parent in [('front',[(sign*.235,-.49,1.18),(sign*.248,-.56,.61),(sign*.25,-.565,.14),(sign*.25,-.60,.066)],'chest'),('hind',[(sign*.23,.70,1.15),(sign*.263,.77,.46),(sign*.265,.74,.14),(sign*.265,.70,.066)],'pelvis')]:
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
 if region=='head':return {'head':1}
 w=blend({'pelvis':1},{'spine':1},smooth((.73-y)/.55));w=blend(w,{'chest':1},smooth((.20-y)/.68))
 if y>.92 and (z<.98 or y>1.02) and abs(x)<.10:
  q=nearest_segments(p,['tailA','tailB','tailC']);return blend(w,q,smooth((y-.93)/.105))
 if z>2.02 and y>-.995 and abs(x)>.07:return blend({'head':1},{'ear'+('L' if x>0 else 'R'):1},smooth((z-2.018)/.20))
 if z>1.25 and y<-.12:
  q=blend({'neckA':1},{'neckB':1},smooth((z-1.44)/.25));q=blend(q,{'neckC':1},smooth((z-1.65)/.22));q=blend(q,{'head':1},smooth((z-1.78)/.18)*smooth((-1.0-y)/.20))
  if z>2.02 or (z>1.49 and y<-1.15):q={'head':1}
  w=blend(w,q,smooth((z-1.22)/.28)*smooth((-.12-y)/.55))
 if z<1.30 and abs(x)>.04 and y<.04:
  side='L' if x>0 else 'R';keys=['front'+side+s for s in ('Upper','Lower','Paw')];q=nearest_segments(p,keys)
  return blend(w,q,max(smooth((.90-z)/.22),smooth((abs(x)-.04)/.15)*smooth((1.34-z)/.54))*smooth((.04-y)/.29))
 if z<1.30 and abs(x)>.03 and y>-.03:
  side='L' if x>0 else 'R';keys=['hind'+side+s for s in ('Upper','Lower','Paw')];q=nearest_segments(p,keys)
  return blend(w,q,max(smooth((.88-z)/.25)*smooth((y-.10)/.25),smooth((abs(x)-.03)/.23)*smooth((1.36-z)/.60)*smooth((y+.03)/.29)))
 return w
for o in meshes:
 o.hide_set(False);o.hide_render=False;reg={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')};regions=[next((reg[g.group] for g in v.groups if g.group in reg),'body') for v in o.data.vertices]
 for g in list(o.vertex_groups):o.vertex_groups.remove(g)
 groups={k:o.vertex_groups.new(name=k) for k in bones if k!='root'}
 for v,region in zip(o.data.vertices,regions):
  w=weights(v.co,region);w={k:t for k,t in w.items() if t>1e-5};w=dict(sorted(w.items(),key=lambda a:-a[1])[:4]);total=sum(w.values());assert total>0
  for k,t in w.items():groups[k].add([v.index],t/total,'REPLACE')
 o.parent=rig;mod=o.modifiers.new('Donkey skinning','ARMATURE');mod.object=rig;o['asset_id']=aid;o['lod']=o.name.rsplit('_',1)[1]
# Use anatomical world-space hinge vectors transformed into each rest basis.
axis={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((1,0,0)) for n in bones};side={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((0,0,1)) for n in bones};spread={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((0,1,0)) for n in bones}
clips=['idle','walk','trot','run','graze_walk','alert','drink','groom','rest','rise','kick_defense','listen','stretch','hurt','death']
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
  stride={'walk':.16,'trot':.22,'run':.30,'graze_walk':.09}[name];lift={'walk':.055,'trot':.10,'run':.15,'graze_walk':.045}[name]
  offsets={'walk':[0,pi*.5,pi,pi*1.5],'trot':[0,pi,pi,0],'run':[0,2.4,.55,3.0],'graze_walk':[0,pi*.5,pi,pi*1.5]}[name]
  height=(-.055 if name=='run' else -.028)+.014*sin(cyc*2)
  for j,k in enumerate(keys):
   v=cyc+offsets[j];leg(k,height,stride*cos(v),lift*max(0,sin(v)))
  neck(.10*sin(cyc) if name=='run' else .045*sin(cyc));a('head',.04*sin(cyc+.5))
  if name=='graze_walk':a('neckA',.72);a('neckB',.32);a('neckC',.18);a('head',-.15+.06*sin(cyc*2))
 elif name=='drink':
  v=pulse;height=-.065*v
  for k in keys:leg(k,height,-.03*v if k.startswith('front') else .02*v,0)
  sp('frontLUpper',-.12*v);sp('frontRUpper',.12*v);sp('frontLPaw',.12*v);sp('frontRPaw',-.12*v)
  a('neckA',.87*v);a('neckB',.36*v);a('neckC',.18*v);a('head',-.12*v)
 elif name=='groom':
  neck(.28*pulse);s('head',.26*pulse);s('tailA',.55*sin(cyc)*pulse);s('tailB',.63*sin(cyc+.3)*pulse)
 elif name=='alert':neck(-.16*pulse);s('head',.23*sin(cyc)*pulse)
 elif name=='kick_defense':
  # A bounded rear-leg defensive motion, with other limbs supporting stance.
  v=pulse;height=-.045*v
  for k in ('hindR','frontL','frontR'):leg(k,height,.045*v if k.startswith('front') else -.035*v,0)
  leg('hindL',height,.085*v,.085*v);a('head',.12*v);neck(.14*v);s('tailB',.55*sin(cyc*2)*v)
 elif name=='listen':neck(-.10*pulse);s('head',.34*sin(cyc)*pulse);s('earL',.33*sin(cyc+.8));s('earR',-.31*sin(cyc+.2))
 elif name in ('rest','rise'):
  v=smooth(t) if name=='rest' else 1-smooth(t);height=-.065*v;neck(.16*v);a('head',.08*v)
  for k in keys:leg(k,height,-.035*v if k.startswith('front') else .035*v,0)
 elif name=='stretch':
  v=pulse;neck(.49*v);a('head',.14*v);height=-.07*v
  for k in keys:leg(k,height,-.075*v if k.startswith('front') else .04*v,0)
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

