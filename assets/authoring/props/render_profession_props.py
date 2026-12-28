"""Render actual independently authored mesh previews; no painted stand-ins."""
import bpy,sys,json
from mathutils import Vector
from pathlib import Path
root=Path(__file__).resolve().parents[3]
out=root/'qa/renders';out.mkdir(parents=True,exist_ok=True)
m=json.loads((root/'docs/assets/profession_equipment_manifest.json').read_text())
bpy.ops.wm.open_mainfile(filepath=str(root/'assets/blender/machinery/Profession_Equipment.blend'))
sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.samples=16;sc.cycles.use_denoising=False
sc.render.resolution_x=256;sc.render.resolution_y=256;sc.render.resolution_percentage=100
sc.render.film_transparent=True;sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGBA';sc.world.color=(.19,.19,.19)
def aim(ob,target):ob.rotation_euler=(Vector(target)-ob.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';sc.camera=cam
lights=[]
for pos,e,size,col in [((-.9,-1.5,1.9),32,1.2,(1.0,.94,.84)),((1.5,-1.4,1.0),15,1.5,(.78,.87,1.0)),((.6,1.4,1.7),19,1.0,(1.0,.97,.89))]:
 bpy.ops.object.light_add(type='AREA');ob=bpy.context.object;ob.data.color=col;lights.append((ob,pos,e,size))
for row in m['records']:
 name=row['id']+'_R0';target_obj=bpy.data.objects[name]
 for o in sc.objects:
  if o.type=='MESH':o.hide_render=o.name!=name
 target_obj.hide_set(False);target_obj.location=(0,0,0);bpy.context.view_layer.update()
 lo=Vector(tuple(min(v[i] for v in target_obj.bound_box) for i in range(3)))
 hi=Vector(tuple(max(v[i] for v in target_obj.bound_box) for i in range(3)))
 scale=max(hi-lo);target=(hi+lo)*.5
 cam.location=target+Vector((1.20,-1.70,1.95))*scale*2.0;aim(cam,target);cam.data.ortho_scale=scale*1.42
 for ob,pos,e,size in lights:
  ob.location=target+Vector(pos)*scale;ob.data.energy=e*scale*scale;ob.data.size=size*scale;aim(ob,target)
 sc.render.filepath=str(out/(row['id']+'.png'));bpy.ops.render.render(write_still=True)
 print('PROP_RENDER_OK',name,flush=True)
