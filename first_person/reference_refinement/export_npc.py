from pathlib import Path
base=Path(__file__).resolve().parent.parent/"authoring"
p=base/"export_story_character.py"
src=p.read_text().replace('out=root/"runtime"','out=root/"npc_runtime"').replace('root/"characters/textures/story_skin_micro_normal.png"','root/"npc_characters/textures/story_skin_micro_normal.png"')
# R0 may use detailed wardrobe accessories; if over the cap, simplify only meshes without face morphs.
src=src.replace('initial=sum(tris(o) for o in meshes)','''initial=sum(tris(o) for o in meshes)
if tier=="R0" and initial>cap:
 fixed=sum(tris(o) for o in meshes if o.data.shape_keys)
 adjustable=sum(tris(o) for o in meshes if not o.data.shape_keys)
 reduce=max(.15,(cap*.97-fixed)/max(1,adjustable))
 for o in meshes:
  if o.data.shape_keys or tris(o)<50:continue
  active(o);d=o.modifiers.new("R0 bounded nonfacial detail","DECIMATE");d.ratio=reduce
  bpy.ops.object.modifier_move_to_index(modifier=d.name,index=0);bpy.ops.object.modifier_apply(modifier=d.name)
''')
__file__=str(p);exec(compile(src,str(p),"exec"),globals())
