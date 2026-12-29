import bpy,sys
from pathlib import Path
root=Path(__file__).resolve().parent
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(root/'candidates/FOD-000005_FP_OPEN_MASTER_R0.glb'))
bpy.ops.wm.save_as_mainfile(filepath=str(root/'runtime_pot_R0.blend'))
