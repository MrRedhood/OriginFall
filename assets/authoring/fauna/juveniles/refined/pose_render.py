import bpy,sys
from pathlib import Path
from mathutils import Vector
for p0 in sys.argv[sys.argv.index('--')+1:]:
 p=Path(p0);bpy.ops.wm.open_mainfile(filepath=str(p));arm=next(o for o in bpy.data.objects if o.type=='ARMATURE');r0=next(o for o in bpy.data.objects if o.type=='MESH' and o.name.endswith('_R0'));s=bpy.context.scene
 for o in bpy.data.objects:
  if o.type=='MESH':o.hide_render=o!=r0;o.hide_set(o!=r0)
 for tr in arm.animation_data.nla_tracks:tr.mute=True
 s.world=s.world or bpy.data.worlds.new('Motion QA');s.world.color=(.12,.12,.12);s.render.engine='BLENDER_WORKBENCH';s.display.shading.light='STUDIO';s.display.shading.color_type='TEXTURE';s.display.shading.show_cavity=True;s.display.shading.cavity_type='BOTH';s.render.film_transparent=True;s.render.resolution_percentage=100;s.render.resolution_x=320;s.render.resolution_y=320
 for clip in ['walk','drink']:
  a=bpy.data.actions.get(clip);assert a;arm.animation_data.action=a;fr=a.frame_range[0]+.34*(a.frame_range[1]-a.frame_range[0]);s.frame_set(int(fr),subframe=fr-int(fr));ob=r0.evaluated_get(bpy.context.evaluated_depsgraph_get());m=ob.to_mesh();coords=[v.co.copy() for v in m.vertices];lo=Vector([min(v[i] for v in coords) for i in range(3)]);hi=Vector([max(v[i] for v in coords) for i in range(3)]);center=(lo+hi)/2;size=max(hi-lo);ob.to_mesh_clear()
  bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';s.camera=cam;cam.location=center+Vector((1,-.70,.35))*size*3;cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=size*1.26
  s.render.filepath=str(p.with_name('pose_'+clip+'.png'));bpy.ops.render.render(write_still=True);bpy.data.objects.remove(cam,do_unlink=True)
 print('POSE_RENDER',r0.name,flush=True)
