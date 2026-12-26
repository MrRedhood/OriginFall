"""Species-specific elephant bone and in-place clip source. Actual mobile and optional high-quality exports."""
import bpy, math,sys,json
from pathlib import Path
from mathutils import Vector,Quaternion
from math import sin,cos,pi
args=sys.argv[sys.argv.index('--')+1:];out=Path(args[0]);out.mkdir(parents=True,exist_ok=True);pad=Path(args[1]) if len(args)>1 else None
aid=next(o.name.split('_')[0] for o in bpy.data.objects if o.name.endswith('_MASTER'));asian=aid.endswith('000002');title='Asian_Elephant' if asian else 'African_Elephant';scale=.87 if asian else 1.
scene=bpy.context.scene;scene.render.fps=24
meshes=[bpy.data.objects[aid+'_'+lod] for lod in ('MASTER','HQ','R0','R1')]
for o in meshes:
 o.data.validate(verbose=False,clean_customdata=False);o.data.update();o.data.calc_loop_triangles();print('LOD_VALID',o.name,len(o.data.loop_triangles),flush=True)
 if pad and not o.name.endswith('MASTER'):
  tier=o.name.rsplit('_',1)[1];node=next(n for n in o.data.materials[0].node_tree.nodes if n.type=='TEX_IMAGE' and 'diffuse' in n.image.name.lower());previous=node.image;im=bpy.data.images.load(str((pad/f'elephant_{tier}_diffuse.png').resolve()),check_existing=False);im.pack();node.image=im
  if previous.users==0:bpy.data.images.remove(previous)
arm=bpy.data.armatures.new(title+' skeleton');rig=bpy.data.objects.new(aid+'_RIG',arm);scene.collection.objects.link(rig);rig.show_in_front=True
bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);bpy.context.view_layer.objects.active=rig;bpy.ops.object.mode_set(mode='EDIT');bones={}
def bone(n,h,t,parent=None):
 b=arm.edit_bones.new(n);b.head=Vector(h)*scale;b.tail=Vector(t)*scale
 if parent:b.parent=arm.edit_bones[parent]
 bones[n]=(Vector(h),Vector(t));return b
bone('root',(0,0,1.7),(0,0,2.3)).use_deform=False
bone('pelvis',(0,1.3,2.3),(0,.35,2.4),'root');bone('spine',(0,.35,2.4),(0,-.90,2.56),'pelvis');bone('head',(0,-.90,2.56),(0,-2.45,2.78),'spine')
tp=[(0,-2.47,2.88),(0,-2.84,2.30),(0,-2.84,1.61),(0,-2.96,.95),(0,-3.36,.70),(0,-3.48,.85)]
for i in range(5):bone('trunk'+str(i),tp[i],tp[i+1],'head' if i==0 else 'trunk'+str(i-1))
for s,sgn in [('L',1),('R',-1)]:
 bone('ear'+s,(sgn*.43 if asian else sgn*.48,-1.94,2.73 if asian else 2.79),(sgn*.96 if asian else sgn*1.31,-1.80 if asian else -1.70,2.62),'head')
 for name,y,xx,endY,parent in [('front',-.94,.63,-1.04,'spine'),('hind',1.36,.56,1.52,'pelvis')]:
  x=sgn*xx;mid=(x,y+.05 if name=='front' else y+.12,1.06);bone(name+s+'Upper',(x,y,2.04),mid,parent);bone(name+s+'Lower',mid,(x,endY,.15),name+s+'Upper')
bone('tail0',(0,1.99,2.62),(0,2.29,1.94),'pelvis');bone('tail1',(0,2.29,1.94),(.15,2.40,1.25),'tail0')
bpy.ops.object.mode_set(mode='OBJECT')
def blend(a,b,t):return {k:(1-t)*a.get(k,0)+t*b.get(k,0) for k in a.keys()|b.keys()}
def smooth(t):
 t=max(0,min(1,t));return t*t*(3-2*t)
def weights(p,region):
 p=Vector(p)/scale;x,y,z=p
 if region.startswith('ear'):return blend({'head':1},{region:1},smooth((abs(x)-(.45 if asian else .53))/(.27 if asian else .38)))
 if region!='body':return {region:1}
 core=blend({'pelvis':1},{'spine':1},smooth((1.25-y)/1.9));core=blend(core,{'head':1},smooth((-y-.88)/1.23))
 if y>1.99 and z<2.8 and abs(x)<.24:return blend(core,blend({'tail0':1},{'tail1':1},smooth((2.19-z)/.48)),smooth((y-1.95)/.26))
 if (y<-2.40 and z<2.62) or y<-2.65:
  ds=[]
  for i in range(5):
   a,b=bones['trunk'+str(i)];v=b-a;t=max(0,min(1,(p-a).dot(v)/v.length_squared));ds.append(((p-(a+t*v)).length,i,t))
  _,i,t=min(ds)
  if t<.22 and i>0:w=blend({'trunk'+str(i-1):1},{'trunk'+str(i):1},smooth((t+.22)/.44))
  elif t>.78 and i<4:w=blend({'trunk'+str(i):1},{'trunk'+str(i+1):1},smooth((t-.78)/.44))
  else:w={'trunk'+str(i):1}
  return blend(core,w,smooth((-y-2.40)/.28))
 if z<2.11 and abs(x)>.28 and -1.66<y<2.19:
  key=('front' if y<.19 else 'hind')+('L' if x>0 else 'R');leg=blend({key+'Upper':1},{key+'Lower':1},smooth((1.36-z)/.54));return blend(core,leg,smooth((2.08-z)/.48))
 return core
for o in meshes:
 o.hide_set(False);o.hide_render=False;regiongroups={g.index:g.name[len('_region_'):] for g in o.vertex_groups if g.name.startswith('_region_')}
 regions=[next((regiongroups[g.group] for g in v.groups if g.group in regiongroups),'body') for v in o.data.vertices]
 for g in list(o.vertex_groups):o.vertex_groups.remove(g)
 groups={k:o.vertex_groups.new(name=k) for k in bones if k!='root'}
 for v,region in zip(o.data.vertices,regions):
  w=weights(v.co,region);w={k:t for k,t in w.items() if t>1e-5};w=dict(sorted(w.items(),key=lambda a:-a[1])[:4]);total=sum(w.values());assert total>0 and all(k in groups for k in w),(region,w)
  for k,t in w.items():groups[k].add([v.index],t/total,'REPLACE')
 o.parent=rig;mod=o.modifiers.new('Elephant skinning','ARMATURE');mod.object=rig;o['asset_id']=aid;o['lod']=o.name.rsplit('_',1)[1]
clips=['idle','walk','fast_walk','feed','drink','alert','flee','threat','defensive_swing','hurt','standing_rest','social_touch','courtship','calf_guard','death']
def pose(name,phase):
 p={n:[0.,0.,0.] for n in bones};root=[0.,0.,0.];cyc=phase*2*pi;wave=sin(cyc);pulse=sin(pi*phase)**2
 p['earL'][1]=.055*sin(cyc);p['earR'][1]=-.055*sin(cyc+.5);p['tail0'][2]=.12*sin(cyc);p['tail1'][2]=.10*sin(cyc+.7)
 for j in range(5):p['trunk'+str(j)][0]=.024*sin(cyc-j*.4)
 if name in ('walk','fast_walk','flee'):
  amp=.28 if name=='walk' else .43 if name=='fast_walk' else .52
  for j,key in enumerate(['hindL','frontL','hindR','frontR']):
   a=cyc+j*pi/2;p[key+'Upper'][0]=amp*sin(a);p[key+'Lower'][0]=-.32*max(0,sin(a+.5))*(amp/.28)
  p['spine'][2]=.025*sin(cyc);p['head'][0]=.045*sin(cyc+.4);root[1]=.024*(1-cos(cyc*2));p['trunk1'][0]=.07*sin(cyc+.6)
 elif name in ('feed','drink'):
  p['head'][0]=(-.08 if name=='feed' else -.20)*pulse
  for j in range(5):p['trunk'+str(j)][0]=(.11 if name=='drink' else .23)*pulse*(1 if j>0 else .6)
  p['trunk4'][0]+=(.20 if name=='drink' else .34)*pulse
 elif name in ('alert','threat','defensive_swing','calf_guard'):
  p['head'][0]=.10*pulse;p['earL'][1]=.32*pulse;p['earR'][1]=-.32*pulse
  if name=='defensive_swing':p['trunk0'][1]=.35*sin(cyc)*pulse;p['trunk1'][1]=.35*sin(cyc)*pulse;p['head'][2]=.15*sin(cyc)*pulse
  if name=='threat':p['trunk1'][0]=.40*pulse;p['trunk2'][0]=.23*pulse
  if name=='calf_guard':p['head'][2]=.15*wave*pulse
 elif name=='hurt':p['head'][0]=-.11*pulse;p['frontLUpper'][0]=.14*pulse;p['frontLLower'][0]=-.22*pulse;p['earL'][1]=.28*pulse
 elif name=='standing_rest':p['head'][0]=-.065*phase;p['trunk0'][0]=-.085*phase;p['earL'][1]=.02*sin(cyc)
 elif name in ('social_touch','courtship'):
  for j in range(4):p['trunk'+str(j)][1]=(.12 if name=='social_touch' else .18)*pulse
  p['head'][2]=.09*pulse;p['earL'][1]=.16*pulse;p['earR'][1]=-.16*pulse
 elif name=='death':
  t=smooth(phase);p['root'][2]=1.55*t;root[1]=-.68*t
  for key in ['frontL','frontR','hindL','hindR']:p[key+'Lower'][0]=-.3*t
  p['trunk3'][0]=.25*t
  for ear,angle in [('earR',-1.48),('earL',1.05)]:
   axis=arm.bones[ear].matrix_local.to_3x3().inverted()@Vector((0,0,1));p[ear]=list(Quaternion(axis,angle*t).to_euler('XYZ'))
 return p,root
rig.animation_data_create()
for name in clips:
 duration=48 if name=='walk' else 32 if name in ('fast_walk','flee') else 72
 action=bpy.data.actions.new(name);rig.animation_data.action=action
 for f in range(1,duration+2,4):
  phase=(f-1)/duration;poses,root=pose(name,phase)
  for n,b in rig.pose.bones.items():
   b.rotation_mode='XYZ';b.rotation_euler=poses[n];b.location=Vector(root)*scale if n=='root' else (0,0,0);b.keyframe_insert('rotation_euler',frame=f,group=n);b.keyframe_insert('location',frame=f,group=n)
 body=meshes[2]
 for f in range(1,duration+2,4):
  scene.frame_set(f);bpy.context.view_layer.update();ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();mn=min((ev.matrix_world@v.co).z for v in me.vertices);ev.to_mesh_clear()
  rb=rig.pose.bones['root'];rb.location.y+=(-mn+.006) if name=='death' else max(-.065,min(.15,-mn+.006));rb.keyframe_insert('location',frame=f,group='root')
 track=rig.animation_data.nla_tracks.new();track.name=name;track.strips.new(name,1,action);track.mute=True;rig.animation_data.action=None
for b in rig.pose.bones:b.rotation_euler=(0,0,0);b.location=(0,0,0)
scene.frame_set(1)
for o in meshes:o.hide_render=not o.name.endswith('MASTER');o.hide_set(not o.name.endswith('MASTER'))
bpy.ops.wm.save_as_mainfile(filepath=str(out/(title+'_rigged.blend')),compress=True)
for t in rig.animation_data.nla_tracks:t.mute=False
def export(tiers,name):
 bpy.ops.object.select_all(action='DESELECT')
 for o in meshes:o.hide_set(o.name.rsplit('_',1)[1] not in tiers);o.hide_render=o.hide_get();o.select_set(not o.hide_get())
 rig.hide_set(False);rig.select_set(True);bpy.context.view_layer.objects.active=rig
 bpy.ops.export_scene.gltf(filepath=str(out/name),export_format='GLB',use_selection=True,export_yup=True,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_animations=True,export_animation_mode='NLA_TRACKS',export_skins=True,export_cameras=False)
export(['R0','R1'],title+'_mobile.glb');export(['HQ'],title+'_HQ.glb')
print('RIG_EXPORT_OK',aid,len(arm.bones),clips,flush=True)
