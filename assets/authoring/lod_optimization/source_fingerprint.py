"""Fingerprint original source MASTER geometry, UVs and packed images."""
import bpy,hashlib,json,struct
m={}
for o in bpy.data.objects:
 if o.type=='MESH' and o.name.endswith('_MASTER'):
  h=hashlib.sha256()
  for v in o.data.vertices:h.update(struct.pack('<3f',*v.co))
  for p in o.data.polygons:
   h.update(struct.pack('<I',len(p.vertices)))
   for i in p.vertices:h.update(struct.pack('<I',i))
  for uv in o.data.uv_layers:
   for u in uv.data:h.update(struct.pack('<2f',*u.uv))
  for x in o.location:h.update(struct.pack('<f',x))
  m[o.name]=h.hexdigest()
images={i.name:hashlib.sha256(i.packed_file.data).hexdigest() for i in bpy.data.images if i.packed_file}
print('SOURCE_FINGERPRINT '+json.dumps({'masters':m,'packed_images':images},sort_keys=True))
