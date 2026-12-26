"""Original otter quadruped skin and in-place locomotion / behavior clips.
All art and animation authoring only; no gameplay logic.
"""
import bpy, math,sys,json
from pathlib import Path
from mathutils import Vector,Quaternion
from math import sin,cos,pi
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000034';title='Otter';scene=bpy.context.scene;scene.render.fps=24;S=.35
meshes=[bpy.data.objects[aid+'_'+lod] for lod in ('MASTER','HQ','R0','R1')]
arm=bpy.data.armatures.new(title+' skeleton');rig=bpy.data.objects.new(aid+'_RIG',arm);scene.collection.objects.link(rig);rig.show_in_front=True
bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);bpy.context.view_layer.objects.active=rig;bpy.ops.object.mode_set(mode='EDIT');bones={}
def bone(n,h,t,parent=None):
 b=arm.edit_bones.new(n);b.head=Vector(h)*S;b.tail=Vector(t)*S
 if parent:b.parent=arm.edit_bones[parent]
 bones[n]=(Vector(h),Vector(t));return b
bone('root',(0,.10,.49),(0,.10,.74)).use_deform=False
bone('pelvis',(0,.61,.46),(0,.31,.49),'root')
bone('spine',(0,.31,.49),(0,-.17,.51),'pelvis')
bone('chest',(0,-.17,.51),(0,-.65,.48),'spine')
bone('neck',(0,-.65,.48),(0,-1.04,.55),'chest')
bone('head',(0,-1.04,.55),(0,-1.55,.467),'neck')
bone('jaw',(0,-1.10,.47),(0,-1.46,.36),'head')
for k,s in [('L',1),('R',-1)]:
 bone('ear'+k,(s*.133,-1.055,.627),(s*.152,-1.037,.717),'head')
 for name,points,parent in [('front',[(s*.138,-.61,.44),(s*.173,-.55,.27),(s*.183,-.66,.071),(s*.187,-.80,.047)],'chest'),
                            ('hind',[(s*.165,.61,.43),(s*.240,.42,.16),(s*.244,.56,.075),(s*.249,.30,.052)],'pelvis')]:
  prefix=name+k;bone(prefix+'Upper',points[0],points[1],parent);bone(prefix+'Lower',points[1],points[2],prefix+'Upper');bone(prefix+'Paw',points[2],points[3],prefix+'Lower')
tail=[(0,.81,.42),(0,1.22,.33),(0,1.65,.20),(0,2.06,.118),(0,2.43,.13)]
for j in range(4):bone('tail'+str(j),tail[j],tail[j+1],'pelvis' if j==0 else 'tail'+str(j-1))
bpy.ops.object.mode_set(mode='OBJECT')
def smooth(t):
 t=max(0,min(1,t));return t*t*(3-2*t)
def blend(a,b,t):return {k:(1-t)*a.get(k,0)+t*b.get(k,0) for k in a.keys()|b.keys()}
def nearest_segments(p,keys):
 vals=[]
 for key in keys:
  a,b=bones[key];v=b-a;t=max(0,min(1,(p-a).dot(v)/v.length_squared))
  dist=(p-(a+v*t)).length;vals.append((dist,key))
 vals.sort();a,b=vals[:2];g=math.exp(-max(0,b[0]-a[0])/.080);return {a[1]:1/(1+g),b[1]:g/(1+g)}
def weights(p,region):
 p=p/S;x,y,z=p
 if region in ('head','whisker','tooth'):return {'head':1}
 if region=='tail':
  w=blend({'pelvis':1},{'tail0':1},smooth((y-.80)/.22));w=blend(w,{'tail1':1},smooth((y-1.13)/.31));w=blend(w,{'tail2':1},smooth((y-1.55)/.37));w=blend(w,{'tail3':1},smooth((y-1.96)/.39));return w
 w=blend({'pelvis':1},{'spine':1},smooth((.63-y)/.79));w=blend(w,{'chest':1},smooth((.03-y)/.64));w=blend(w,{'neck':1},smooth((-.51-y)/.48));w=blend(w,{'head':1},smooth((-.94-y)/.25)*smooth((z-.27)/.19))
 ear_fade=smooth((z-.61)/.11)*smooth((abs(x)-.10)/.07)*smooth((-.94-y)/.11)*smooth((y+1.20)/.14)
 if ear_fade>0:w=blend(w,{'ear'+('L' if x>0 else 'R'):1},ear_fade)
 jaw_fade=smooth((-1.25-y)/.24)*smooth((.435-z)/.10)
 if jaw_fade>0:w=blend(w,{'jaw':1},jaw_fade*.83)
 if z<.45 and abs(x)>.045 and -1.0<y<.85:
  prefix=('front' if y<-.13 else 'hind')+('L' if x>0 else 'R');key=[prefix+s for s in ('Upper','Lower','Paw')];q=nearest_segments(p,key)
  if prefix.startswith('hind'):
   strength=smooth((.55-z)/.45)*smooth((abs(x)-.025)/.225)*smooth((y+.15)/.24)
  else:strength=smooth((.46-z)/.35)*smooth((abs(x)-.04)/.14)*smooth((-.12-y)/.22)
  base=blend(w,q,strength);direct=blend(q,{prefix+'Paw':1},smooth((.15-z)/.08));return blend(base,direct,smooth((.25-z)/.13)*smooth((abs(x)-.04)/.09))
 return w
for o in meshes:
 o.hide_set(False);o.hide_render=False;reg={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')};regions=[next((reg[g.group] for g in v.groups if g.group in reg),'body') for v in o.data.vertices]
 for g in list(o.vertex_groups):o.vertex_groups.remove(g)
 groups={k:o.vertex_groups.new(name=k) for k in bones if k!='root'}
 for v,region in zip(o.data.vertices,regions):
  w=weights(v.co,region);w={k:t for k,t in w.items() if t>1e-5};w=dict(sorted(w.items(),key=lambda a:-a[1])[:4]);total=sum(w.values());assert total>0
  for k,t in w.items():groups[k].add([v.index],t/total,'REPLACE')
 o.parent=rig;mod=o.modifiers.new('Otter skinning','ARMATURE');mod.object=rig;o['asset_id']=aid;o['lod']=o.name.rsplit('_',1)[1]
# Use anatomical world-space hinge vectors transformed into each rest basis.
axis={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((1,0,0)) for n in bones};side={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((0,0,1)) for n in bones}
clips=['idle','walk','bound','swim','dive','fish_catch','forage','groom','sit','rise','play_roll','paddle','den_entry','hurt','death']
def pose(name,t):
 cyc=t*2*pi;p={n:Vector((0,0,0)) for n in bones};height=0
 def a(n,v):p[n]+=axis[n]*v
 def s(n,v):p[n]+=side[n]*v
 def leg(k,h,dy,dz):
  A,B=bones[k+'Upper'];_,C=bones[k+'Lower'];v=B-A;w=C-B
  L1=math.hypot(v.y,v.z);L2=math.hypot(w.y,w.z);r1=math.atan2(v.z,v.y);r2=math.atan2(w.z,w.y);restbend=r2-r1
  while restbend>pi:restbend-=2*pi
  while restbend<-pi:restbend+=2*pi
  Y=C.y-A.y+dy;Z=C.z-A.z-h+dz
  dist=math.hypot(Y,Z);clamp=max(abs(L1-L2)+.012,min(L1+L2-.009,dist));Y*=clamp/max(dist,1e-6);Z*=clamp/max(dist,1e-6)
  elbow=(1 if restbend>=0 else -1)*math.acos(max(-1,min(1,(clamp*clamp-L1*L1-L2*L2)/(2*L1*L2))))
  shoulder=math.atan2(Z,Y)-math.atan2(L2*sin(elbow),L1+L2*cos(elbow));th1=shoulder-r1;th2=elbow-restbend
  a(k+'Upper',th1);a(k+'Lower',th2);a(k+'Paw',-(th1+th2)*.90)
 pulse=sin(pi*t)**2;keys=['hindL','frontL','hindR','frontR']
 a('chest',.009*sin(cyc));a('head',.014*sin(cyc));s('tail0',.035*sin(cyc));s('tail1',.052*sin(cyc+.4));s('tail2',.061*sin(cyc+.8));s('tail3',.065*sin(cyc+1.2));s('earL',.055*sin(cyc));s('earR',-.05*sin(cyc+.8))
 if name in ('walk','bound'):
  stride=.10 if name=='walk' else .088;lift=.045 if name=='walk' else .055;height=(-.015+.008*sin(cyc*2)) if name=='walk' else .005+.035*max(0,sin(cyc))
  offsets=[0,pi*.5,pi,pi*1.5] if name=='walk' else [0,pi,pi,0]
  for j,k in enumerate(keys):
   f=cyc+offsets[j];leg(k,height,stride*cos(f),lift*max(0,sin(f)))
  s('spine',.035*sin(cyc));s('tail0',.08*sin(cyc));s('tail1',.10*sin(cyc+.6))
 elif name in ('swim','paddle','dive','bound'):
  # Aquatic visual motion only: front paws tucked, alternating webbed hind strokes and axial undulation.
  height=.08 if name=='swim' else .055 if name=='paddle' else .10*pulse
  for k in keys:
   if k.startswith('front'):leg(k,0,.05,.045)
   else:
    f=cyc+(pi if k.endswith('R') else 0);leg(k,0,.090*cos(f),.050*max(0,sin(f)))
  a('head',-.05 if name=='swim' else .13*pulse if name=='dive' else -.035);a('spine',.055*sin(cyc));a('pelvis',.055*sin(cyc-.55))
  for i,k in enumerate(('tail0','tail1','tail2','tail3')):
   a(k,.085*sin(cyc+i*.42));s(k,.11*sin(cyc+i*.45))
  if name=='dive':a('root',.13*pulse);a('neck',.18*pulse)
 elif name=='fish_catch':
  v=pulse;height=-.025*v;a('neck',.10*v);a('head',.07*v+.025*sin(cyc*4)*v);a('jaw',-.09*(.5+.5*sin(cyc*5))*v)
  for k in keys:leg(k,height,.04*v if k.startswith('front') else 0,.055*v if k.startswith('front') else 0)
 elif name=='forage':
  v=pulse;height=-.045*v;a('neck',.16*v);a('head',.13*v);a('jaw',-.055*(.5+.5*sin(cyc*4))*v)
  for k in keys:leg(k,height,-.025*v if k.startswith('front') else 0,0)
 elif name=='groom':
  v=pulse;height=-.035*v;a('neck',.15*v);a('head',.13*v);s('head',.16*v)
  for k in keys:leg(k,height,.035*v if k.startswith('front') else 0,.080*v if k=='frontL' else 0)
 elif name in ('sit','rise'):
  v=smooth(t) if name=='sit' else 1-smooth(t);height=-.13*v;a('chest',-.12*v);a('neck',-.10*v)
  for k in keys:leg(k,height,.05*v if k.startswith('front') else .02*v,.045*v if k.startswith('front') else 0)
 elif name=='play_roll':
  v=pulse;p['root']+=arm.bones['root'].matrix_local.to_3x3().inverted()@Vector((0,1,0))*.67*v;a('tail0',.12*v);s('tail1',.12*v);a('head',-.06*v)
 elif name=='den_entry':
  v=pulse;a('head',-.08*v);a('jaw',-.04*v)
  for k in keys:leg(k,-.025*v,.05*v if k.startswith('front') else .06*cos(cyc)*v,.065*v if k.startswith('front') else 0)
 elif name=='hurt':
  height=-.025*pulse
  for k in keys:leg(k,height,.035*pulse if k=='frontL' else 0,.06*pulse if k=='frontL' else 0)
  a('head',.05*pulse)
 elif name=='death':
  v=smooth(t);p['root']+=arm.bones['root'].matrix_local.to_3x3().inverted()@Vector((0,1,0))*1.48*v;height=-.17*v
  for k in keys:a(k+'Upper',.13*v);a(k+'Lower',-.19*v)
  a('tail0',.09*v);s('tail1',.10*v)
 return p,height

rig.animation_data_create()
for name in clips:
 duration={'walk':48,'bound':32,'swim':48,'paddle':40,'dive':64}.get(name,72)
 action=bpy.data.actions.new(name);rig.animation_data.action=action
 for f in range(1,duration+2,4):
  phase=(f-1)/duration;poses,h=pose(name,phase)
  for n,b in rig.pose.bones.items():
   b.rotation_mode='XYZ';b.rotation_euler=poses[n];b.location=(0,h*S,0) if n=='root' else (0,0,0);b.keyframe_insert('rotation_euler',frame=f,group=n);b.keyframe_insert('location',frame=f,group=n)
 body=meshes[2]
 for f in range(1,duration+2):
  scene.frame_set(f);bpy.context.view_layer.update();ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();mn=min((ev.matrix_world@v.co).z for v in me.vertices);ev.to_mesh_clear()
  rb=rig.pose.bones['root'];rb.location.y+=(max(0,.002-mn) if name in ('swim','paddle','dive','bound') else .002-mn);rb.keyframe_insert('location',frame=f,group='root')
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

