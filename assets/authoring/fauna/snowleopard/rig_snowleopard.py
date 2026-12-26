"""Original snowleopard quadruped skin and in-place locomotion / behavior clips.
All art and animation authoring only; no gameplay logic.
"""
import bpy, math,sys,json
from pathlib import Path
from mathutils import Vector,Quaternion
from math import sin,cos,pi
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000025';title='SnowLeopard';scene=bpy.context.scene;scene.render.fps=24;S=.68
meshes=[bpy.data.objects[aid+'_'+lod] for lod in ('MASTER','HQ','R0','R1')]
arm=bpy.data.armatures.new(title+' skeleton');rig=bpy.data.objects.new(aid+'_RIG',arm);scene.collection.objects.link(rig);rig.show_in_front=True
bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);bpy.context.view_layer.objects.active=rig;bpy.ops.object.mode_set(mode='EDIT');bones={}
def bone(n,h,t,parent=None):
 b=arm.edit_bones.new(n);b.head=Vector(h)*S;b.tail=Vector(t)*S
 if parent:b.parent=arm.edit_bones[parent]
 bones[n]=(Vector(h),Vector(t));return b
bone('root',(0,0,.7),(0,0,1.0)).use_deform=False
bone('pelvis',(0,.64,.81),(0,.23,.82),'root')
bone('spine',(0,.23,.82),(0,-.25,.82),'pelvis')
bone('chest',(0,-.25,.82),(0,-.70,.86),'spine')
bone('neck',(0,-.70,.86),(0,-.99,1.05),'chest')
bone('head',(0,-.99,1.05),(0,-1.25,1.09),'neck')
for k,s in [('L',1),('R',-1)]:
 bone('ear'+k,(s*.162,-1.024,1.22),(s*.186,-1.024,1.310),'head')
 for name,y,points,parent in [('front',-.59,[(s*.19,-.59,.85),(s*.250,-.565,.44),(s*.248,-.65,.105),(s*.250,-.79,.058)],'chest'),
                             ('hind',.67,[(s*.21,.67,.85),(s*.264,.48,.45),(s*.252,.83,.17),(s*.253,.72,.065)],'pelvis')]:
  prefix=name+k;bone(prefix+'Upper',points[0],points[1],parent);bone(prefix+'Lower',points[1],points[2],prefix+'Upper');bone(prefix+'Paw',points[2],points[3],prefix+'Lower')
tail=[(0,.97,.81),(0,1.16,.76),(.018,1.38,.66),(.050,1.61,.53),(.095,1.86,.43),(.159,2.10,.40),(.229,2.34,.44),(.342,2.68,.58)]
for j in range(7):bone('tail'+str(j),tail[j],tail[j+1],'pelvis' if j==0 else 'tail'+str(j-1))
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
 if region in ('head','whisker'):return {'head':1}
 w=blend({'pelvis':1},{'spine':1},smooth((.55-y)/.65));w=blend(w,{'chest':1},smooth((-.0-y)/.58));w=blend(w,{'neck':1},smooth((-.63-y)/.34));w=blend(w,{'head':1},smooth((-.93-y)/.26))
 if y>.94 and (abs(x)<.28 or y>1.10):return blend(w,nearest_segments(p,['tail'+str(j) for j in range(7)]),smooth((y-.91)/.18))
 if y<-.94 and y>-1.12 and z>1.21 and abs(x)>.12:return blend({'head':1},{'ear'+('L' if x>0 else 'R'):1},smooth((z-1.21)/.10))
 if z<.43 and abs(x)>.10 and -.99<y<1.07:
  prefix=('front' if y<-.05 else 'hind')+('L' if x>0 else 'R');key=[prefix+s for s in ('Upper','Lower','Paw')]
  q=nearest_segments(p,key)
  base=blend(w,q,smooth((.93-z)/.52)*smooth((abs(x)-.035)/.235)*smooth((y+1.02)/.25)*smooth((1.10-y)/.19))
  direct=blend(q,{prefix+'Paw':1},smooth((.18-z)/.075))
  return blend(base,direct,smooth((.43-z)/.20))
 if z<.88 and abs(x)>.055 and -.98<y<1.06:
  prefix=('front' if y<-.05 else 'hind')+('L' if x>0 else 'R');key=[prefix+s for s in ('Upper','Lower','Paw')]
  return blend(w,nearest_segments(p,key),smooth((.93-z)/.52)*smooth((abs(x)-.035)/.235)*smooth((y+1.02)/.25)*smooth((1.10-y)/.19))
 return w
for o in meshes:
 o.hide_set(False);o.hide_render=False;reg={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')};regions=[next((reg[g.group] for g in v.groups if g.group in reg),'body') for v in o.data.vertices]
 for g in list(o.vertex_groups):o.vertex_groups.remove(g)
 groups={k:o.vertex_groups.new(name=k) for k in bones if k!='root'}
 for v,region in zip(o.data.vertices,regions):
  w=weights(v.co,region);w={k:t for k,t in w.items() if t>1e-5};w=dict(sorted(w.items(),key=lambda a:-a[1])[:4]);total=sum(w.values());assert total>0
  for k,t in w.items():groups[k].add([v.index],t/total,'REPLACE')
 o.parent=rig;mod=o.modifiers.new('SnowLeopard skinning','ARMATURE');mod.object=rig;o['asset_id']=aid;o['lod']=o.name.rsplit('_',1)[1]
# Use anatomical world-space hinge vectors transformed into each rest basis.
axis={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((1,0,0)) for n in bones};side={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((0,0,1)) for n in bones}
clips=['idle','walk','trot','run','stalk','alert','drink','groom','rest','rise','cliff_step','tail_balance','pounce','hurt','death']
def pose(name,t):
 cyc=t*2*pi;p={n:Vector((0,0,0)) for n in bones};height=0
 def a(n,v):p[n]+=axis[n]*v
 def s(n,v):p[n]+=side[n]*v
 def leg(k,h,dy,dz):
  # Analytic two-link sagittal IK from actual sculpted joint endpoints.
  # The ankle follows a controlled arc, while the paw stays level in stance.
  A,B=bones[k+'Upper'];_,C=bones[k+'Lower'];v=B-A;w=C-B
  L1=math.hypot(v.y,v.z);L2=math.hypot(w.y,w.z)
  r1=math.atan2(v.z,v.y);r2=math.atan2(w.z,w.y);restbend=r2-r1
  while restbend>pi:restbend-=2*pi
  while restbend<-pi:restbend+=2*pi
  Y=C.y-A.y+dy;Z=C.z-A.z-h+dz
  dist=math.hypot(Y,Z);clamp=max(abs(L1-L2)+.015,min(L1+L2-.012,dist))
  Y*=clamp/max(dist,1e-6);Z*=clamp/max(dist,1e-6)
  elbow=(1 if restbend>=0 else -1)*math.acos(max(-1,min(1,(clamp*clamp-L1*L1-L2*L2)/(2*L1*L2))))
  shoulder=math.atan2(Z,Y)-math.atan2(L2*sin(elbow),L1+L2*cos(elbow))
  th1=shoulder-r1;th2=elbow-restbend
  for angle in (th1,th2):assert math.isfinite(angle)
  a(k+'Upper',th1);a(k+'Lower',th2);a(k+'Paw',-(th1+th2))
 pulse=sin(pi*t)**2;keys=['hindL','frontL','hindR','frontR']
 a('chest',.012*sin(cyc));s('tail0',.07*sin(cyc));s('tail1',.09*sin(cyc+.25));s('tail2',.10*sin(cyc+.50));s('tail3',.11*sin(cyc+.75));s('tail4',.10*sin(cyc+1));s('tail5',.09*sin(cyc+1.2));s('tail6',.08*sin(cyc+1.5));s('earL',.07*sin(cyc));s('earR',-.06*sin(cyc+.8))
 if name in ('walk','trot','run','stalk'):
  stride={'walk':.14,'trot':.18,'run':.20,'stalk':.08}[name]
  lift={'walk':.10,'trot':.13,'run':.17,'stalk':.055}[name]
  offsets={'walk':[0,pi*.5,pi,pi*1.5],'trot':[0,pi,pi,0],'run':[0,.7,2.8,3.5],'stalk':[0,pi*.5,pi,pi*1.5]}[name]
  height=(-.12 if name=='stalk' else -.05 if name=='run' else -.025)+.021*sin(cyc*2)
  for j,k in enumerate(keys):
   v=cyc+offsets[j];leg(k,height,stride*cos(v),lift*max(0,sin(v)))
  a('head',.035*sin(cyc+.7));a('spine',.055*sin(cyc) if name=='run' else .018*sin(cyc))
  if name=='stalk':a('neck',.22);a('head',-.08)
 elif name in ('drink','groom'):
  height=-.14*pulse if name=='drink' else -.10*pulse
  for k in keys:leg(k,height,-.09*pulse if k.startswith('front') else .03*pulse,.08*pulse if k=='frontL' and name=='groom' else 0)
  a('neck',.74*pulse if name=='drink' else .44*pulse);a('head',.29*pulse if name=='drink' else .20*pulse)
  if name=='groom':s('head',.28*pulse)
 elif name=='alert':a('neck',-.14*pulse);s('head',.16*sin(cyc)*pulse);s('earL',.12*pulse)
 elif name=='cliff_step':
  v=pulse;height=-.055*v;a('neck',.13*v);a('head',.04*v)
  for k in keys:leg(k,height,.10*v if k=='frontL' else -.025*v,.10*v if k=='frontL' else 0)
  for j in range(7):s('tail'+str(j),.08*v*sin(j*.45+.5))
 elif name=='tail_balance':
  v=pulse;a('head',.06*v);s('neck',.08*v)
  for j in range(7):s('tail'+str(j),(.11+.025*j)*sin(cyc*.9+j*.20)*v)
 elif name in ('rest','rise'):
  v=smooth(t) if name=='rest' else 1-smooth(t);height=-.18*v;a('neck',.13*v)
  for k in keys:leg(k,height,-.12*v if k.startswith('front') else -.035*v,0)
 elif name=='pounce':
  v=pulse;height=.24*v;a('spine',-.07*v)
  # Paws tuck then reach as body leaves ground; never pin airborne frames to the floor.
  for k in keys:leg(k,0,-.15*v if k.startswith('front') else .12*v,.17*v)
 elif name=='hurt':
  height=-.035*pulse
  for k in keys:leg(k,height,.04*pulse if k=='frontL' else 0,.085*pulse if k=='frontL' else 0)
  a('head',.08*pulse)
 elif name=='death':
  v=smooth(t)
  p['root']+=arm.bones['root'].matrix_local.to_3x3().inverted()@Vector((0,1,0))*1.48*v;height=-.40*v
  for k in keys:a(k+'Upper',.20*v);a(k+'Lower',-.27*v)
 return p,height

rig.animation_data_create()
for name in clips:
 duration={'walk':48,'trot':32,'run':24,'stalk':64}.get(name,72)
 action=bpy.data.actions.new(name);rig.animation_data.action=action
 for f in range(1,duration+2,4):
  phase=(f-1)/duration;poses,h=pose(name,phase)
  for n,b in rig.pose.bones.items():
   b.rotation_mode='XYZ';b.rotation_euler=poses[n];b.location=(0,h*S,0) if n=='root' else (0,0,0);b.keyframe_insert('rotation_euler',frame=f,group=n);b.keyframe_insert('location',frame=f,group=n)
 body=meshes[2]
 for f in range(1,duration+2,4):
  scene.frame_set(f);bpy.context.view_layer.update();ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();mn=min((ev.matrix_world@v.co).z for v in me.vertices);ev.to_mesh_clear()
  rb=rig.pose.bones['root'];rb.location.y+=(max(0,.006-mn) if name=='pounce' else .006-mn);rb.keyframe_insert('location',frame=f,group='root')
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

