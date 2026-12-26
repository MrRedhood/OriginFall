"""Original fox quadruped skin and in-place locomotion / behavior clips.
All art and animation authoring only; no gameplay logic.
"""
import bpy, math,sys,json
from pathlib import Path
from mathutils import Vector,Quaternion
from math import sin,cos,pi
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000007';title='Red_Fox';scene=bpy.context.scene;scene.render.fps=24;S=.44
meshes=[bpy.data.objects[aid+'_'+lod] for lod in ('MASTER','HQ','R0','R1')]
arm=bpy.data.armatures.new(title+' skeleton');rig=bpy.data.objects.new(aid+'_RIG',arm);scene.collection.objects.link(rig);rig.show_in_front=True
bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);bpy.context.view_layer.objects.active=rig;bpy.ops.object.mode_set(mode='EDIT');bones={}
def bone(n,h,t,parent=None):
 b=arm.edit_bones.new(n);b.head=Vector(h)*S;b.tail=Vector(t)*S
 if parent:b.parent=arm.edit_bones[parent]
 bones[n]=(Vector(h),Vector(t));return b
bone('root',(0,0,.65),(0,0,.95)).use_deform=False
bone('pelvis',(0,.51,.77),(0,.17,.77),'root')
bone('spine',(0,.17,.77),(0,-.22,.78),'pelvis')
bone('chest',(0,-.22,.78),(0,-.57,.82),'spine')
bone('neck',(0,-.57,.82),(0,-.96,1.04),'chest')
bone('head',(0,-.96,1.04),(0,-1.37,1.00),'neck')
for k,s in [('L',1),('R',-1)]:
 bone('ear'+k,(s*.12,-1.0,1.14),(s*.186,-.975,1.425),'head')
 for name,y,points,parent in [('front',-.59,[(s*.108,-.51,.82),(s*.137,-.498,.40),(s*.138,-.522,.08),(s*.138,-.578,.038)],'chest'),
                             ('hind',.67,[(s*.108,.51,.78),(s*.146,.39,.415),(s*.14,.60,.12),(s*.14,.518,.042)],'pelvis')]:
  prefix=name+k;bone(prefix+'Upper',points[0],points[1],parent);bone(prefix+'Lower',points[1],points[2],prefix+'Upper');bone(prefix+'Paw',points[2],points[3],prefix+'Lower')
tail=[(0,.75,.75),(.04,1.31,.44),(.18,1.69,.36),(.38,1.98,.48)]
for j in range(3):bone('tail'+str(j),tail[j],tail[j+1],'pelvis' if j==0 else 'tail'+str(j-1))
bpy.ops.object.mode_set(mode='OBJECT')
def smooth(t):
 t=max(0,min(1,t));return t*t*(3-2*t)
def blend(a,b,t):return {k:(1-t)*a.get(k,0)+t*b.get(k,0) for k in a.keys()|b.keys()}
def nearest_segments(p,keys):
 vals=[]
 for key in keys:
  a,b=bones[key];v=b-a;t=max(0,min(1,(p-a).dot(v)/v.length_squared))
  dist=(p-(a+v*t)).length;vals.append((dist,key))
 vals.sort();a,b=vals[:2];g=math.exp(-max(0,b[0]-a[0])/.055);return {a[1]:1/(1+g),b[1]:g/(1+g)}
def weights(p,region):
 p=p/S;x,y,z=p
 if region=='head':
  if z>1.15 and -.12<y+1.0<.12 and abs(x)>.06:return blend({'head':1},{'ear'+('L' if x>0 else 'R'):1},smooth((z-1.13)/.24))
  return {'head':1}
 if region=='tail2':return {'tail2':1}
 if region=='mane':return blend({'neck':1},{'chest':1},smooth((y+.95)/.38))
 w=blend({'pelvis':1},{'spine':1},smooth((.48-y)/.55));w=blend(w,{'chest':1},smooth((-.0-y)/.49));w=blend(w,{'neck':1},smooth((-.52-y)/.29));w=blend(w,{'head':1},smooth((-.84-y)/.23))
 if y>.73 and abs(x)<.45:return blend(w,nearest_segments(p,['tail0','tail1','tail2']),smooth((y-.70)/.18))
 if -.12<y+1.0<.12 and z>1.15 and abs(x)>.06:return blend({'head':1},{'ear'+('L' if x>0 else 'R'):1},smooth((z-1.13)/.24))
 if z<.80 and abs(x)>.068 and -.79<y<.77:
  prefix=('front' if y<-.05 else 'hind')+('L' if x>0 else 'R');key=[prefix+s for s in ('Upper','Lower','Paw')]
  return blend(w,nearest_segments(p,key),smooth((.80-z)/.30)*smooth((abs(x)-.048)/.064))
 return w
for o in meshes:
 o.hide_set(False);o.hide_render=False;reg={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')};regions=[next((reg[g.group] for g in v.groups if g.group in reg),'body') for v in o.data.vertices]
 for g in list(o.vertex_groups):o.vertex_groups.remove(g)
 groups={k:o.vertex_groups.new(name=k) for k in bones if k!='root'}
 for v,region in zip(o.data.vertices,regions):
  w=weights(v.co,region);w={k:t for k,t in w.items() if t>1e-5};w=dict(sorted(w.items(),key=lambda a:-a[1])[:4]);total=sum(w.values());assert total>0
  for k,t in w.items():groups[k].add([v.index],t/total,'REPLACE')
 o.parent=rig;mod=o.modifiers.new('Fox skinning','ARMATURE');mod.object=rig;o['asset_id']=aid;o['lod']=o.name.rsplit('_',1)[1]
# Use anatomical world-space hinge vectors transformed into each rest basis.
axis={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((1,0,0)) for n in bones};side={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((0,0,1)) for n in bones}
clips=['idle','walk','trot','run','sniff_walk','alert','drink','groom','rest','rise','cache_dig','listen','leap','hurt','death']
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
 a('chest',.012*sin(cyc));s('tail0',.12*sin(cyc));s('tail1',.21*sin(cyc+.6));s('tail2',.17*sin(cyc+1.5));s('earL',.07*sin(cyc));s('earR',-.06*sin(cyc+.8))
 if name in ('walk','trot','run','sniff_walk'):
  stride={'walk':.17,'trot':.23,'run':.31,'sniff_walk':.09}[name]
  lift={'walk':.10,'trot':.13,'run':.22,'sniff_walk':.055}[name]
  offsets={'walk':[0,pi*.5,pi,pi*1.5],'trot':[0,pi,pi,0],'run':[0,.7,2.8,3.5],'sniff_walk':[0,pi*.5,pi,pi*1.5]}[name]
  height=(-.12 if name=='sniff_walk' else -.05 if name=='run' else -.025)+.021*sin(cyc*2)
  for j,k in enumerate(keys):
   v=cyc+offsets[j];leg(k,height,stride*cos(v),lift*max(0,sin(v)))
  a('head',.035*sin(cyc+.7));a('spine',.055*sin(cyc) if name=='run' else .018*sin(cyc))
  if name=='sniff_walk':a('neck',.43);a('head',.10)
 elif name in ('drink','groom'):
  height=-.22*pulse if name=='drink' else -.10*pulse
  for k in keys:leg(k,height,-.11*pulse if k.startswith('front') else .03*pulse,.08*pulse if k=='frontL' and name=='groom' else 0)
  a('neck',.55*pulse if name=='drink' else .48*pulse);a('head',.18*pulse if name=='drink' else .25*pulse)
  if name=='groom':s('head',.28*pulse)
 elif name=='alert':a('neck',-.14*pulse);s('head',.16*sin(cyc)*pulse);s('earL',.12*pulse)
 elif name=='cache_dig':
  height=-.13*pulse;a('neck',.35*pulse);a('head',.18*pulse)
  for j,k in enumerate(keys):leg(k,height,.12*sin(cyc*3+j*pi)*pulse if k.startswith('front') else 0,.13*max(0,sin(cyc*3+j*pi))*pulse if k.startswith('front') else 0)
 elif name=='listen':a('head',-.20*pulse);a('neck',-.12*pulse);s('head',.28*sin(cyc)*pulse);s('earL',.28*sin(cyc+.8));s('earR',-.26*sin(cyc+.2))
 elif name in ('rest','rise'):
  v=smooth(t) if name=='rest' else 1-smooth(t);height=-.38*v;a('neck',.13*v);a('tail0',.16*v);a('tail1',.06*v);s('tail0',.80*v);s('tail1',.70*v);s('tail2',.40*v)
  for k in keys:leg(k,height,-.22*v if k.startswith('front') else -.06*v,0)
 elif name=='leap':
  v=pulse;height=.31*v;a('spine',-.07*v)
  # Paws tuck then reach as body leaves ground; never pin airborne frames to the floor.
  for k in keys:leg(k,0,-.18*v if k.startswith('front') else .14*v,.21*v)
 elif name=='hurt':
  height=-.035*pulse
  for k in keys:leg(k,height,.04*pulse if k=='frontL' else 0,.085*pulse if k=='frontL' else 0)
  a('head',.08*pulse)
 elif name=='death':
  v=smooth(t)
  p['root']+=arm.bones['root'].matrix_local.to_3x3().inverted()@Vector((0,1,0))*1.48*v;height=-.32*v
  for k in keys:a(k+'Upper',.20*v);a(k+'Lower',-.27*v)
 return p,height

rig.animation_data_create()
for name in clips:
 duration={'walk':48,'trot':32,'run':24,'sniff_walk':64}.get(name,72)
 action=bpy.data.actions.new(name);rig.animation_data.action=action
 for f in range(1,duration+2,4):
  phase=(f-1)/duration;poses,h=pose(name,phase)
  for n,b in rig.pose.bones.items():
   b.rotation_mode='XYZ';b.rotation_euler=poses[n];b.location=(0,h*S,0) if n=='root' else (0,0,0);b.keyframe_insert('rotation_euler',frame=f,group=n);b.keyframe_insert('location',frame=f,group=n)
 body=meshes[2]
 for f in range(1,duration+2,4):
  scene.frame_set(f);bpy.context.view_layer.update();ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();mn=min((ev.matrix_world@v.co).z for v in me.vertices);ev.to_mesh_clear()
  rb=rig.pose.bones['root'];rb.location.y+=(max(0,.006-mn) if name=='leap' else .006-mn);rb.keyframe_insert('location',frame=f,group='root')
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
