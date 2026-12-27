"""Original alligator quadruped skin and in-place locomotion / behavior clips.
All art and animation authoring only; no gameplay logic.
"""
import bpy, math,sys,json
from pathlib import Path
from mathutils import Vector,Quaternion
from math import sin,cos,pi
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='FAU-000036';title='Alligator';scene=bpy.context.scene;scene.render.fps=24;S=.90
meshes=[bpy.data.objects[aid+'_'+lod] for lod in ('MASTER','HQ','R0','R1')]
arm=bpy.data.armatures.new(title+' skeleton');rig=bpy.data.objects.new(aid+'_RIG',arm);scene.collection.objects.link(rig);rig.show_in_front=True
bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);bpy.context.view_layer.objects.active=rig;bpy.ops.object.mode_set(mode='EDIT');bones={}
def bone(n,h,t,parent=None):
 b=arm.edit_bones.new(n);b.head=Vector(h)*S;b.tail=Vector(t)*S
 if parent:b.parent=arm.edit_bones[parent]
 bones[n]=(Vector(h),Vector(t));return b
bone('root',(0,.10,.41),(0,.10,.66)).use_deform=False
bone('pelvis',(0,.58,.39),(0,.26,.41),'root')
bone('spine',(0,.26,.41),(0,-.25,.42),'pelvis')
bone('chest',(0,-.25,.42),(0,-.71,.42),'spine')
bone('neck',(0,-.71,.42),(0,-1.11,.48),'chest')
bone('head',(0,-1.11,.48),(0,-2.21,.384),'neck')
bone('jaw',(0,-1.13,.344),(0,-2.21,.327),'head')
for k,s in [('L',1),('R',-1)]:
 for name,points,parent in [('front',[(s*.212,-.55,.39),(s*.365,-.43,.245),(s*.438,-.62,.067),(s*.465,-.84,.024)],'chest'),
                            ('hind',[(s*.212,.57,.37),(s*.374,.47,.21),(s*.443,.56,.067),(s*.466,.33,.024)],'pelvis')]:
  prefix=name+k;bone(prefix+'Upper',points[0],points[1],parent);bone(prefix+'Lower',points[1],points[2],prefix+'Upper');bone(prefix+'Paw',points[2],points[3],prefix+'Lower')
tail=[(0,.84,.36),(0,1.24,.34),(0,1.73,.29),(0,2.25,.24),(0,2.77,.18),(0,3.29,.115)]
for j in range(5):bone('tail'+str(j),tail[j],tail[j+1],'pelvis' if j==0 else 'tail'+str(j-1))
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
 if region in ('head','eye','tooth_upper'):return {'head':1}
 if region in ('jaw','tooth_lower'):return {'jaw':1}
 if region=='tail':
  w=blend({'pelvis':1},{'tail0':1},smooth((y-.83)/.25))
  for k,offset,width in [('tail1',1.13,.33),('tail2',1.57,.36),('tail3',2.08,.37),('tail4',2.61,.39)]:w=blend(w,{k:1},smooth((y-offset)/width))
  return w
 w=blend({'pelvis':1},{'spine':1},smooth((.62-y)/.72));w=blend(w,{'chest':1},smooth((.02-y)/.59));w=blend(w,{'neck':1},smooth((-.57-y)/.42));w=blend(w,{'head':1},smooth((-.96-y)/.29))
 if z<.41 and abs(x)>.12 and -1.02<y<.86:
  prefix=('front' if y<-.10 else 'hind')+('L' if x>0 else 'R');key=[prefix+s for s in ('Upper','Lower','Paw')];q=nearest_segments(p,key)
  strength=smooth((.48-z)/.39)*smooth((abs(x)-.15)/.26)
  if z<.105 and abs(x)>.34:return {prefix+'Paw':1}
  base=blend(w,q,strength);direct=blend(q,{prefix+'Paw':1},smooth((.17-z)/.09));return blend(base,direct,smooth((.25-z)/.14)*smooth((abs(x)-.22)/.17))
 return w
for o in meshes:
 o.hide_set(False);o.hide_render=False;reg={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')};regions=[next((reg[g.group] for g in v.groups if g.group in reg),'body') for v in o.data.vertices]
 for g in list(o.vertex_groups):o.vertex_groups.remove(g)
 groups={k:o.vertex_groups.new(name=k) for k in bones if k!='root'}
 for v,region in zip(o.data.vertices,regions):
  w=weights(v.co,region);w={k:t for k,t in w.items() if t>1e-5};w=dict(sorted(w.items(),key=lambda a:-a[1])[:4]);total=sum(w.values());assert total>0
  for k,t in w.items():groups[k].add([v.index],t/total,'REPLACE')
 o.parent=rig;mod=o.modifiers.new('Alligator skinning','ARMATURE');mod.object=rig;o['asset_id']=aid;o['lod']=o.name.rsplit('_',1)[1]
# Use anatomical world-space hinge vectors transformed into each rest basis.
axis={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((1,0,0)) for n in bones};side={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((0,0,1)) for n in bones}
clips=['idle','walk','high_walk','swim','dive','jaw_open','bask','head_lift','rest','rise','tail_sweep','paddle','crawl','hurt','death']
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
 a('chest',.009*sin(cyc));a('head',.014*sin(cyc));s('tail0',.035*sin(cyc));s('tail1',.052*sin(cyc+.4));s('tail2',.061*sin(cyc+.8));s('tail3',.065*sin(cyc+1.2));s('tail4',.060*sin(cyc+1.6))
 if name in ('walk','high_walk'):
  stride=.085 if name=='walk' else .11;lift=.040 if name=='walk' else .060;height=(-.015+.008*sin(cyc*2)) if name=='walk' else .045
  offsets=[0,pi*.5,pi,pi*1.5] if name=='walk' else [0,pi,pi,0]
  for j,k in enumerate(keys):
   f=cyc+offsets[j];leg(k,height,stride*cos(f),lift*max(0,sin(f)))
  s('spine',.035*sin(cyc));s('tail0',.08*sin(cyc));s('tail1',.10*sin(cyc+.6))
 elif name in ('swim','paddle','dive'):
  # Aquatic visual motion only: front paws tucked, alternating webbed hind strokes and axial undulation.
  height=.08 if name=='swim' else .055 if name=='paddle' else .10*pulse
  for k in keys:
   if k.startswith('front'):leg(k,0,.05,.045)
   else:
    f=cyc+(pi if k.endswith('R') else 0);leg(k,0,.090*cos(f),.050*max(0,sin(f)))
  a('head',-.05 if name=='swim' else .13*pulse if name=='dive' else -.035);a('spine',.055*sin(cyc));a('pelvis',.055*sin(cyc-.55))
  for i,k in enumerate(('tail0','tail1','tail2','tail3','tail4')):
   a(k,.022*sin(cyc+i*.42));s(k,.16*sin(cyc+i*.45))
  if name=='dive':a('root',.13*pulse);a('neck',.18*pulse)
 elif name=='jaw_open':
  v=pulse;a('head',-.075*v);a('jaw',.29*v)
 elif name=='bask':
  v=pulse;height=-.03*v;a('head',-.045*v);a('jaw',.08*v)
  for k in keys:leg(k,height,0,0)
 elif name=='head_lift':
  v=pulse;a('neck',-.12*v);a('head',-.12*v)
 elif name in ('rest','rise'):
  v=smooth(t) if name=='rest' else 1-smooth(t);height=-.115*v;a('chest',.045*v);a('neck',.075*v)
  for k in keys:leg(k,height,.015*v,0)
 elif name=='tail_sweep':
  v=pulse
  for i,k in enumerate(('tail0','tail1','tail2','tail3','tail4')):s(k,.16*v*sin(1.2+i*.44))
  a('head',-.035*v)
 elif name=='crawl':
  height=-.065
  for j,k in enumerate(keys):f=cyc+j*pi*.5;leg(k,height,.075*cos(f),.025*max(0,sin(f)))
  s('spine',.05*sin(cyc))
 elif name=='hurt':
  height=-.025*pulse
  for k in keys:leg(k,height,.035*pulse if k=='frontL' else 0,.06*pulse if k=='frontL' else 0)
  a('head',.05*pulse)
 elif name=='death':
  # Prone collapse: crocodilian body settles on the belly, limbs fold out and tail remains resting.
  v=smooth(t);height=-.19*v
  p['root']+=arm.bones['root'].matrix_local.to_3x3().inverted()@Vector((0,1,0))*.08*v
  for k in keys:
   leg(k,height,.01*v if k.startswith('hind') else -.025*v,.035*v)
   for suffix in ('Upper','Lower','Paw'):p[k+suffix]*=.75
  a('neck',.055*v);a('head',.08*v);a('jaw',.04*v)
  a('tail0',.075*v);a('tail1',.01125*v);a('root',-.04*v)
 return p,height

rig.animation_data_create()
for name in clips:
 duration={'walk':48,'high_walk':32,'swim':48,'paddle':40,'dive':64}.get(name,72)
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


