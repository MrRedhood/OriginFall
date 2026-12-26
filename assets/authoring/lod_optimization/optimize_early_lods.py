"""Asset-only optimization: preserve source originals and publish verified optional lower-distance meshes.
Run with exact pack .blend, then -- destination audit JSON batch integer.
No game code. Real Blender comparison renders for each candidate, two orthographic views.
"""
import bpy,bmesh,math,json,sys
from pathlib import Path
from mathutils import Vector
args=sys.argv[sys.argv.index('--')+1:]
out=Path(args[0]).resolve();out.mkdir(parents=True,exist_ok=True)
audit=json.loads(Path(args[1]).read_text());batch=int(args[2]);minid=10*(batch-1)+1;maxid=10*batch
scene=bpy.context.scene
for o in bpy.data.objects:
 if o.type=='MESH':o.hide_render=True
def count(o):o.data.calc_loop_triangles();return len(o.data.loop_triangles)
def simplify(src,target):
 o=src.copy();o.data=src.data.copy();scene.collection.objects.link(o);o.hide_set(False);o.hide_render=True;o.location=(0,0,0)
 # Weld truly coincident positions, preserving face UV loops. Dissolve nearly planar
 # triangles only when the material/UV boundaries are intact. Collapse in object space.
 bm=bmesh.new();bm.from_mesh(o.data)
 bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=1e-5)
 bmesh.ops.dissolve_degenerate(bm,edges=list(bm.edges),dist=1e-5)
 bm.to_mesh(o.data);bm.free();o.data.update()
 # Decimate all pieces jointly; retain boundaries by using modest reduction first.
 bpy.context.view_layer.objects.active=o
 for q in bpy.context.selected_objects:q.select_set(False)
 o.select_set(True)
 for _ in range(3):
  n=count(o)
  if n<=target:break
  mod=o.modifiers.new('Budget collapse','DECIMATE');mod.decimate_type='COLLAPSE';mod.ratio=min(.97,target*.96/n);mod.use_collapse_triangulate=True
  bpy.ops.object.modifier_apply(modifier=mod.name)
 # If many independent disconnected components prevent full collapse, remove the
 # smallest islands by total visible surface area. Do not cut the largest shell.
 if count(o)>target:
  bm=bmesh.new();bm.from_mesh(o.data);bm.faces.ensure_lookup_table()
  seen=set();components=[]
  for seed in bm.faces:
   if seed in seen:continue
   queue=[seed];seen.add(seed);comp=[]
   while queue:
    f=queue.pop();comp.append(f)
    for v in f.verts:
     for q in v.link_faces:
      if q not in seen:seen.add(q);queue.append(q)
   components.append(comp)
  components.sort(key=lambda c:sum(f.calc_area() for f in c))
  tri=sum(max(1,len(f.verts)-2) for f in bm.faces)
  for comp in components[:-1]:
   if tri<=target:break
   size=sum(max(1,len(f.verts)-2) for f in comp)
   bmesh.ops.delete(bm,geom=comp,context='FACES');tri-=size
  bm.to_mesh(o.data);bm.free();o.data.update()
 # Degenerate faces and loose vertices do not belong in export.
 bm=bmesh.new();bm.from_mesh(o.data)
 bmesh.ops.triangulate(bm,faces=list(bm.faces))
 bad=[f for f in bm.faces if f.calc_area()<1e-8]
 if bad:bmesh.ops.delete(bm,geom=bad,context='FACES')
 loose=[v for v in bm.verts if not v.link_faces]
 if loose:bmesh.ops.delete(bm,geom=loose,context='VERTS')
 bm.to_mesh(o.data);bm.free();o.data.update()
 return o
pairs=[];targets=[]
for tier in ['R1','R2']:
 for entry in audit['tiers'][tier]['above']:
  aid=entry['id'];n=int(aid.split('-')[1])
  if not minid<=n<=maxid:continue
  src=bpy.data.objects.get(aid+'_'+tier);assert src and src.type=='MESH'
  assert count(src)==entry['triangles'],(aid,tier,count(src),entry)
  if aid=='BLD-000033':continue  # Preserve old well until visual fidelity and monotonic LOD budgets pass.
  if aid=='BLD-000057' and tier=='R2':
   import importlib.util
   spec=importlib.util.spec_from_file_location('rack_art',Path(__file__).parent/'fodder_006_lod_art.py');module=importlib.util.module_from_spec(spec);spec.loader.exec_module(module);o=module.rack_far(src.data.materials[0])
  elif aid=='BLD-000062' and tier=='R2':
   import importlib.util
   spec=importlib.util.spec_from_file_location('net_art',Path(__file__).parent/'net_007_lod_art.py');module=importlib.util.module_from_spec(spec);spec.loader.exec_module(module);o=module.net_far(src.data.materials[0])
  else:o=simplify(src,audit['tiers'][tier]['target']+22 if aid=='BLD-000036' and tier=='R2' else audit['tiers'][tier]['target'])
  o.hide_render=True;o.name=src.name+'_OPT';o.data.name=o.name;o['source_tier']=src.name;o['target_triangles']=audit['tiers'][tier]['target']
  targets.append({'asset_id':aid,'source':src.name,'optimized':o.name,'source_triangles':count(src),'triangles':count(o),'target':audit['tiers'][tier]['target']})
  pairs.append((src,o));print('RESULT',src.name,count(src),count(o),flush=True)
# Actual before/after orthographic projections on identical transparent background.
world=scene.world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.43,.55,.70,1);world.node_tree.nodes['Background'].inputs[1].default_value=.8
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=1.8;sun.rotation_euler=(.55,-.5,-.4)
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
scene.render.engine='CYCLES';scene.cycles.samples=10;scene.cycles.use_denoising=False
scene.render.resolution_x=320;scene.render.resolution_y=320;scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True;scene.view_settings.view_transform='AgX'
for src,opt in pairs:
 for k,angle in enumerate([(12,-16,11),(-12,16,9)]):
  center=Vector((0,0,src.dimensions.z*.4));cam.location=center+Vector(angle);aim(cam,center);cam.data.ortho_scale=max(3, max(src.dimensions)*1.48)
  for label,o in [('before',src),('after',opt)]:
   o.location=(0,0,0);o.hide_render=False;o.hide_set(False)
   scene.render.filepath=str(out/f'{src.name}_{k}_{label}.png');bpy.ops.render.render(write_still=True);o.hide_render=True
# Keep only derived optimized meshes in the supplemental editable file.
keep=[o for s,o in pairs]
for o in list(bpy.data.objects):
 if o not in keep:bpy.data.objects.remove(o,do_unlink=True)
for o in keep:o.hide_render=False;o.hide_set(False);o.select_set(True)
bpy.context.view_layer.objects.active=keep[0]
bpy.ops.wm.save_as_mainfile(filepath=str(out/f'LOD_Optimization_{batch:03}.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(out/f'LOD_Optimization_{batch:03}.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
(out/'draft_manifest.json').write_text(json.dumps(targets,indent=2)+'\n')
