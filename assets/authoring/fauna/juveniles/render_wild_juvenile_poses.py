import bpy,sys,json
from pathlib import Path
from mathutils import Vector
for p0 in sys.argv[sys.argv.index('--')+1:]:
 p=Path(p0);bpy.ops.wm.open_mainfile(filepath=str(p));d=json.loads(p.with_name('manifest.json').read_text());s=bpy.context.scene
 arm=next(o for o in bpy.data.objects if o.type=='ARMATURE');r0=next(o for o in bpy.data.objects if o.type=='MESH' and o.name.endswith('_R0'));r1=next(o for o in bpy.data.objects if o.type=='MESH' and o.name.endswith('_R1'));r1.hide_render=True;r0.hide_render=False
 clips=['walk','rest' if 'rest' in d['clips'] else 'standing_rest','drink']
 for clip in clips:
  a=bpy.data.actions.get(clip);assert a
  arm.animation_data.action=a
  fr=a.frame_range[0]+.34*(a.frame_range[1]-a.frame_range[0]);s.frame_set(int(fr),subframe=fr-int(fr));deps=bpy.context.evaluated_depsgraph_get();ob=r0.evaluated_get(deps);m=ob.to_mesh();coords=[v.co for v in m.vertices];mins=Vector([min(v[i] for v in coords) for i in range(3)]);maxs=Vector([max(v[i] for v in coords) for i in range(3)]);center=(mins+maxs)/2;size=max(maxs-mins);ob.to_mesh_clear()
  bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';s.camera=cam;cam.location=center+Vector((1,-.60,.31))*size*3;cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=size*1.28
  s.render.resolution_x=320;s.render.resolution_y=320;s.render.filepath=str(p.with_name('pose_'+clip+'.png'));bpy.ops.render.render(write_still=True);bpy.data.objects.remove(cam,do_unlink=True)
 print('POSE_RENDER',d['id'],flush=True)
