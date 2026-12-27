import bpy,json
from pathlib import Path
p=Path(__file__).parent;summary={}
for d in sorted(p.glob('optimized_*')):
 r=json.loads((d/'rows.json').read_text());b=next(d.glob('*.blend'))
 bpy.ops.wm.open_mainfile(filepath=str(b))
 meshes=[o for o in bpy.data.objects if o.type=='MESH'];assert len(meshes)==len(r)*4,(b,len(meshes));assert all(o.data.color_attributes.get('FoodTint') for o in meshes),(b,'color attribute missing')
 summary[d.name]=len(meshes)
(p/'blender_reopen.json').write_text(json.dumps(summary,indent=2))
print('All Blender masters reopened:',sum(summary.values()))
