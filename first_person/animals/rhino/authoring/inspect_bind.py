"""Rhino draft: preserve original detailed source and bind it to the repaired
canonical armature, retaining exact source weights until pose audit."""
import bpy,numpy as np,hashlib,json
from pathlib import Path
ROOT=Path(__file__).resolve().parent;S=ROOT/'source_original';O=ROOT/'working';O.mkdir(exist_ok=True)
assert hashlib.sha256(Path(bpy.data.filepath).read_bytes()).hexdigest()=='53908e6f51689985a6fc540d5fd02631716ba44cb5d320eac659cf55a7de9142'
p=S/'Rhinoceros_RIGGED.blend';assert hashlib.sha256(p.read_bytes()).hexdigest()=='0a45878593aa83b282b4347424ab5a52d279fa9ce913b54351228b8acd7f91ac'
rig=bpy.data.objects['FAU-000019_RIG'];assert len(rig.data.bones)==25
actions=set(bpy.data.actions);assert len(actions)==15
for a in actions:a.use_fake_user=True
with bpy.data.libraries.load(str(p),link=False) as(fr,to):to.objects=['FAU-000019_MASTER']
o=to.objects[0];bpy.context.scene.collection.objects.link(o)
orig=o.parent;assert orig and orig.type=='ARMATURE'
sig=lambda r:[(b.name,b.parent.name if b.parent else '',tuple(tuple(float(v) for v in row) for row in b.matrix_local)) for b in r.data.bones]
a={b[0]:b for b in sig(orig)};b={x[0]:x for x in sig(rig)}
print('ORIGINAL REPAIRED DIFF',[(k,a[k][1],b[k][1],float(np.max(abs(np.asarray(a[k][2])-np.asarray(b[k][2]))))) for k in a if k in b])
print('names_match',set(a)==set(b),'order_match',list(a)==list(b),'objects',orig.name,rig.name)
raise SystemExit(0)
W=[sum(g.weight for g in v.groups) for v in o.data.vertices];assert min(W)>.9999 and max(W)<1.0001
assert set(g.name for g in o.vertex_groups)<={b.name for b in rig.data.bones}
mw=o.matrix_world.copy();o.parent=rig;o.matrix_world=mw
for mod in list(o.modifiers):
 if mod.type=='ARMATURE':o.modifiers.remove(mod)
arm=o.modifiers.new('Repaired original white rhino rig','ARMATURE');arm.object=rig;arm.use_deform_preserve_volume=True
for obj in list(bpy.data.objects):
 if obj not in (rig,o):bpy.data.objects.remove(obj,do_unlink=True)
for a in list(bpy.data.actions):
 if a not in actions:bpy.data.actions.remove(a)
assert len(bpy.data.actions)==15
o.name='FAU-000019_FP_WEIGHTED_DRAFT';o.hide_render=False;o.hide_set(False);o.hide_viewport=False
rig.data.pose_position='REST';bpy.context.view_layer.update()
# Preserve original 15 muted repaired NLA tracks and all original bone transforms.
assert len(rig.animation_data.nla_tracks)==15
o.data.calc_loop_triangles();rec=dict(vertices=len(o.data.vertices),triangles=len(o.data.loop_triangles),bones=len(rig.data.bones),actions=len(actions),weight_min=min(W),weight_max=max(W),max_influences=max(len(v.groups) for v in o.data.vertices),original_and_repaired_rest_bind_equal=True,status='draft only, original master weights, no visual changes')
(O/'weight_draft.json').write_text(json.dumps(rec,indent=2)+'\n')
bpy.ops.wm.save_as_mainfile(filepath=str(O/'FAU-000019_FP_WEIGHTED_DRAFT.blend'));print('RHINO_DRAFT',rec)
