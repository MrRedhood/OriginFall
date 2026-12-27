"""Original baboon quadruped skin and in-place locomotion / behavior clips.
All art and animation authoring only; no gameplay logic.
"""
import bpy, math,sys,json
from pathlib import Path
from mathutils import Vector,Quaternion
from math import sin,cos,pi
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000013';title='Baboon';scene=bpy.context.scene;scene.render.fps=24;S=1.0
meshes=[bpy.data.objects[aid+'_'+lod] for lod in ('MASTER','HQ','R0','R1')]
arm=bpy.data.armatures.new(title+' skeleton');rig=bpy.data.objects.new(aid+'_RIG',arm);scene.collection.objects.link(rig);rig.show_in_front=True
bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);bpy.context.view_layer.objects.active=rig;bpy.ops.object.mode_set(mode='EDIT');bones={}
def bone(n,h,t,parent=None):
 b=arm.edit_bones.new(n);b.head=Vector(h)*S;b.tail=Vector(t)*S
 if parent:b.parent=arm.edit_bones[parent]
 bones[n]=(Vector(h),Vector(t));return b
bone('root',(0,.10,.62),(0,.10,.92)).use_deform=False
bone('pelvis',(0,.29,.62),(0,.12,.65),'root')
bone('spine',(0,.12,.65),(0,-.06,.68),'pelvis')
bone('chest',(0,-.06,.68),(0,-.26,.71),'spine')
bone('neck',(0,-.26,.71),(0,-.50,.85),'chest')
bone('head',(0,-.50,.85),(0,-.78,.80),'neck')
bone('tailA',(0,.35,.65),(0,.55,.88),'pelvis')
bone('tailB',(0,.55,.88),(0,.66,.97),'tailA')
bone('tailC',(0,.66,.97),(0,.79,.74),'tailB')
bone('tailD',(0,.79,.74),(0,.96,.32),'tailC')
for k,sign in [('L',1),('R',-1)]:
 bone('ear'+k,(sign*.112,-.49,.86),(sign*.159,-.49,.875),'head')
 for name,points,parent in [('front',[(sign*.146,-.26,.69),(sign*.170,-.23,.40),(sign*.171,-.38,.112),(sign*.171,-.445,.03)],'chest'),('hind',[(sign*.116,.28,.65),(sign*.154,.135,.35),(sign*.156,.38,.08),(sign*.158,.235,.032)],'pelvis')]:
  prefix=name+k;bone(prefix+'Upper',points[0],points[1],parent);bone(prefix+'Lower',points[1],points[2],prefix+'Upper');bone(prefix+'Paw',points[2],points[3],prefix+'Lower')
 bone('knuckle'+k,(sign*.171,-.43,.04),(sign*.171,-.482,.023),'front'+k+'Paw')
 bone('greatToe'+k,(sign*.125,.24,.034),(sign*.105,.19,.024),'hind'+k+'Paw')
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
 if region=='head':return {'head':1}
 w=blend({'pelvis':1},{'spine':1},smooth((.33-y)/.32));w=blend(w,{'chest':1},smooth((.07-y)/.34));w=blend(w,{'neck':1},smooth((-.25-y)/.24));w=blend(w,{'head':1},smooth((-.42-y)/.22))
 if y>.42 and (z>.70 or y>.57) and abs(x)<.105:
  q=nearest_segments(p,['tailA','tailB','tailC','tailD'])
  return blend(w,q,smooth((y-.40)/.13))
 if abs(y+.49)<.062 and .81<z<.93 and .10<abs(x)<.18:return blend({'head':1},{'ear'+('L' if x>0 else 'R'):1},smooth((abs(x)-.106)/.055))
 if z<.77 and abs(x)>.025 and y<-.04:
  side='L' if x>0 else 'R';keys=['front'+side+s for s in ('Upper','Lower','Paw')];q=nearest_segments(p,keys)
  if z<.095 and y<-.41:q=blend(q,{'knuckle'+side:1},smooth((.10-z)/.065)*smooth((-.41-y)/.05))
  return blend(w,q,1.0 if z<.38 else smooth((abs(x)-.05)/.06)*smooth((.77-z)/.31))
 if z<.65 and abs(x)>.025 and y>=-.04 and y<.56:
  side='L' if x>0 else 'R';keys=['hind'+side+s for s in ('Upper','Lower','Paw')];q=nearest_segments(p,keys)
  if z<.085 and .08<abs(x)<.14 and y<.26:q=blend(q,{'greatToe'+side:1},smooth((.085-z)/.06)*smooth((.26-y)/.07))
  return blend(w,q,1.0 if z<.40 else smooth((.70-z)/.30)*smooth((abs(x)-.045)/.065))
 return w
for o in meshes:
 o.hide_set(False);o.hide_render=False;reg={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')};regions=[next((reg[g.group] for g in v.groups if g.group in reg),'body') for v in o.data.vertices]
 for g in list(o.vertex_groups):o.vertex_groups.remove(g)
 groups={k:o.vertex_groups.new(name=k) for k in bones if k!='root'}
 for v,region in zip(o.data.vertices,regions):
  w=weights(v.co,region);w={k:t for k,t in w.items() if t>1e-5};w=dict(sorted(w.items(),key=lambda a:-a[1])[:4]);total=sum(w.values());assert total>0
  for k,t in w.items():groups[k].add([v.index],t/total,'REPLACE')
 o.parent=rig;mod=o.modifiers.new('Baboon skinning','ARMATURE');mod.object=rig;o['asset_id']=aid;o['lod']=o.name.rsplit('_',1)[1]
# Use anatomical world-space hinge vectors transformed into each rest basis.
axis={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((1,0,0)) for n in bones};side={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((0,0,1)) for n in bones}
clips=['idle','walk','trot','run','sniff_walk','alert','drink','groom','rest','rise','alarm_call','listen','stretch','hurt','death']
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
 a('chest',.013*sin(cyc));a('tailA',.055*sin(cyc));s('tailB',.12*sin(cyc+.5));s('tailC',.16*sin(cyc+.8));s('tailD',.19*sin(cyc+1.1));s('spine',.009*sin(cyc));s('earL',.07*sin(cyc));s('earR',-.06*sin(cyc+.8))
 if name in ('walk','trot','run','sniff_walk'):
  stride={'walk':.12,'trot':.15,'run':.23,'sniff_walk':.055}[name]
  lift={'walk':.045,'trot':.075,'run':.11,'sniff_walk':.035}[name]
  offsets={'walk':[0,pi*.5,pi,pi*1.5],'trot':[0,pi,pi,0],'run':[0,.7,2.8,3.5],'sniff_walk':[0,pi*.5,pi,pi*1.5]}[name]
  height=(-.06 if name=='sniff_walk' else -.035 if name=='run' else -.025)+.021*sin(cyc*2)
  for j,k in enumerate(keys):
   v=cyc+offsets[j];leg(k,height,stride*cos(v),lift*max(0,sin(v)))
  a('head',.035*sin(cyc+.7));a('spine',.055*sin(cyc) if name=='run' else .018*sin(cyc))
  if name=='sniff_walk':a('neck',.28);a('head',.13)
 elif name in ('drink','groom'):
  height=-.075*pulse if name=='drink' else -.06*pulse
  for k in keys:leg(k,height,-.045*pulse if k.startswith('front') else .03*pulse,.08*pulse if k=='frontL' and name=='groom' else 0)
  a('neck',.53*pulse if name=='drink' else .25*pulse);a('head',.22*pulse if name=='drink' else .18*pulse)
  if name=='groom':s('head',.28*pulse)
 elif name=='alert':a('neck',-.14*pulse);s('head',.16*sin(cyc)*pulse);s('earL',.12*pulse)
 elif name=='alarm_call':
  # Visual alarm display reflecting visual species behavior; sound is not part of this asset.
  v=pulse;height=-.045*v
  for k in keys:leg(k,height,.025*v if k.startswith('front') else -.015*v,0)
  a('neck',-.26*v);a('head',-.18*v+.08*sin(cyc*4)*v);s('head',.18*sin(cyc*2)*v)
  a('tailA',-.19*v);a('tailB',.16*v);s('tailC',.25*sin(cyc*3)*v);s('tailD',.35*sin(cyc*3+.5)*v)
 elif name=='listen':a('head',-.20*pulse);a('neck',-.12*pulse);s('head',.28*sin(cyc)*pulse);s('earL',.28*sin(cyc+.8));s('earR',-.26*sin(cyc+.2))
 elif name in ('rest','rise'):
  v=smooth(t) if name=='rest' else 1-smooth(t);height=-.09*v;a('neck',.10*v);a('spine',-.04*v)
  for k in keys:leg(k,height,-.07*v if k.startswith('front') else -.04*v,0)
 elif name=='stretch':
  v=pulse;height=-.08*v;a('chest',.05*v);a('neck',.22*v)
  for k in keys:leg(k,height,-.07*v if k.startswith('front') else .035*v,0)
 elif name=='hurt':
  height=-.035*pulse
  for k in keys:leg(k,height,.04*pulse if k=='frontL' else 0,.085*pulse if k=='frontL' else 0)
  a('head',.08*pulse)
 elif name=='death':
  v=smooth(t)
  p['root']+=arm.bones['root'].matrix_local.to_3x3().inverted()@Vector((0,1,0))*1.48*v;height=-.14*v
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

