"""Validate exact editable Blender source, independent meshes and packed original texture pixels."""
import bpy,json,sys,math
from pathlib import Path
root=Path(sys.argv[sys.argv.index('--')+1]);manifest=json.loads((root/'docs/assets/dedicated_campus_exteriors_manifest.json').read_text())
bpy.ops.wm.open_mainfile(filepath=str(root/'assets/blender/buildings/Dedicated_Campuses_001.blend'))
count=0
def ck(ok,msg):
 global count
 assert ok,msg
 count+=1
meshobjs=[o for o in bpy.data.objects if o.type=='MESH'];ck(len(meshobjs)==75,'exact 75 source role meshes')
ck(len(bpy.data.materials)==1,'one shared PBR material')
mat=bpy.data.materials['CampusExterior_PBR'];imgs=[n.image for n in mat.node_tree.nodes if n.type=='TEX_IMAGE']
ck(len(imgs)==2 and all(x.packed_file and tuple(x.size)==(512,512) for x in imgs),'two packed original 512 square images')
normal=next(x for x in imgs if 'Normal' in x.name);data=list(normal.pixels[:65536]);ck(min(data[2::4])>.8 and max(data[0::4])-min(data[0::4])>.02,'actual nonblack source normal pixels')
for row in manifest['records']:
 for role,b in row['runtime_mesh_roles'].items():
  ob=bpy.data.objects[b['node']]
  ck(ob.type=='MESH' and ob.data.materials[0]==mat,'independent named mesh')
  ck(ob['building_id']==row['id'] and ob['role']==role and ob['exterior_only']==True,'exact asset metadata')
  ck(ob.hide_render==(role!='R0'),'gallery hides alternate roles')
  ck(len(ob.data.uv_layers)==1 and len(ob.data.color_attributes)>=1,'UV/color attributes')
  ck(all(math.isfinite(q) for v in ob.data.vertices for q in v.co),'finite mesh coordinates')
  ob.data.calc_loop_triangles();ck(len(ob.data.loop_triangles)==b['triangles'],'source triangle count exact')
  ck(min(v.co.z for v in ob.data.vertices)>=-.001,'ground local mesh coordinates')
print('CAMPUS_SOURCE_QA_OK',count,'checks, 75 role meshes')
