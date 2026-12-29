import bpy,sys
from pathlib import Path
root=Path(__file__).resolve().parent
tier=sys.argv[sys.argv.index('--')+1]
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
p=root/'candidates'/('PLT-000201_FP_FLOWERING_'+tier+'.glb')
bpy.ops.import_scene.gltf(filepath=str(p))
bpy.ops.wm.save_as_mainfile(filepath=str(root/('runtime_'+tier+'.blend')))
