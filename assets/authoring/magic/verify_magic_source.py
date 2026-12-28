"""Verify saved Blender geometry and genuine animation transforms across sampled time."""
import bpy,json,pathlib
from mathutils import Matrix
root=pathlib.Path(__file__).resolve().parents[3];m=json.loads((root/'docs/assets/magic_visuals_manifest.json').read_text())
bpy.ops.wm.open_mainfile(filepath=str(root/'assets/blender/magic/OriginFall_Magic_Visuals.blend'));sc=bpy.context.scene
checks=0
def ck(x,k):
 global checks
 assert x,k;checks+=1
for r in m['records']:
 e=r['effect'];o=bpy.data.objects[e['root']];ck(o.type=='EMPTY',e['id']);ck(set(n.name for n in o.children)==set(e['mesh_nodes']),e['id'])
 n=0
 for ob in o.children:
  ob.data.calc_loop_triangles();n+=len(ob.data.loop_triangles)
  ck(not ob.data.validate(verbose=False,clean_customdata=False),ob.name+' valid mesh')
  ck(ob.animation_data and ob.animation_data.action,ob.name+' source action')
  sc.frame_set(1);base=ob.matrix_basis.copy();diff=0.
  for f in (13,25,37,49):
   sc.frame_set(f);diff=max(diff,max(abs(ob.matrix_basis[i][j]-base[i][j]) for i in range(4) for j in range(4)))
  ck(diff>.01,ob.name+' nonconstant motion')
  ck(all(mat.use_nodes and mat.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value>0 for mat in ob.data.materials),ob.name+' authored emission')
 ck(n==e['triangles'],e['id']+' saved geometry')
 if 'primary' in r:
  pp=r['primary']
  for tier in ['R0','R1']:
   ob=bpy.data.objects[pp['lod_nodes'][tier][0]];ob.data.calc_loop_triangles();ck(len(ob.data.loop_triangles)==pp['triangles'][tier],ob.name+' exact geometry');ck(not ob.data.validate(verbose=False,clean_customdata=False),ob.name+' valid mesh')
print('MAGIC_SOURCE_PASS',checks)
