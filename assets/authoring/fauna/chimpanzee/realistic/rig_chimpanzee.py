"""Original chimpanzee quadruped skin and in-place locomotion / behavior clips.
All art and animation authoring only; no gameplay logic.
"""
import bpy, math,sys,json
from pathlib import Path
from mathutils import Vector,Quaternion
from math import sin,cos,pi
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000012';title='Chimpanzee';scene=bpy.context.scene;scene.render.fps=24;S=1.0
meshes=[bpy.data.objects[aid+'_'+lod] for lod in ('MASTER','HQ','R0','R1')]
arm=bpy.data.armatures.new(title+' skeleton');rig=bpy.data.objects.new(aid+'_RIG',arm);scene.collection.objects.link(rig);rig.show_in_front=True
bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);bpy.context.view_layer.objects.active=rig;bpy.ops.object.mode_set(mode='EDIT');bones={}
def bone(n,h,t,parent=None):
 b=arm.edit_bones.new(n);b.head=Vector(h)*S;b.tail=Vector(t)*S
 if parent:b.parent=arm.edit_bones[parent]
 bones[n]=(Vector(h),Vector(t));return b
bone('root',(0,.1,.73),(0,.1,1.03)).use_deform=False
bone('pelvis',(0,.35,.72),(0,.15,.84),'root')
bone('spine',(0,.15,.84),(0,-.06,.95),'pelvis')
bone('chest',(0,-.06,.95),(0,-.29,1.08),'spine')
bone('neck',(0,-.29,1.08),(0,-.55,1.17),'chest')
bone('head',(0,-.55,1.17),(0,-.78,1.19),'neck')
for k,sign in [('L',1),('R',-1)]:
 bone('ear'+k,(sign*.152,-.61,1.216),(sign*.224,-.61,1.235),'head')
 for name,points,parent in [('front',[(sign*.25,-.29,1.05),(sign*.388,-.27,.52),(sign*.409,-.52,.105),(sign*.409,-.60,.053)],'chest'),('hind',[(sign*.13,.36,.80),(sign*.222,.21,.39),(sign*.255,.44,.08),(sign*.25,.29,.042)],'pelvis')]:
  prefix=name+k;bone(prefix+'Upper',points[0],points[1],parent);bone(prefix+'Lower',points[1],points[2],prefix+'Upper');bone(prefix+'Paw',points[2],points[3],prefix+'Lower')
 bone('knuckle'+k,(sign*.409,-.59,.085),(sign*.409,-.60,.04),'front'+k+'Paw')
 bone('greatToe'+k,(sign*.194,.30,.043),(sign*.170,.21,.026),'hind'+k+'Paw')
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
 w=blend({'pelvis':1},{'spine':1},smooth((.39-y)/.39));w=blend(w,{'chest':1},smooth((.13-y)/.43));w=blend(w,{'neck':1},smooth((-.31-y)/.24));w=blend(w,{'head':1},smooth((-.45-y)/.21))
 if abs(y+.61)<.09 and 1.14<z<1.30 and .14<abs(x)<.234:return blend({'head':1},{'ear'+('L' if x>0 else 'R'):1},smooth((abs(x)-.15)/.07))
 if z<1.18 and abs(x)>.20 and y<.08:
  side='L' if x>0 else 'R';keys=['front'+side+s for s in ('Upper','Lower','Paw')];q=nearest_segments(p,keys)
  if z<.14 and y<-.55:q=blend(q,{'knuckle'+side:1},smooth((.14-z)/.095)*smooth((-.55-y)/.05))
  return blend(w,q,smooth((abs(x)-.20)/.16)*smooth((1.18-z)/.34))
 if z<.80 and abs(x)>.07 and y>.10:
  side='L' if x>0 else 'R';keys=['hind'+side+s for s in ('Upper','Lower','Paw')];q=nearest_segments(p,keys)
  if z<.10 and .12<abs(x)<.21 and y<.31:q=blend(q,{'greatToe'+side:1},smooth((.11-z)/.08)*smooth((.31-y)/.09))
  return blend(w,q,smooth((.81-z)/.28)*smooth((abs(x)-.065)/.105))
 return w
for o in meshes:
 o.hide_set(False);o.hide_render=False;reg={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')};regions=[next((reg[g.group] for g in v.groups if g.group in reg),'body') for v in o.data.vertices]
 for g in list(o.vertex_groups):o.vertex_groups.remove(g)
 groups={k:o.vertex_groups.new(name=k) for k in bones if k!='root'}
 for v,region in zip(o.data.vertices,regions):
  w=weights(v.co,region);w={k:t for k,t in w.items() if t>1e-5};w=dict(sorted(w.items(),key=lambda a:-a[1])[:4]);total=sum(w.values());assert total>0
  for k,t in w.items():groups[k].add([v.index],t/total,'REPLACE')
 o.parent=rig;mod=o.modifiers.new('Chimpanzee skinning','ARMATURE');mod.object=rig;o['asset_id']=aid;o['lod']=o.name.rsplit('_',1)[1]
# Use anatomical world-space hinge vectors transformed into each rest basis.
axis={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((1,0,0)) for n in bones};side={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((0,0,1)) for n in bones}
clips=['idle','walk','trot','run','sniff_walk','alert','drink','groom','rest','rise','tool_use','listen','stretch','hurt','death']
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
 a('chest',.013*sin(cyc));s('spine',.009*sin(cyc));s('earL',.07*sin(cyc));s('earR',-.06*sin(cyc+.8))
 if name in ('walk','trot','run','sniff_walk'):
  stride={'walk':.16,'trot':.22,'run':.275,'sniff_walk':.075}[name]
  lift={'walk':.067,'trot':.09,'run':.14,'sniff_walk':.04}[name]
  offsets={'walk':[0,pi*.5,pi,pi*1.5],'trot':[0,pi,pi,0],'run':[0,.7,2.8,3.5],'sniff_walk':[0,pi*.5,pi,pi*1.5]}[name]
  height=(-.12 if name=='sniff_walk' else -.05 if name=='run' else -.025)+.021*sin(cyc*2)
  for j,k in enumerate(keys):
   v=cyc+offsets[j];leg(k,height,stride*cos(v),lift*max(0,sin(v)))
  a('head',.035*sin(cyc+.7));a('spine',.055*sin(cyc) if name=='run' else .018*sin(cyc))
  if name=='sniff_walk':a('neck',.28);a('head',.13)
 elif name in ('drink','groom'):
  height=-.18*pulse if name=='drink' else -.10*pulse
  for k in keys:leg(k,height,-.11*pulse if k.startswith('front') else .03*pulse,.08*pulse if k=='frontL' and name=='groom' else 0)
  a('neck',.40*pulse if name=='drink' else .27*pulse);a('head',.18*pulse if name=='drink' else .22*pulse)
  if name=='groom':s('head',.28*pulse)
 elif name=='alert':a('neck',-.14*pulse);s('head',.16*sin(cyc)*pulse);s('earL',.12*pulse)
 elif name=='tool_use':
  # Chimp-specific investigatory manipulation: crouch on three supports, lift right hand and explore with probing fingers.
  v=pulse;height=-.09*v
  for k in ('hindL','hindR','frontL'):leg(k,height,-.04*v if k=='frontL' else .03*v,0)
  a('neck',.15*v);a('head',.12*v);s('head',-.10*v)
  a('frontRUpper',-.42*v);a('frontRLower',.52*v+.13*sin(cyc*4)*v);a('frontRPaw',.16*v+.11*sin(cyc*4)*v);s('frontRUpper',.19*v);a('knuckleR',.20*v)
 elif name=='listen':a('head',-.20*pulse);a('neck',-.12*pulse);s('head',.28*sin(cyc)*pulse);s('earL',.28*sin(cyc+.8));s('earR',-.26*sin(cyc+.2))
 elif name in ('rest','rise'):
  v=smooth(t) if name=='rest' else 1-smooth(t);height=-.20*v;a('neck',.10*v);a('spine',-.04*v)
  for k in keys:leg(k,height,-.22*v if k.startswith('front') else -.06*v,0)
 elif name=='stretch':
  v=pulse;height=-.14*v;a('chest',.08*v);a('neck',.22*v)
  for k in keys:leg(k,height,-.25*v if k.startswith('front') else .06*v,0)
 elif name=='hurt':
  height=-.035*pulse
  for k in keys:leg(k,height,.04*pulse if k=='frontL' else 0,.085*pulse if k=='frontL' else 0)
  a('head',.08*pulse)
 elif name=='death':
  v=smooth(t)
  p['root']+=arm.bones['root'].matrix_local.to_3x3().inverted()@Vector((0,1,0))*1.48*v;height=-.18*v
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

