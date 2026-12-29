"""Helper for runtime exporter; convert packed master 1k maps to 512px derivatives."""
import bpy,io
from pathlib import Path
from PIL import Image
import numpy as np
def clamp_textures(root,max_size=512):
 output=root/"runtime_textures";output.mkdir(exist_ok=True)
 replaced={}
 for mat in bpy.data.materials:
  if not mat.use_nodes or mat.users==0:continue
  for node in mat.node_tree.nodes:
   old=node.image if node.type=="TEX_IMAGE" else None
   if old is None or max(old.size)<=max_size:continue
   if old.name in replaced:node.image=replaced[old.name];continue
   data=bytes(old.packed_file.data) if old.packed_file else Path(bpy.path.abspath(old.filepath)).read_bytes()
   img=Image.open(io.BytesIO(data));has_alpha="A" in img.getbands()
   img=img.convert("RGBA" if has_alpha else "RGB");img.thumbnail((max_size,max_size),Image.Resampling.LANCZOS)
   is_normal="normal" in node.name.lower() or "nor_gl" in old.name.lower()
   if is_normal:
    arr=np.asarray(img,dtype=np.float32)/127.5-1
    arr/=np.maximum(np.linalg.norm(arr,axis=2,keepdims=True),1e-6)
    img=Image.fromarray(np.clip((arr+1)*127.5,0,255).astype(np.uint8))
   name=old.name.replace("/","_").replace("\\","_").split(".")[0]
   path=output/(name+f"_{max_size}"+(".png" if is_normal or has_alpha else ".jpg"))
   if is_normal or has_alpha:img.save(path,optimize=True)
   else:img.save(path,quality=92,subsampling=0)
   new=bpy.data.images.load(str(path),check_existing=True);new.colorspace_settings.name=old.colorspace_settings.name
   if new.colorspace_settings.name=="Non-Color":new.alpha_mode="STRAIGHT"
   node.image=new;replaced[old.name]=new
 return len(replaced)

