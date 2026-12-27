import sys, pathlib, json, bpy
from mathutils import Vector
p=pathlib.Path(sys.argv[sys.argv.index('--')+1])
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(p/'Early_Timber_Fiber_001.glb'))
obs=[o for o in bpy.data.objects if o.type=='MESH'];assert len(obs)==24
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';sh=scene.display.shading;sh.light='STUDIO';sh.color_type='VERTEX';sh.show_shadows=True;sh.show_cavity=True;sh.cavity_type='BOTH';sh.show_object_outline=False
scene.render.resolution_x=400;scene.render.resolution_y=400;scene.render.resolution_percentage=100;scene.render.film_transparent=True
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
for item in json.loads((p/'manifest.json').read_text())['assets']:
 aid=item['id']
 for tier in ['R0','R1','R2']:
  name=aid+'_'+tier+'_MAIN';pts=[]
  for ob in obs:
   ob.hide_render=ob.name!=name
   if not ob.hide_render:pts.extend(ob.matrix_world@v.co for v in ob.data.vertices)
  assert pts,name
  lo=Vector([min(v[k] for v in pts) for k in range(3)]);hi=Vector([max(v[k] for v in pts) for k in range(3)])
  focus=(lo+hi)/2;ext=max(hi-lo);cam.location=focus+Vector((.95,.90,1.02))*ext*2.5
  cam.rotation_euler=(focus-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=ext*1.4;cam.data.clip_start=.0004;cam.data.clip_end=30
  scene.render.filepath=str(p/(aid+'_'+tier+'_rt.png'));bpy.ops.render.render(write_still=True)
print('ROUNDTRIP_RENDER_OK',len(obs),'actual GLB mesh nodes')
