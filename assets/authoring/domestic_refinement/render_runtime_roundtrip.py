"""Render exact exported GLB re-import separately in Blender to catch texture/skin
export semantics (source preview alone is not evidence of runtime appearance)."""
import bpy, sys,json,hashlib
from pathlib import Path
R=Path(__file__).resolve().parent;sys.path.insert(0,str(R));import build_birds_refined as birds;import refine_mammals as mammals
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
paths=[Path(p) for p in args] if args else [p.parent for p in R.glob('bird_work/*/authoring.json')]+[p.parent for p in R.glob('mammal_work/*/authoring.json') if p.parent.name!='pig']+[R/'pig_rebuild/final']
for path in paths:
 a=json.loads((path/'authoring.json').read_text());aid=a['id'];f=Path(a['runtime']);assert hashlib.sha256(f.read_bytes()).hexdigest()==a['runtime_sha256']
 birds.clear();bpy.ops.import_scene.gltf(filepath=str(f));rig=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE');o=bpy.data.objects[aid+'_R0']
 if 'life_stage' in a:birds.render(o,rig,path/'runtime_roundtrip_R0.png')
 else:mammals.render(o,rig,path/'runtime_roundtrip_R0.png')
 print('REFINED_ROUNDTRIP_RENDER',aid,f.name,flush=True)
