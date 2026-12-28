"""Render real source geometry review, not concept art."""
import bpy,sys
from mathutils import Vector
from pathlib import Path
args=sys.argv[sys.argv.index("--")+1:];origin=Path(args[0]);(origin/'qa_render').mkdir(exist_ok=True)
for blend in sorted((origin/'assets/blender/citizens').glob('SPC-00001[1-5]_citizens.blend')):
 if len(args)>1 and args[1] not in blend.stem:continue
 bpy.ops.wm.open_mainfile(filepath=str(blend))
 sc=bpy.context.scene;sc.render.engine="CYCLES";sc.cycles.samples=24;sc.cycles.use_denoising=False
 sc.render.resolution_x=1000;sc.render.resolution_y=800;sc.render.resolution_percentage=100;sc.world.color=(.105,.105,.105)
 def aim(ob,target):ob.rotation_euler=(Vector(target)-ob.location).to_track_quat('-Z','Y').to_euler()
 bpy.ops.object.camera_add(location=(.3,-9,1.1));cam=bpy.context.object;aim(cam,(0,0,-.10));cam.data.type='ORTHO';cam.data.ortho_scale=8.2 if "000012" in blend.stem else 6.25;sc.camera=cam
 for p,w,c in [((-2,-5,5),540,4),((4,-4,3),380,4.5),((2,3,4),350,3.2)]:
  bpy.ops.object.light_add(type='AREA',location=p);ob=bpy.context.object;ob.data.energy=w;ob.data.size=c;aim(ob,(0,0,0))
 sc.render.image_settings.file_format='PNG';sc.render.filepath=str(origin/'qa_render'/f'{blend.stem}_group.png');sc.render.film_transparent=False
 if not (len(args)>2 and args[2]=='close'):bpy.ops.render.render(write_still=True)
 # separate actual adult male/female close views (two independent actor roots at local scale).
 selected=[]
 for rig in [x for x in sc.objects if x.type=='ARMATURE']:
  keep=('-adult-male-02' in rig.name or '-adult-female-01' in rig.name)
  for child in rig.children:child.hide_render=not keep
  if keep:selected.append(rig)
 for j,rig in enumerate(selected):rig.location=(j*(1.85 if "000012" in blend.stem else 1.30)-(.925 if "000012" in blend.stem else .65),0,0)
 # half figure composition, realistic surface texture visible at inspection distance
 cam.location=(.32,-7,1.65);aim(cam,(0,0,1.25));cam.data.ortho_scale=4.2 if "000012" in blend.stem else 2.9
 sc.render.resolution_x=1000;sc.render.resolution_y=940;
 if len(args)>2 and args[2]=='close':sc.render.resolution_x=800;sc.render.resolution_y=752;sc.cycles.samples=16
 sc.render.filepath=str(origin/'qa_render'/f'{blend.stem}_close.png')
 bpy.ops.render.render(write_still=True)
