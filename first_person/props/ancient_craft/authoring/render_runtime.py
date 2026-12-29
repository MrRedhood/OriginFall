import bpy,sys
from pathlib import Path
root=Path(__file__).resolve().parent;p=Path(sys.argv[sys.argv.index("--")+1]).resolve()
bpy.ops.object.select_all(action="SELECT");bpy.ops.object.delete(use_global=False);bpy.ops.import_scene.gltf(filepath=str(p))
bpy.ops.wm.save_as_mainfile(filepath=str(root/(p.stem+"_preview.blend")))
