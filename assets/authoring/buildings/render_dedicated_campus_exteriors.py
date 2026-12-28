"""Render actual authored R0 meshes to transparent source previews for exact icons."""
import bpy,sys,json
from mathutils import Vector
from pathlib import Path
args=sys.argv[sys.argv.index('--')+1:];root=Path(args[0]);role_review=len(args)>1 and args[1]=='roles';out=root/'qa'/('campus_roles' if role_review else 'campus_renders');out.mkdir(parents=True,exist_ok=True)
m=json.loads((root/'docs/assets/dedicated_campus_exteriors_manifest.json').read_text())
bpy.ops.wm.open_mainfile(filepath=str(root/'assets/blender/buildings/Dedicated_Campuses_001.blend'))
sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.samples=28;sc.cycles.use_denoising=False;sc.render.resolution_x=480;sc.render.resolution_y=480;sc.render.resolution_percentage=100
if role_review:sc.cycles.samples=16;sc.render.resolution_x=320;sc.render.resolution_y=320
sc.render.film_transparent=True;sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGBA';sc.world.color=(.19,.19,.19)
def aim(ob,target):ob.rotation_euler=(Vector(target)-ob.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';sc.camera=cam
# light size/energy scale with each tiny campus footprint, avoids inconsistent icon exposure.
lights=[]
for pos,e,size,col in [((-.9,-1.5,1.9),26,1.2,(1.0,.94,.84)),((1.5,-1.4,1.0),12,1.5,(.78,.87,1.0)),((.6,1.4,1.7),17,1.0,(1.0,.97,.89))]:
 bpy.ops.object.light_add(type='AREA');ob=bpy.context.object;ob.data.color=col;lights.append((ob,pos,e,size))
for row in m['records']:
 if role_review and row['id'] not in ('BLD-910001','BLD-910012','BLD-910013'):continue
 for role in (['R0','R1','R2','frame','damaged'] if role_review else ['R0']):
  name=row['id']+'_'+role;target_obj=bpy.data.objects[name];bound=row['runtime_mesh_roles'][role]['bounds_max_xyz_m'];lo=row['runtime_mesh_roles'][role]['bounds_min_xyz_m']
  for o in sc.objects:
   if o.type=='MESH':o.hide_render=o.name!=name
  target_obj.hide_set(False);target_obj.location=(0,0,0)
  scale=max(row['width_m'],row['depth_m'],bound[2]*.94);target=Vector((0,0,bound[2]*.43))
  cam.location=target+Vector((1.38,-1.88,1.38))*scale*2.0;aim(cam,target);cam.data.ortho_scale=scale*1.48
  for ob,pos,e,size in lights:
   ob.location=target+Vector(pos)*scale;ob.data.energy=e*scale*scale;ob.data.size=size*scale;aim(ob,target)
  sc.render.filepath=str(out/((name if role_review else row['id'])+'.png'));bpy.ops.render.render(write_still=True)
  print('CAMPUS_RENDER_OK',name,flush=True)
