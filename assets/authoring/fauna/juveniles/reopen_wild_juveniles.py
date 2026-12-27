import bpy,json
from pathlib import Path
import sys
for path in sys.argv[sys.argv.index('--')+1:]:
 p=Path(path);bpy.ops.wm.open_mainfile(filepath=str(p));d=json.loads(p.with_name('manifest.json').read_text());rig=next(o for o in bpy.data.objects if o.type=='ARMATURE');meshes=[o for o in bpy.data.objects if o.type=='MESH'];assert len(rig.data.bones)==d['bones'] and len(meshes)==2
 assert len(bpy.data.actions)==len(d['clips'])
 assert all(im.packed_file for im in bpy.data.images if im.source=='FILE')
 for o in meshes:o.data.calc_loop_triangles();assert len(o.data.loop_triangles)==d['triangle_counts'][o.name.split('_')[-1]]
 print('REOPEN_OK',d['id'],len(rig.data.bones),len(bpy.data.actions),len(meshes),flush=True)
