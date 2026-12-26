"""Separate the high detail source from lightweight rigged LOD source for repository durability."""
import bpy,sys
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);mode=sys.argv[sys.argv.index('--')+2];out.mkdir(parents=True,exist_ok=True)
aid=next(o.name.split('_')[0] for o in bpy.data.objects if o.name.endswith('_MASTER'));title='Asian_Elephant' if aid.endswith('000002') else 'African_Elephant'
keep={aid+'_MASTER'} if mode=='MASTER' else {aid+'_R0',aid+'_R1',aid+'_HQ',aid+'_RIG'}
for o in list(bpy.data.objects):
 if o.name not in keep:bpy.data.objects.remove(o,do_unlink=True)
for bank in (bpy.data.meshes,bpy.data.armatures,bpy.data.materials,bpy.data.images,bpy.data.materials,bpy.data.images):
 for a in list(bank):
  if a.users==0:bank.remove(a)
if mode=='MASTER':
 o=bpy.data.objects[aid+'_MASTER'];o.parent=None
 for mod in list(o.modifiers):o.modifiers.remove(mod)
 for g in list(o.vertex_groups):o.vertex_groups.remove(g)
 for a in list(bpy.data.actions):
  if a.users==0:bpy.data.actions.remove(a)
 o.hide_set(False);o.hide_render=False
else:
 for o in bpy.data.objects:
  if o.type=='MESH':o.hide_set(not o.name.endswith('_HQ'));o.hide_render=not o.name.endswith('_HQ')
bpy.ops.wm.save_as_mainfile(filepath=str(out/(title+'_'+mode+'.blend')),compress=True)
print('SOURCE_SPLIT_OK',mode,flush=True)
