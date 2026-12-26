"""Remove only identical unreferenced appended atlas copies from optimized authoring source."""
import bpy,hashlib,json,sys,re
from pathlib import Path
p=Path(sys.argv[sys.argv.index('--')+1]);expected=json.loads(Path(sys.argv[sys.argv.index('--')+2]).read_text().split('SOURCE_FINGERPRINT ')[1])['packed_images']
for mesh in list(bpy.data.meshes):
 if mesh.users==0:bpy.data.meshes.remove(mesh)
for m in list(bpy.data.materials):
 if m.users==0 and re.search(r'\.\d{3}$',m.name):bpy.data.materials.remove(m)
for image in list(bpy.data.images):
 if not image.packed_file or image.name in expected:continue
 base=re.sub(r'\.\d{3}$','',image.name);sha=hashlib.sha256(image.packed_file.data).hexdigest()
 assert base in expected and expected[base]==sha,(image.name,sha)
 assert image.users==0,(image.name,image.users)
 bpy.data.images.remove(image)
print('CLEAN_ATLAS',sorted(i.name for i in bpy.data.images if i.packed_file))
bpy.ops.wm.save_as_mainfile(filepath=str(p),compress=True)
