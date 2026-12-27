from pathlib import Path
import hashlib,json
root=Path(__file__).resolve().parent
index=json.loads((root/'OriginFall_Woodland_Region.blend.parts.json').read_text())
data=bytearray()
for part in index['parts']:
    payload=(root/part['name']).read_bytes()
    if len(payload)!=part['bytes'] or hashlib.sha256(payload).hexdigest()!=part['sha256']:raise ValueError(part['name'])
    data.extend(payload)
if len(data)!=index['bytes'] or hashlib.sha256(data).hexdigest()!=index['sha256']:raise ValueError('whole file')
(root/index['file']).write_bytes(data)
print('Reconstructed verified Blender source',index['file'])
