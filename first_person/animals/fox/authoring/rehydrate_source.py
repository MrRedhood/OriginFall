"""Reconstruct only original fox master from already-authorized repo source parts."""
from pathlib import Path
import argparse,hashlib,json
a=argparse.ArgumentParser();a.add_argument("source_dir",type=Path);a.add_argument("output_dir",type=Path);args=a.parse_args()
m=json.loads((args.source_dir/"Red_Fox_RIGGED.blend.parts.json").read_text())
assert m["sha256"]=="aea2d3237797d3bf2f962fdd883eff48f10667e275ad588150d450f871a5e5dd"
args.output_dir.mkdir(exist_ok=True,parents=True);p=args.output_dir/m["reconstruct_to"]
assert p.name=="Red_Fox_RIGGED.blend"
with p.open("wb") as out:
 for entry in m["parts"]:
  f=args.source_dir/entry["path"];assert f.name==entry["path"]
  b=f.read_bytes();assert len(b)==entry["size"] and hashlib.sha256(b).hexdigest()==entry["sha256"]
  out.write(b)
assert p.stat().st_size==m["size"] and hashlib.sha256(p.read_bytes()).hexdigest()==m["sha256"]
print("ORIGINAL_SOURCE_VERIFIED",p.stat().st_size)

# The previous repaired HQ is a separate, unchanged verified weight-field source.
m=json.loads((args.source_dir/"Red_Fox_SKIN_REPAIRED.blend.parts.json").read_text())
assert m["sha256"]=="ee10d1060510bb5b037219ac264a0232cafd0ce209abd43c790dba9836bba534"
p=args.output_dir/m["reconstruct_to"];assert p.name=="Red_Fox_SKIN_REPAIRED.blend"
with p.open("wb") as out:
 for e in m["parts"]:
  f=args.source_dir/e["path"];assert f.name==e["path"]
  b=f.read_bytes();assert len(b)==e["size"] and hashlib.sha256(b).hexdigest()==e["sha256"];out.write(b)
assert p.stat().st_size==m["size"] and hashlib.sha256(p.read_bytes()).hexdigest()==m["sha256"]
print("REPAIRED_SOURCE_VERIFIED",p.stat().st_size)
