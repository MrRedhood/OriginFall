"""Reconstruct editable Blender runtime skin sources from the exact revised
mobile and optional HQ GLBs. Original master authoring files are retained in
the repository; these sources represent verified repaired runtime skin/clip
state. No duplicate authoritative skeleton or duplicate animal identities."""
import bpy,sys,json,hashlib
from pathlib import Path
from mathutils import Vector
B=Path(sys.argv[sys.argv.index('--')+1]);P=B/'godotqa';R=json.load(open(P/'game/data/animal_animation_bindings.json'));ids=json.load(open(B/'spec.json'))['ids'];out=B/'editable';out.mkdir(exist_ok=True);report=[]
for aid in ids:
 stem=Path(R['animals'][aid]['path']).name.removesuffix('_mobile.glb');mobile=P/'animal_assets'/f'{stem}_mobile.glb';hq=P/'animal_assets'/f'{stem}_HQ.glb'
 bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(mobile))
 mr=next(o for o in bpy.data.objects if o.type=='ARMATURE')
 mr.name=aid+'_RIG';origbones={b.name:b.matrix_local.copy() for b in mr.data.bones}
 for o in list(bpy.data.objects):
  if o.type=='MESH' and o.name not in (aid+'_R0',aid+'_R1'):assert not any(m.type=='ARMATURE' for m in o.modifiers);bpy.data.objects.remove(o,do_unlink=True)
 mob_names={o.name for o in bpy.data.objects if o.type=='MESH'};assert mob_names=={aid+'_R0',aid+'_R1'}
 pre=set(bpy.data.objects)
 bpy.ops.import_scene.gltf(filepath=str(hq))
 new=set(bpy.data.objects)-pre;hr=next(o for o in new if o.type=='ARMATURE');hqmesh=next(o for o in new if o.type=='MESH' and o.name==aid+'_HQ');assert hqmesh.name==aid+'_HQ'
 for o in list(new):
  if o.type=='MESH' and o!=hqmesh:assert not any(m.type=='ARMATURE' for m in o.modifiers);bpy.data.objects.remove(o,do_unlink=True)
 assert set(origbones)=={b.name for b in hr.data.bones}
 for b in hr.data.bones:
  assert max(abs(b.matrix_local[i][j]-origbones[b.name][i][j]) for i in range(4) for j in range(4))<1e-5,b.name
 # Exact original duplicated imported bind transforms are identical; preserving
 # matrix_world avoids reparenting changes. Both mesh tiers share a single
 # editable skeleton and canonical animation tracks.
 mw=hqmesh.matrix_world.copy();hqmesh.parent=mr;hqmesh.matrix_world=mw
 for mod in hqmesh.modifiers:
  if mod.type=='ARMATURE':mod.object=mr
 bpy.data.objects.remove(hr,do_unlink=True)
 # Remove duplicate imported empty transform nodes with no children.
 for o in list(bpy.data.objects):
  if o.type=='EMPTY' and not o.children:bpy.data.objects.remove(o,do_unlink=True)
 for o in bpy.data.objects:
  if o.type=='MESH':
   o.hide_set(not o.name.endswith('_R0'));o.hide_render=not o.name.endswith('_R0')
   assert all(len(v.groups)<=4 and abs(sum(g.weight for g in v.groups)-1)<1e-3 for v in o.data.vertices)
 if mr.animation_data:
  for tr in mr.animation_data.nla_tracks:tr.mute=True
  mr.animation_data.action=None
 for b in mr.pose.bones:b.matrix_basis.identity()
 for im in bpy.data.images:
  if im.has_data and not im.packed_file:im.pack()
 # Actual editable bundle, no unrelated screenshot or mock asset.
 dest=out/f'{stem}_SKIN_REPAIRED.blend';bpy.ops.wm.save_as_mainfile(filepath=str(dest),compress=True)
 bpy.ops.wm.open_mainfile(filepath=str(dest))
 arm=[x for x in bpy.data.objects if x.type=='ARMATURE'];ms=[x for x in bpy.data.objects if x.type=='MESH'];assert len(arm)==1 and {x.name for x in ms}=={aid+'_R0',aid+'_R1',aid+'_HQ'}
 assert set(origbones)=={b.name for b in arm[0].data.bones}
 counts={o.name:len(o.data.polygons) for o in ms}
 report.append({'id':aid,'source':dest.name,'source_sha256':hashlib.sha256(dest.read_bytes()).hexdigest(),'triangles':counts,'bones':len(origbones),'actual_blender_reopen':True,'mobile_sha256':hashlib.sha256(mobile.read_bytes()).hexdigest(),'hq_sha256':hashlib.sha256(hq.read_bytes()).hexdigest(),'native_tracks':list(tr.name for tr in arm[0].animation_data.nla_tracks) if arm[0].animation_data else []})
 print('ACTUAL_RUNTIME_SKIN_SOURCE_REOPEN',aid,counts,len(origbones),flush=True)
(B/'editable_source_qa.json').write_text(json.dumps(report,indent=2));print('ACTUAL_RUNTIME_SKIN_SOURCES_REOPENED',len(report),flush=True)
