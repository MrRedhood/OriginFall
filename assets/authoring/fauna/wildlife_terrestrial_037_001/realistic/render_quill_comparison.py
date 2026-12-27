"""Exact imported GLB texture-only comparison under identical neutral lighting."""
import bpy,sys
from mathutils import Vector
from pathlib import Path
d=Path(sys.argv[sys.argv.index('--')+1]);oldmobile=Path(sys.argv[sys.argv.index('--')+2]);oldhq=Path(sys.argv[sys.argv.index('--')+3]);out=d/'preview';out.mkdir(exist_ok=True)
for label,tier,p in [('before','mobile',oldmobile),('before','HQ',oldhq),('after','mobile',d/oldmobile.name),('after','HQ',d/oldhq.name)]:
 bpy.ops.wm.read_factory_settings(use_empty=True)
 bpy.ops.import_scene.gltf(filepath=str(p))
 sc=bpy.context.scene
 for o in bpy.data.objects:
  if o.type=='ARMATURE':
   if o.animation_data:
    o.animation_data.action=None
    for tr in o.animation_data.nla_tracks:tr.mute=True
   for b in o.pose.bones:b.matrix_basis.identity()
 meshes=[o for o in bpy.data.objects if o.type=='MESH']
 world=bpy.data.worlds.new('Neutral');sc.world=world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.36,.43,.46,1);world.node_tree.nodes['Background'].inputs[1].default_value=.55
 sc.render.engine='CYCLES';sc.cycles.samples=32;sc.cycles.use_denoising=False;sc.render.resolution_x=640;sc.render.resolution_y=480;sc.render.resolution_percentage=100;sc.render.film_transparent=True;sc.view_settings.view_transform='AgX'
 def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
 bpy.ops.object.camera_add();cam=bpy.context.object;sc.camera=cam;cam.data.type='ORTHO'
 lights=[]
 for k in range(3):
  bpy.ops.object.light_add(type='AREA');lights.append(bpy.context.object)
 for aid,S in [('FAU-000044',.25),('FAU-000045',.66)]:
  target=Vector((-.02*S,0,.22*S));loc=Vector((.98*S,-2.60*S,1.14*S));cam.location=loc;aim(cam,target);cam.data.ortho_scale=1.42*S;cam.data.clip_start=S*.001;cam.data.clip_end=S*50
  for lamp,pos,energy,size in zip(lights,[(.8,-1.5,2.1),(-1.4,-.9,.65),(-.75,1.4,1.65)],[120,42,90],[1.8,1.3,1.5]):
   lamp.location=Vector(pos)*S;lamp.data.energy=energy*S*S;lamp.data.size=size*S;aim(lamp,target)
  lods=['HQ'] if tier=='HQ' else ['R0','R1','R2']
  for lod in lods:
   name=f'{aid}_{lod}'
   assert sum(o.name==name for o in meshes)==1
   for m in meshes:m.hide_render=m.name!=name
   sc.render.filepath=str(out/f'{label}_{name}.png');bpy.ops.render.render(write_still=True)
print('ACTUAL_QUILL_ROUNDTRIP_COMPARISON_OK')
