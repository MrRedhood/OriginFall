"""Prepare a compact editable woody master from the pinned CC0 original tree."""
import bpy,numpy as np,json,hashlib
from pathlib import Path
from mathutils import Vector
root=Path(__file__).resolve().parent
for r in json.loads((root/'prop_source_manifest.json').read_text())['records']:
 p=root/'sources'/r['asset_id']/r['path'];assert p.stat().st_size==r['bytes'] and hashlib.sha256(p.read_bytes()).hexdigest()==r['sha256']
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(root/'sources/jacaranda_tree/jacaranda_tree_1k.gltf'))
tree=next(o for o in bpy.context.scene.objects if o.type=='MESH');bpy.context.view_layer.objects.active=tree;tree.select_set(True)
lo=Vector(tuple(min(v[i] for v in tree.bound_box) for i in range(3)));hi=Vector(tuple(max(v[i] for v in tree.bound_box) for i in range(3)))
bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.separate(type='MATERIAL');bpy.ops.object.mode_set(mode='OBJECT')
objects=[o for o in bpy.context.scene.objects if o.type=='MESH']
def active(o):
 bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
# The source's green leaves are not suitable for the original flowering variant.
leaf=next(o for o in objects if 'leaves' in o.data.materials[o.data.polygons[0].material_index].name)
bpy.data.objects.remove(leaf,do_unlink=True)
wood=[o for o in bpy.context.scene.objects if o.type=='MESH'];assert len(wood)==2
offset=Vector((-(lo.x+hi.x)/2,-(lo.y+hi.y)/2,-lo.z))
for o in wood:
 active(o);o.data.calc_loop_triangles();before=len(o.data.loop_triangles)
 dec=o.modifiers.new('Retain editable source branching and bark','DECIMATE');dec.ratio=min(1,140000/before);bpy.ops.object.modifier_apply(modifier=dec.name)
 o.data.calc_loop_triangles();o.location+=offset;o['canonical_visual_id']='PLT-000201'
 print('WOOD_RETAINED',o.name,before,len(o.data.loop_triangles),flush=True)
bpy.ops.file.pack_all();out=root/'candidates'/'PLT-000201_FP_FLOWERING_MASTER.blend'
bpy.ops.wm.save_as_mainfile(filepath=str(out));print('JACARANDA_WOOD_MASTER',out.stat().st_size,flush=True)
