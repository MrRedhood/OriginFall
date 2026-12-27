import sys,os,json
from pathlib import Path
P=Path(__file__).resolve().parent;sys.path.insert(0,str(P))
import stock_mesh as M
import stock_shapes as S
import bpy
from mathutils import Vector
start=int(sys.argv[sys.argv.index('--')+1]);end=int(sys.argv[sys.argv.index('--')+2]);B=P/f'pack_{start:03d}_{end:03d}';B.mkdir(exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
M.mat=bpy.data.materials.new('OriginFall food stocks baked natural palette');M.mat.use_nodes=True
n=M.mat.node_tree.nodes.new('ShaderNodeVertexColor');n.layer_name='FoodTint';pr=M.mat.node_tree.nodes.get('Principled BSDF');M.mat.node_tree.links.new(n.outputs['Color'],pr.inputs['Base Color']);pr.inputs['Roughness'].default_value=.82
rows=json.loads((P/'approved_rows.json').read_text());meta=[];groups={}
for row in rows[start-1:end]:
 i=row['row'];aid=row['id'];obs=[]
 for tier in ['MASTER','R0','R1','R2']:
  m=M.Mesh(tier,seed=i*1277);S.create(m,i);ob=m.render_obj(aid,tier);ob['name']=row['name'];ob['resource_id']=row['old_id'];obs.append(ob)
 groups[aid]=obs;meta.append(row)
scene=bpy.context.scene;scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='VERTEX';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.world.color=(.06,.06,.06);scene.render.film_transparent=True
bpy.ops.object.camera_add(location=(.36,-.56,.51));camera=bpy.context.object;camera.rotation_euler=(Vector((0,0,.035))-camera.location).to_track_quat('-Z','Y').to_euler();camera.data.type='ORTHO';scene.camera=camera
scene.render.resolution_x=320;scene.render.resolution_y=320;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG'
for aid,obs in groups.items():
 for a,oo in groups.items():
  for ob in oo:ob.hide_render=not(a==aid and ob['lod']=='R0')
 ob=obs[1];bounds=[Vector(x) for x in ob.bound_box];mn=Vector([min(x[i] for x in bounds) for i in range(3)]);mx=Vector([max(x[i] for x in bounds) for i in range(3)]);center=(mn+mx)*.5;camera.location=center+Vector((.45,-.66,.58));camera.rotation_euler=(center-camera.location).to_track_quat('-Z','Y').to_euler();camera.data.ortho_scale=max(.14,(mx-mn).length*1.14)
 scene.render.filepath=str(B/(aid+'.png'));bpy.ops.render.render(write_still=True)
for obs in groups.values():
 for ob in obs:ob.hide_render=False;ob.hide_set(ob['lod']!='R0');ob.select_set(False)
bpy.ops.wm.save_as_mainfile(filepath=str(B/f'Priority_Ingredient_Stocks_{start:03d}_{end:03d}.blend'),compress=True)
for obs in groups.values():
 for ob in obs:
  if ob['lod']!='MASTER':ob.hide_set(False);ob.select_set(True)
camera.select_set(False)
bpy.ops.export_scene.gltf(filepath=str(B/f'Priority_Ingredient_Stocks_{start:03d}_{end:03d}.glb'),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE')
(B/'rows.json').write_text(json.dumps(meta,indent=2))
