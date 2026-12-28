import bpy,sys
from mathutils import Vector
from pathlib import Path
origin=Path(sys.argv[sys.argv.index("--")+1])
for blend in sorted((origin/'assets/blender/citizens').glob('*.blend')):
 bpy.ops.wm.open_mainfile(filepath=str(blend))
 sc=bpy.context.scene
 sc.render.engine="CYCLES";sc.cycles.samples=48;sc.cycles.use_denoising=False
 sc.render.resolution_x=760;sc.render.resolution_y=650;sc.render.resolution_percentage=100
 sc.world.color=(.11,.11,.11)
 def aim(ob,target):
  ob.rotation_euler=(Vector(target)-ob.location).to_track_quat('-Z','Y').to_euler()
 bpy.ops.object.camera_add(location=(.5,-9,1.1));cam=bpy.context.object;aim(cam,(0,0,-.08));cam.data.type='ORTHO';cam.data.ortho_scale=5.8;sc.camera=cam
 for p,w,c in [((0,-5,7),430,5),((-4,-1,0),210,4),((4,3,4),300,4)]:
  bpy.ops.object.light_add(type='AREA',location=p);ob=bpy.context.object;ob.data.energy=w;ob.data.size=c;aim(ob,(0,0,0))
 sc.render.image_settings.file_format='PNG';sc.render.filepath=str(origin/'qa_render'/f'{blend.stem}.png');sc.render.film_transparent=False
 bpy.ops.render.render(write_still=True)
