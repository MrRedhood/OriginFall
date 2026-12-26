"""Original beaver quadruped skin and in-place locomotion / behavior clips.
All art and animation authoring only; no gameplay logic.
"""
import bpy, math,sys,json
from pathlib import Path
from mathutils import Vector,Quaternion
from math import sin,cos,pi
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000033';title='Beaver';scene=bpy.context.scene;scene.render.fps=24;S=.35
meshes=[bpy.data.objects[aid+'_'+lod] for lod in ('MASTER','HQ','R0','R1')]
arm=bpy.data.armatures.new(title+' skeleton');rig=bpy.data.objects.new(aid+'_RIG',arm);scene.collection.objects.link(rig);rig.show_in_front=True
bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);bpy.context.view_layer.objects.active=rig;bpy.ops.object.mode_set(mode='EDIT');bones={}
def bone(n,h,t,parent=None):
 b=arm.edit_bones.new(n);b.head=Vector(h)*S;b.tail=Vector(t)*S
 if parent:b.parent=arm.edit_bones[parent]
 bones[n]=(Vector(h),Vector(t));return b
bone('root',(0,.12,.59),(0,.12,.84)).use_deform=False
bone('pelvis',(0,.51,.61),(0,.24,.61),'root')
bone('spine',(0,.24,.61),(0,-.21,.59),'pelvis')
bone('chest',(0,-.21,.59),(0,-.64,.62),'spine')
bone('neck',(0,-.64,.62),(0,-.86,.72),'chest')
bone('head',(0,-.86,.72),(0,-1.35,.575),'neck')
bone('jaw',(0,-.90,.64),(0,-1.24,.49),'head')
for k,s in [('L',1),('R',-1)]:
 bone('ear'+k,(s*.147,-.85,.836),(s*.181,-.817,.946),'head')
 for name,points,parent in [('front',[(s*.158,-.49,.53),(s*.194,-.46,.34),(s*.205,-.56,.091),(s*.205,-.73,.054)],'chest'),
                            ('hind',[(s*.241,.53,.59),(s*.325,.29,.245),(s*.332,.49,.077),(s*.337,.15,.053)],'pelvis')]:
  prefix=name+k;bone(prefix+'Upper',points[0],points[1],parent);bone(prefix+'Lower',points[1],points[2],prefix+'Upper');bone(prefix+'Paw',points[2],points[3],prefix+'Lower')
tail=[(0,.83,.47),(0,1.10,.26),(0,1.34,.13),(0,1.62,.104),(0,1.88,.108)]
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
  w=blend({'pelvis':1},{'tail0':1},smooth((y-.82)/.18));w=blend(w,{'tail1':1},smooth((y-1.04)/.27));w=blend(w,{'tail2':1},smooth((y-1.27)/.29));w=blend(w,{'tail3':1},smooth((y-1.56)/.28));return w
 w=blend({'pelvis':1},{'spine':1},smooth((.53-y)/.68));w=blend(w,{'chest':1},smooth((.0-y)/.57));w=blend(w,{'neck':1},smooth((-.50-y)/.31));w=blend(w,{'head':1},smooth((-.75-y)/.26)*smooth((z-.41)/.22))
 ear_fade=smooth((z-.82)/.13)*smooth((abs(x)-.12)/.07)*smooth((-.74-y)/.12)*smooth((y+1.02)/.14)
 if ear_fade>0:w=blend(w,{'ear'+('L' if x>0 else 'R'):1},ear_fade)
 jaw_fade=smooth((-1.04-y)/.22)*smooth((.60-z)/.12)
 if jaw_fade>0:w=blend(w,{'jaw':1},jaw_fade*.83)
 if z<.59 and abs(x)>.06 and -.86<y<.84:
  prefix=('front' if y<-.13 else 'hind')+('L' if x>0 else 'R');key=[prefix+s for s in ('Upper','Lower','Paw')];q=nearest_segments(p,key)
  if prefix.startswith('hind'):
   strength=smooth((.70-z)/.54)*smooth((abs(x)-.06)/.25)*smooth((y+.15)/.22)
  else:strength=smooth((.57-z)/.44)*smooth((abs(x)-.045)/.15)*smooth((-.12-y)/.22)
  base=blend(w,q,strength);direct=blend(q,{prefix+'Paw':1},smooth((.18-z)/.10));return blend(base,direct,smooth((.30-z)/.18)*smooth((abs(x)-.06)/.10))
 return w
for o in meshes:
 o.hide_set(False);o.hide_render=False;reg={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')};regions=[next((reg[g.group] for g in v.groups if g.group in reg),'body') for v in o.data.vertices]
 for g in list(o.vertex_groups):o.vertex_groups.remove(g)
 groups={k:o.vertex_groups.new(name=k) for k in bones if k!='root'}
 for v,region in zip(o.data.vertices,regions):
  w=weights(v.co,region);w={k:t for k,t in w.items() if t>1e-5};w=dict(sorted(w.items(),key=lambda a:-a[1])[:4]);total=sum(w.values());assert total>0
  for k,t in w.items():groups[k].add([v.index],t/total,'REPLACE')
 o.parent=rig;mod=o.modifiers.new('Beaver skinning','ARMATURE');mod.object=rig;o['asset_id']=aid;o['lod']=o.name.rsplit('_',1)[1]
# Use anatomical world-space hinge vectors transformed into each rest basis.
axis={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((1,0,0)) for n in bones};side={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((0,0,1)) for n in bones}
clips=['idle','waddle','trot','swim','dive','gnaw','forage','groom','sit','rise','tail_slap','paddle','lodge_carry','hurt','death']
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
 if name in ('waddle','trot'):
  stride=.10 if name=='waddle' else .14;lift=.045 if name=='waddle' else .075;height=-.025+.012*sin(cyc*2)
  offsets=[0,pi*.5,pi,pi*1.5] if name=='waddle' else [0,pi,pi,0]
  for j,k in enumerate(keys):
   f=cyc+offsets[j];leg(k,height,stride*cos(f),lift*max(0,sin(f)))
  s('spine',.035*sin(cyc));s('tail0',.08*sin(cyc));s('tail1',.10*sin(cyc+.6))
 elif name in ('swim','paddle','dive'):
  # Aquatic visual motion only: front paws tucked, powerful alternating webbed hind strokes and tail scull.
  height=.08 if name=='swim' else .055 if name=='paddle' else .10*pulse
  for k in keys:
   if k.startswith('front'):leg(k,0,.05,.045)
   else:
    f=cyc+(pi if k.endswith('R') else 0);leg(k,0,.16*cos(f),.07*max(0,sin(f)))
  a('head',-.06 if name=='swim' else .14*pulse if name=='dive' else -.035)
  for i,k in enumerate(('tail0','tail1','tail2','tail3')):
   a(k,.085*sin(cyc+i*.42));s(k,.11*sin(cyc+i*.45))
  if name=='dive':a('root',.13*pulse);a('neck',.18*pulse)
 elif name=='gnaw':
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
 elif name=='tail_slap':
  v=pulse;a('tail0',.29*v);a('tail1',.22*v);a('tail2',.13*v);a('tail3',.10*v);a('head',-.035*v)
 elif name=='lodge_carry':
  v=pulse;a('head',-.08*v);a('jaw',-.04*v)
  for k in keys:leg(k,-.025*v,.05*v if k.startswith('front') else .06*cos(cyc)*v,.065*v if k.startswith('front') else 0)
 elif name=='hurt':
  height=-.025*pulse
  for k in keys:leg(k,height,.035*pulse if k=='frontL' else 0,.06*pulse if k=='frontL' else 0)
  a('head',.05*pulse)
 elif name=='death':
  v=smooth(t);p['root']+=arm.bones['root'].matrix_local.to_3x3().inverted()@Vector((0,1,0))*1.48*v;height=-.20*v
  for k in keys:a(k+'Upper',.13*v);a(k+'Lower',-.19*v)
  a('tail0',.09*v);s('tail1',.10*v)
 return p,height

rig.animation_data_create()
for name in clips:
 duration={'waddle':48,'trot':32,'swim':48,'paddle':40,'dive':64}.get(name,72)
 action=bpy.data.actions.new(name);rig.animation_data.action=action
 for f in range(1,duration+2,4):
  phase=(f-1)/duration;poses,h=pose(name,phase)
  for n,b in rig.pose.bones.items():
   b.rotation_mode='XYZ';b.rotation_euler=poses[n];b.location=(0,h*S,0) if n=='root' else (0,0,0);b.keyframe_insert('rotation_euler',frame=f,group=n);b.keyframe_insert('location',frame=f,group=n)
 body=meshes[2]
 for f in range(1,duration+2):
  scene.frame_set(f);bpy.context.view_layer.update();ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();mn=min((ev.matrix_world@v.co).z for v in me.vertices);ev.to_mesh_clear()
  rb=rig.pose.bones['root'];rb.location.y+=(max(0,.002-mn) if name in ('swim','paddle','dive') else .002-mn);rb.keyframe_insert('location',frame=f,group='root')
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

