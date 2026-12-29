"""Reconstruct only original wolf master from already-authorized repo source parts."""
from pathlib import Path
import argparse,hashlib,json
a=argparse.ArgumentParser();a.add_argument("source_dir",type=Path);a.add_argument("output_dir",type=Path);args=a.parse_args()
m=json.loads((args.source_dir/"Grey_Wolf_RIGGED.blend.parts.json").read_text())
assert m["sha256"]=="0f03eb4d88b1f9c7a99e51ed4206d47d01581e511b73dc804716d3ae7061b141"
args.output_dir.mkdir(exist_ok=True,parents=True);p=args.output_dir/m["reconstruct_to"]
assert p.name=="Grey_Wolf_RIGGED.blend"
with p.open("wb") as out:
 for entry in m["parts"]:
  f=args.source_dir/entry["path"];assert f.name==entry["path"]
  b=f.read_bytes();assert len(b)==entry["size"] and hashlib.sha256(b).hexdigest()==entry["sha256"]
  out.write(b)
assert p.stat().st_size==m["size"] and hashlib.sha256(p.read_bytes()).hexdigest()==m["sha256"]
print("ORIGINAL_SOURCE_VERIFIED",p.stat().st_size)

# The previous repaired HQ is a separate, unchanged verified weight-field source.
m=json.loads((args.source_dir/"Grey_Wolf_SKIN_REPAIRED.blend.parts.json").read_text())
assert m["sha256"]=="f8edac6cb3a19c7ffca313880c5c383d66dc716fdc1622970f47c378dc352f8b"
p=args.output_dir/m["reconstruct_to"];assert p.name=="Grey_Wolf_SKIN_REPAIRED.blend"
with p.open("wb") as out:
 for e in m["parts"]:
  f=args.source_dir/e["path"];assert f.name==e["path"]
  b=f.read_bytes();assert len(b)==e["size"] and hashlib.sha256(b).hexdigest()==e["sha256"];out.write(b)
assert p.stat().st_size==m["size"] and hashlib.sha256(p.read_bytes()).hexdigest()==m["sha256"]
print("REPAIRED_SOURCE_VERIFIED",p.stat().st_size)
