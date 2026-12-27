import bpy,sys,json
from pathlib import Path
for p0 in sys.argv[sys.argv.index('--')+1:]:
 p=Path(p0);d=json.loads(p.with_name('manifest.json').read_text());id=d['id'];bpy.ops.wm.open_mainfile(filepath=str(p));rig=bpy.data.objects[id+'_RIG'];meshes=[bpy.data.objects[id+'_'+t] for t in ('R0','R1','HQ')];actions={s.action for t in rig.animation_data.nla_tracks for s in t.strips}
 assert len(actions)==15,(id,len(actions))
 for ob in list(bpy.data.objects):
  if ob not in meshes+[rig]:bpy.data.objects.remove(ob,do_unlink=True)
 for a in list(bpy.data.actions):
  if a not in actions:bpy.data.actions.remove(a)
 for m in list(bpy.data.materials):
  if m.users==0:bpy.data.materials.remove(m)
 for im in list(bpy.data.images):
  if im.users==0:bpy.data.images.remove(im)
 d['clips']=sorted(a.name for a in actions);d['source_cleanup']='Removed unused copied adult action/armature dependencies from rest-surface topology reference.'
 bpy.ops.wm.save_as_mainfile(filepath=str(p),compress=True);p.with_name('manifest.json').write_text(json.dumps(d,indent=2));print('CLEAN',id,len(actions),flush=True)
