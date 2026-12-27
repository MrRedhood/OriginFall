"""Reconstruct and verify exact giant waterbuffalo Blender source from lossless transport parts."""
import sys,json,hashlib,pathlib
index=pathlib.Path(sys.argv[1]).resolve()
m=json.loads(index.read_text());out=index.parent/m["reconstruct_to"]
assert not out.exists(), "Refusing to overwrite an existing Blender source"
data=[]
for x in m["parts"]:
 f=index.parent/x["path"];b=f.read_bytes()
 assert len(b)==x["size"] and hashlib.sha256(b).hexdigest()==x["sha256"],f.name
 data.append(b)
b=b"".join(data)
assert len(b)==m["size"] and hashlib.sha256(b).hexdigest()==m["sha256"]
with out.open("xb") as f:f.write(b)
print("Verified exact Blender source:",out)

