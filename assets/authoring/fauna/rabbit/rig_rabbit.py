"""Original rabbit quadruped skin and in-place locomotion / behavior clips.
All art and animation authoring only; no gameplay logic.
"""
import bpy, math,sys,json
from pathlib import Path
from mathutils import Vector,Quaternion
from math import sin,cos,pi
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000031';title='Rabbit';scene=bpy.context.scene;scene.render.fps=24;S=.23
meshes=[bpy.data.objects[aid+'_'+lod] for lod in ('MASTER','HQ','R0','R1')]
arm=bpy.data.armatures.new(title+' skeleton');rig=bpy.data.objects.new(aid+'_RIG',arm);scene.collection.objects.link(rig);rig.show_in_front=True
bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);bpy.context.view_layer.objects.active=rig;bpy.ops.object.mode_set(mode='EDIT');bones={}
def bone(n,h,t,parent=None):
 b=arm.edit_bones.new(n);b.head=Vector(h)*S;b.tail=Vector(t)*S
 if parent:b.parent=arm.edit_bones[parent]
 bones[n]=(Vector(h),Vector(t));return b
bone('root',(0,.06,.58),(0,.06,.83)).use_deform=False
bone('pelvis',(0,.43,.64),(0,.18,.64),'root')
bone('spine',(0,.18,.64),(0,-.18,.61),'pelvis')
bone('chest',(0,-.18,.61),(0,-.48,.62),'spine')
bone('neck',(0,-.48,.62),(0,-.72,.84),'chest')
bone('head',(0,-.72,.84),(0,-1.14,.724),'neck')
for k,s in [('L',1),('R',-1)]:
 bone('ear'+k,(s*.073,-.722,.968),(s*.132,-.655,1.184),'head')
 bone('earTip'+k,(s*.132,-.655,1.184),(s*.170,-.590,1.454),'ear'+k)
 for name,points,parent in [('front',[(s*.116,-.44,.56),(s*.146,-.43,.35),(s*.151,-.51,.092),(s*.151,-.65,.055)],'chest'),
                            ('hind',[(s*.206,.45,.66),(s*.282,.15,.27),(s*.265,.44,.082),(s*.264,.09,.059)],'pelvis')]:
  prefix=name+k;bone(prefix+'Upper',points[0],points[1],parent);bone(prefix+'Lower',points[1],points[2],prefix+'Upper');bone(prefix+'Paw',points[2],points[3],prefix+'Lower')
tail=[(0,.70,.56),(0,.80,.578),(0,.91,.592),(0,.965,.581)]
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
 vals.sort();a,b=vals[:2];g=math.exp(-max(0,b[0]-a[0])/.080);return {a[1]:1/(1+g),b[1]:g/(1+g)}
def weights(p,region):
 p=p/S;x,y,z=p
 if region in ('head','whisker'):return {'head':1}
 if region in ('earL','earR'):
  k=region[-1];w=blend({'head':1},{'ear'+k:1},smooth((z-.965)/.15));return blend(w,{'earTip'+k:1},smooth((z-1.13)/.20))
 w=blend({'pelvis':1},{'spine':1},smooth((.44-y)/.63));w=blend(w,{'chest':1},smooth((.0-y)/.48));w=blend(w,{'neck':1},smooth((-.42-y)/.28));w=blend(w,{'head':1},smooth((-.64-y)/.24)*smooth((z-.58)/.20))
 if y>.72 and abs(x)<.15 and z>.44:return blend(w,nearest_segments(p,['tail0','tail1','tail2']),smooth((y-.70)/.19)*smooth((.15-abs(x))/.09))
 if z<.60 and abs(x)>.04 and -.76<y<.78:
  prefix=('front' if y<-.13 else 'hind')+('L' if x>0 else 'R');key=[prefix+s for s in ('Upper','Lower','Paw')]
  q=nearest_segments(p,key)
  if prefix.startswith('hind'):
   strength=smooth((.72-z)/.54)*smooth((abs(x)-.03)/.21)*smooth((y+.15)/.22)
  else:strength=smooth((.59-z)/.46)*smooth((abs(x)-.03)/.11)*smooth((-.12-y)/.22)
  base=blend(w,q,strength)
  direct=blend(q,{prefix+'Paw':1},smooth((.15-z)/.085));return blend(base,direct,smooth((.31-z)/.18)*smooth((abs(x)-.04)/.10))
 return w
for o in meshes:
 o.hide_set(False);o.hide_render=False;reg={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')};regions=[next((reg[g.group] for g in v.groups if g.group in reg),'body') for v in o.data.vertices]
 for g in list(o.vertex_groups):o.vertex_groups.remove(g)
 groups={k:o.vertex_groups.new(name=k) for k in bones if k!='root'}
 for v,region in zip(o.data.vertices,regions):
  w=weights(v.co,region);w={k:t for k,t in w.items() if t>1e-5};w=dict(sorted(w.items(),key=lambda a:-a[1])[:4]);total=sum(w.values());assert total>0
  for k,t in w.items():groups[k].add([v.index],t/total,'REPLACE')
 o.parent=rig;mod=o.modifiers.new('Rabbit skinning','ARMATURE');mod.object=rig;o['asset_id']=aid;o['lod']=o.name.rsplit('_',1)[1]
# Use anatomical world-space hinge vectors transformed into each rest basis.
axis={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((1,0,0)) for n in bones};side={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((0,0,1)) for n in bones}
clips=['idle','hop','bound','run','sniff','alert','forage','groom','crouch','rise','thump','ear_scan','burrow_dig','hurt','death']
def pose(name,t):
 cyc=t*2*pi;p={n:Vector((0,0,0)) for n in bones};height=0
 def a(n,v):p[n]+=axis[n]*v
 def s(n,v):p[n]+=side[n]*v
 def leg(k,h,dy,dz):
  # Analytic paired hind and front limb arcs, conservative joint limits.
  A,B=bones[k+'Upper'];_,C=bones[k+'Lower'];v=B-A;w=C-B
  L1=math.hypot(v.y,v.z);L2=math.hypot(w.y,w.z);r1=math.atan2(v.z,v.y);r2=math.atan2(w.z,w.y);restbend=r2-r1
  while restbend>pi:restbend-=2*pi
  while restbend<-pi:restbend+=2*pi
  Y=C.y-A.y+dy;Z=C.z-A.z-h+dz
  dist=math.hypot(Y,Z);clamp=max(abs(L1-L2)+.013,min(L1+L2-.010,dist));Y*=clamp/max(dist,1e-6);Z*=clamp/max(dist,1e-6)
  elbow=(1 if restbend>=0 else -1)*math.acos(max(-1,min(1,(clamp*clamp-L1*L1-L2*L2)/(2*L1*L2))))
  shoulder=math.atan2(Z,Y)-math.atan2(L2*sin(elbow),L1+L2*cos(elbow));th1=shoulder-r1;th2=elbow-restbend
  a(k+'Upper',th1);a(k+'Lower',th2);a(k+'Paw',-(th1+th2)*.88)
 pulse=sin(pi*t)**2;keys=['hindL','frontL','hindR','frontR']
 a('chest',.012*sin(cyc));a('head',.018*sin(cyc));s('tail0',.075*sin(cyc));s('tail1',.085*sin(cyc+.6));s('tail2',.075*sin(cyc+1.1));s('earL',.07*sin(cyc));s('earR',-.06*sin(cyc+.8));a('earTipL',.09*sin(cyc+.4));a('earTipR',-.08*sin(cyc+.9))
 if name in ('hop','bound','run'):
  # Synchronous paired hind push, aerial tuck, forepaw reach; bounded in-place takeoff and landing.
  high={'hop':.13,'bound':.21,'run':.18}[name];height=high*pulse
  a('spine',-.065*sin(cyc));a('chest',.045*sin(cyc));a('head',.04*sin(cyc+.6))
  for k in keys:
   front=k.startswith('front');dy=(-.10 if front else .12)*sin(cyc);dz=(.075 if front else .11)*pulse
   leg(k,0,dy,dz)
  a('earL',-.13*pulse);a('earR',-.12*pulse);a('earTipL',-.17*pulse);a('earTipR',-.15*pulse)
 elif name=='sniff':
  v=pulse;a('head',.10*v+.03*sin(cyc*2)*v);a('neck',.10*v);s('head',.12*sin(cyc)*v);s('earL',.15*v);s('earR',-.11*v)
 elif name=='alert':
  a('neck',-.14*pulse);a('head',-.08*pulse);s('head',.14*sin(cyc)*pulse);s('earL',.13*pulse);s('earR',-.15*pulse)
 elif name=='forage':
  v=pulse;height=-.055*v;a('neck',.30*v);a('head',.18*v)
  for k in keys:leg(k,height,-.03*v if k.startswith('front') else .02*v,0)
 elif name=='groom':
  v=pulse;height=-.04*v;a('neck',.23*v);a('head',.18*v);s('head',.16*v)
  for k in keys:leg(k,height,-.03*v if k.startswith('front') else 0,.085*v if k=='frontL' else 0)
 elif name in ('crouch','rise'):
  v=smooth(t) if name=='crouch' else 1-smooth(t);height=-.10*v;a('neck',.11*v)
  for k in keys:leg(k,height,-.04*v if k.startswith('front') else .035*v,0)
  a('earL',-.18*v);a('earR',-.16*v);a('earTipL',-.10*v);a('earTipR',-.09*v)
 elif name=='thump':
  v=pulse;height=-.025*v;a('head',-.07*v)
  for k in keys:leg(k,height,.07*v if k=='hindR' else 0,.13*v if k=='hindR' else 0)
 elif name=='ear_scan':
  v=pulse;s('head',.06*sin(cyc)*v);s('earL',.19*sin(cyc)*v);s('earR',-.22*sin(cyc+.6)*v);a('earTipL',.19*sin(cyc+.4)*v);a('earTipR',-.18*sin(cyc+.7)*v)
 elif name=='burrow_dig':
  v=pulse;height=-.05*v;a('neck',.18*v);a('head',.12*v)
  for k in keys:
   front=k.startswith('front');f=cyc+(pi if k.endswith('R') else 0);leg(k,height,.10*sin(f)*v if front else 0,.075*max(0,sin(f))*v if front else 0)
 elif name=='hurt':
  height=-.025*pulse
  for k in keys:leg(k,height,.03*pulse if k=='frontL' else 0,.06*pulse if k=='frontL' else 0)
  a('head',.06*pulse)
 elif name=='death':
  v=smooth(t);p['root']+=arm.bones['root'].matrix_local.to_3x3().inverted()@Vector((0,1,0))*1.50*v;height=-.25*v
  for k in keys:a(k+'Upper',.14*v);a(k+'Lower',-.20*v)
  a('earL',-.40*v);a('earR',-.36*v);a('earTipL',-.22*v);a('earTipR',-.20*v)
 return p,height

rig.animation_data_create()
for name in clips:
 duration={'hop':32,'bound':24,'run':20}.get(name,72)
 action=bpy.data.actions.new(name);rig.animation_data.action=action
 for f in range(1,duration+2,4):
  phase=(f-1)/duration;poses,h=pose(name,phase)
  for n,b in rig.pose.bones.items():
   b.rotation_mode='XYZ';b.rotation_euler=poses[n];b.location=(0,h*S,0) if n=='root' else (0,0,0);b.keyframe_insert('rotation_euler',frame=f,group=n);b.keyframe_insert('location',frame=f,group=n)
 body=meshes[2]
 for f in range(1,duration+2):
  scene.frame_set(f);bpy.context.view_layer.update();ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();mn=min((ev.matrix_world@v.co).z for v in me.vertices);ev.to_mesh_clear()
  rb=rig.pose.bones['root'];rb.location.y+=(max(0,.002-mn) if name in ('hop','bound','run') else .002-mn);rb.keyframe_insert('location',frame=f,group='root')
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

