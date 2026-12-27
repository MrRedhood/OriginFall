import sys,os,math,json,hashlib
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
import create_food as C
import bpy
from mathutils import Vector
P=Path(__file__).resolve().parent
start=int(sys.argv[sys.argv.index('--')+1]);end=int(sys.argv[sys.argv.index('--')+2])
B=P/f'optimized_{start:03d}_{end:03d}';B.mkdir(exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
C.mat=bpy.data.materials.new('OriginFall shared food baked tint');C.mat.use_nodes=True
n=C.mat.node_tree.nodes.new('ShaderNodeVertexColor');n.layer_name='FoodTint';pr=C.mat.node_tree.nodes.get('Principled BSDF');C.mat.node_tree.links.new(n.outputs['Color'],pr.inputs['Base Color']);pr.inputs['Roughness'].default_value=.69
rows=json.loads((P/'food_rows.json').read_text())
meta=[]; groups={}
for row in rows[start-1:end]:
 i=row['row'];
 if i in {66,203,212,257}:continue
 aid=f'PFD-{i:06d}';obs=[]
 for tier in ['MASTER','R0','R1','R2']:
  mesh=C.Mesh(tier,seed=i*1009)
  C.create(mesh,i);obs.append(mesh.render_obj(aid,tier))
  obs[-1]['dish_name']=row['name']
 groups[aid]=obs
 meta.append({'id':aid,'name':row['name'],'region':row['region'],'queue_row':row['row'],'source_row':row['source']})
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='VERTEX';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.display.shading.background_type='WORLD';scene.world.color=(.08,.08,.08);scene.render.film_transparent=True
bpy.ops.object.camera_add(location=(.37,-.55,.62));cam=bpy.context.object;cam.rotation_euler=(Vector((0,0,.03))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=.39;scene.camera=cam
scene.render.resolution_x=256;scene.render.resolution_y=256;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG'
for aid,obs in groups.items():
 for a,oo in groups.items():
  for ob in oo:ob.hide_render=not(a==aid and ob['lod']=='R0')
 scene.render.filepath=str(B/(aid+'.png'));bpy.ops.render.render(write_still=True)
for i,obs in enumerate(groups.values()):
 for ob in obs:ob.hide_render=False;ob.hide_set(ob['lod']!='R0');ob.select_set(False)
bpy.ops.wm.save_as_mainfile(filepath=str(B/f'Priority_Foods_{start:03d}_{end:03d}.blend'),compress=True)
for obs in groups.values():
 for ob in obs:
  if ob['lod']!='MASTER':ob.hide_set(False);ob.select_set(True)
cam.select_set(False)
bpy.ops.export_scene.gltf(filepath=str(B/f'Priority_Foods_{start:03d}_{end:03d}.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
(B/'rows.json').write_text(json.dumps(meta,indent=2))
