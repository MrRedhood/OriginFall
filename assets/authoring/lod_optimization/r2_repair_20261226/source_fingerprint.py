"""Fingerprint actual reopened Blender source objects and packed textures."""
import bpy,sys,hashlib,json,struct
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);r={'objects':{},'packed_images':{}}
def hv(h,v):
 h.update(struct.pack('<'+'d'*len(v),*v))
for o in bpy.data.objects:
 if o.type!='MESH':continue
 h=hashlib.sha256()
 for row in o.matrix_world:hv(h,row)
 m=o.data
 for v in m.vertices:hv(h,v.co)
 for p in m.polygons:
  h.update(struct.pack('<ii?',len(p.vertices),p.material_index,p.use_smooth))
  for i in p.vertices:h.update(struct.pack('<I',i))
 for layer in m.uv_layers:
  h.update(layer.name.encode())
  for v in layer.data:hv(h,v.uv)
 for mat in m.materials:h.update((mat.name if mat else '').encode())
 m.calc_loop_triangles();r['objects'][o.name]={'sha256':h.hexdigest(),'triangles':len(m.loop_triangles),'vertices':len(m.vertices),'data_name':m.name,'materials':[m.name if m else '' for m in m.materials]}
for i in bpy.data.images:
 if i.packed_file:r['packed_images'][i.name]={'sha256':hashlib.sha256(i.packed_file.data).hexdigest(),'size':list(i.size)}
out.write_text(json.dumps(r,indent=2))
print('SOURCE_FINGERPRINT',len(r['objects']),len(r['packed_images']))
