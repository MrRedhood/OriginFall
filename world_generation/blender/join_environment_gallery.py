from pathlib import Path
import hashlib,json
root=Path(__file__).resolve().parent
index=json.loads((root/'OriginFall_Environment_Gallery.blend.parts.json').read_text())
data=bytearray()
for row in index['parts']:
    payload=(root/row['name']).read_bytes()
    if len(payload)!=row['bytes'] or hashlib.sha256(payload).hexdigest()!=row['sha256']:raise ValueError(row['name'])
    data.extend(payload)
if len(data)!=index['bytes'] or hashlib.sha256(data).hexdigest()!=index['sha256']:raise ValueError('invalid complete file')
(root/index['file']).write_bytes(data)
print('Verified and restored',index['file'])
