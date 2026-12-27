"""Original juvenileboar quadruped skin and in-place locomotion / behavior clips.
All art and animation authoring only; no gameplay logic.
"""
import bpy, math,sys,json
from pathlib import Path
from mathutils import Vector,Quaternion
from math import sin,cos,pi
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid='PAN-000054';title='JuvenileBoar';scene=bpy.context.scene;scene.render.fps=24;S=0.28
meshes=[bpy.data.objects[aid+'_'+lod] for lod in ('MASTER','HQ','R0','R1')]
arm=bpy.data.armatures.new(title+' skeleton');rig=bpy.data.objects.new(aid+'_RIG',arm);scene.collection.objects.link(rig);rig.show_in_front=True
bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);bpy.context.view_layer.objects.active=rig;bpy.ops.object.mode_set(mode='EDIT');bones={}
def bone(n,h,t,parent=None):
 b=arm.edit_bones.new(n);b.head=Vector(h)*S;b.tail=Vector(t)*S
 if parent:b.parent=arm.edit_bones[parent]
 bones[n]=(Vector(h),Vector(t));return b
bone('root',(0,.08,1.05),(0,.08,1.35)).use_deform=False
bone('pelvis',(0,.87,.94),(0,.45,1.05),'root')
bone('spine',(0,.45,1.05),(0,.02,1.12),'pelvis')
bone('chest',(0,.02,1.12),(0,-.73,1.16),'spine')
bone('neckA',(0,-.73,1.16),(0,-.93,1.09),'chest')
bone('neckB',(0,-.93,1.09),(0,-1.12,1.00),'neckA')
bone('neckC',(0,-1.12,1.00),(0,-1.32,.91),'neckB')
bone('head',(0,-1.32,.91),(0,-1.80,.73),'neckC')
bone('tailA',(0,1.03,.99),(0,1.16,.96),'pelvis')
bone('tailB',(0,1.16,.96),(0,1.25,.87),'tailA')
bone('tailC',(0,1.25,.87),(0,1.32,.66),'tailB')
for k,sign in [('L',1),('R',-1)]:
 bone('ear'+k,(sign*.165,-1.05,1.23),(sign*.315,-.98,1.60),'head')
 for name,points,parent in [('front',[(sign*.336,-.57,1.04),(sign*.345,-.63,.47),(sign*.347,-.62,.14),(sign*.347,-.65,.057)],'chest'),('hind',[(sign*.287,.82,1.01),(sign*.331,.88,.29),(sign*.332,.86,.14),(sign*.332,.83,.057)],'pelvis')]:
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
 vals.sort();a,b=vals[:2];g=math.exp(-max(0,b[0]-a[0])/.08);return {a[1]:1/(1+g),b[1]:g/(1+g)}
def weights(p,region):
 p=p/S;x,y,z=p
 if region in ('head','horn'):return {'head':1}
 w=blend({'pelvis':1},{'spine':1},smooth((.87-y)/.69));w=blend(w,{'chest':1},smooth((.26-y)/.87))
 # Continuous tail weighting and compact neck/head; tusks and separate eye/nose rigidly follow skull.
 if y>1.00 and z>.62 and abs(x)<.16:
  q=nearest_segments(p,['tailA','tailB','tailC']);return blend(w,q,smooth((y-1.00)/.18)*smooth((.16-abs(x))/.10))
 q=blend({'neckA':1},{'neckB':1},smooth((-.87-y)/.26));q=blend(q,{'neckC':1},smooth((-1.04-y)/.24));q=blend(q,{'head':1},smooth((-1.19-y)/.28))
 w=blend(w,q,smooth((-.76-y)/.69)*smooth((z-.58)/.35))
 head_fade=max(smooth((-1.18-y)/.29),smooth((z-1.12)/.18)*smooth((-1.00-y)/.25),smooth((z-1.08)/.26)*smooth((-.76-y)/.43)*smooth((abs(x)-.065)/.10))
 w=blend(w,{'head':1},head_fade)
 ear_fade=smooth((abs(x)-.15)/.15)*smooth((z-1.18)/.25)*smooth((-.80-y)/.13)*smooth((y+1.24)/.18)
 if ear_fade>0:
  w=blend(w,{'head':1},ear_fade*.75);w=blend(w,{'ear'+('L' if x>0 else 'R'):1},ear_fade)
 if z<1.17 and abs(x)>.035 and -1.10<y<-.20:
  side='L' if x>0 else 'R';keys=['front'+side+s for s in ('Upper','Lower','Paw')];q=nearest_segments(p,keys)
  return blend(w,q,smooth((abs(x)-.045)/.29)*smooth((1.17-z)/.67)*smooth((-.20-y)/.28)*smooth((y+1.10)/.30))
 if z<1.09 and abs(x)>.06 and y>.11:
  side='L' if x>0 else 'R';keys=['hind'+side+s for s in ('Upper','Lower','Paw')];q=nearest_segments(p,keys)
  return blend(w,q,smooth((abs(x)-.07)/.20)*smooth((1.09-z)/.49)*smooth((y-.14)/.31))
 return w
for o in meshes:
 o.hide_set(False);o.hide_render=False;reg={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')};regions=[next((reg[g.group] for g in v.groups if g.group in reg),'body') for v in o.data.vertices]
 for g in list(o.vertex_groups):o.vertex_groups.remove(g)
 groups={k:o.vertex_groups.new(name=k) for k in bones if k!='root'}
 all_weights=[weights(v.co,region) for v,region in zip(o.data.vertices,regions)]
 if not o.name.endswith('MASTER'):
  neighbors=[[] for _ in o.data.vertices]
  for e in o.data.edges:
   a,b=e.vertices
   if regions[a]==regions[b]=='body':neighbors[a].append(b);neighbors[b].append(a)
  for it in range(2):
   nxt=all_weights.copy()
   for v in o.data.vertices:
    i=v.index;x,y,z=v.co/S
    if regions[i]!='body' or not neighbors[i] or not (-1.35<y<-.79 and z>1.02):continue
    strength=.38*smooth((z-1.02)/.13)*smooth((y+1.35)/.16)*smooth((-.79-y)/.13)
    avg={}
    for j in neighbors[i]:
     for k,w in all_weights[j].items():avg[k]=avg.get(k,0)+w/len(neighbors[i])
    nxt[i]=blend(all_weights[i],avg,strength)
   all_weights=nxt
 for v,w in zip(o.data.vertices,all_weights):
  w={k:t for k,t in w.items() if t>1e-5};w=dict(sorted(w.items(),key=lambda a:-a[1])[:4]);total=sum(w.values());assert total>0
  for k,t in w.items():groups[k].add([v.index],t/total,'REPLACE')
 o.parent=rig;mod=o.modifiers.new('JuvenileBoar skinning','ARMATURE');mod.object=rig;o['asset_id']=aid;o['lod']=o.name.rsplit('_',1)[1]
# Use anatomical world-space hinge vectors transformed into each rest basis.
axis={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((1,0,0)) for n in bones};side={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((0,0,1)) for n in bones};spread={n:arm.bones[n].matrix_local.to_3x3().inverted()@Vector((0,1,0)) for n in bones}
clips=['idle','walk','trot','run','root_soil','alert','drink','forage_step','rest','rise','root_dig','alert_display','charge','hurt','death']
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
 if name in ('walk','trot','run','root_soil'):
  stride={'walk':.13,'trot':.18,'run':.25,'root_soil':.075}[name];lift={'walk':.045,'trot':.07,'run':.11,'root_soil':.038}[name]
  offsets={'walk':[0,pi*.5,pi,pi*1.5],'trot':[0,pi,pi,0],'run':[0,2.4,.55,3.0],'root_soil':[0,pi*.5,pi,pi*1.5]}[name]
  height=(-.055 if name=='run' else -.028)+.014*sin(cyc*2)
  for j,k in enumerate(keys):
   v=cyc+offsets[j];leg(k,height,stride*cos(v),lift*max(0,sin(v)))
  neck(.10*sin(cyc) if name=='run' else .045*sin(cyc));a('head',.04*sin(cyc+.5))
  if name=='root_soil':a('neckA',.20);a('neckB',.15);a('neckC',.10);a('head',.04+.07*sin(cyc*2));s('head',.06*sin(cyc))
 elif name=='drink':
  v=pulse;height=-.065*v
  for k in keys:leg(k,height,-.03*v if k.startswith('front') else .02*v,0)
  sp('frontLUpper',-.075*v);sp('frontRUpper',.075*v);sp('frontLPaw',.075*v);sp('frontRPaw',-.075*v)
  a('neckA',.19*v);a('neckB',.17*v);a('neckC',.13*v);a('head',.06*v)
 elif name=='forage_step':
  # Cautious high forehoof placement and lowered head to inspect a steep ledge.
  v=pulse;height=-.025*v;neck(.17*v);a('head',.12*v)
  for k in keys:leg(k,height,.11*v if k=='frontL' else -.02*v,.13*v if k=='frontL' else 0)
  s('earL',.12*v);s('earR',-.16*v)
 elif name=='alert':neck(-.11*pulse);s('head',.23*sin(cyc)*pulse)
 elif name=='root_dig':
  v=pulse;height=-.035*v;a('neckA',.19*v);a('neckB',.15*v);a('neckC',.10*v);a('head',.06*v+.08*sin(cyc*2)*v);s('head',.15*sin(cyc*2)*v)
  for k in keys:leg(k,height,.08*sin(cyc)*v if k=='frontL' else 0,.065*max(0,sin(cyc))*v if k=='frontL' else 0)
  s('earL',.09*v);s('earR',-.12*v)
 elif name=='alert_display':
  v=pulse;neck(.13*v);a('head',.10*v);s('head',.20*sin(cyc)*v);s('earL',.13*v);s('earR',-.15*v)
 elif name in ('rest','rise'):
  v=smooth(t) if name=='rest' else 1-smooth(t);height=-.18*v;neck(.16*v);a('head',.08*v)
  for k in keys:leg(k,height,-.09*v if k.startswith('front') else .09*v,0)
 elif name=='charge':
  height=-.04+.014*sin(cyc*2);neck(.10+.037*sin(cyc));a('head',.06)
  for j,k in enumerate(keys):
   f=cyc+[0,2.4,.55,3.0][j];leg(k,height,.25*cos(f),.11*max(0,sin(f)))
 elif name=='hurt':
  height=-.03*pulse
  for k in keys:leg(k,height,.04*pulse if k=='frontL' else 0,.08*pulse if k=='frontL' else 0)
  neck(.10*pulse)
 elif name=='death':
  v=smooth(t);sp('root',1.53*v);height=-.15*v;neck(.14*v);sp('neckA',-.06*v);sp('neckB',-.05*v);sp('neckC',-.05*v);sp('head',-.07*v);s('head',-.06*v)
  for k in keys:a(k+'Upper',.14*v);a(k+'Lower',-.18*v)
 return p,height

rig.animation_data_create()
for name in clips:
 duration={'walk':48,'trot':32,'run':24,'root_soil':64,'charge':24}.get(name,72)
 action=bpy.data.actions.new(name);rig.animation_data.action=action
 for f in range(1,duration+2,4):
  phase=(f-1)/duration;poses,h=pose(name,phase)
  for n,b in rig.pose.bones.items():
   b.rotation_mode='XYZ';b.rotation_euler=poses[n];b.location=(0,h*S,0) if n=='root' else (0,0,0);b.keyframe_insert('rotation_euler',frame=f,group=n);b.keyframe_insert('location',frame=f,group=n)
 body=meshes[2]
 for f in range(1,duration+2):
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

