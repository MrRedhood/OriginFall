"""Reconstruct only original wildboar master from already-authorized repo source parts."""
from pathlib import Path
import argparse,hashlib,json
a=argparse.ArgumentParser();a.add_argument("source_dir",type=Path);a.add_argument("output_dir",type=Path);args=a.parse_args()
m=json.loads((args.source_dir/"WildBoar_RIGGED.blend.parts.json").read_text())
assert m["sha256"]=="fb4d700821b2cf2703953ba50fb012ce1892cc9950292e6292c4c32d2e9bbaa2"
args.output_dir.mkdir(exist_ok=True,parents=True);p=args.output_dir/m["reconstruct_to"]
assert p.name=="WildBoar_RIGGED.blend"
with p.open("wb") as out:
 for entry in m["parts"]:
  f=args.source_dir/entry["path"];assert f.name==entry["path"]
  b=f.read_bytes();assert len(b)==entry["size"] and hashlib.sha256(b).hexdigest()==entry["sha256"]
  out.write(b)
assert p.stat().st_size==m["size"] and hashlib.sha256(p.read_bytes()).hexdigest()==m["sha256"]
print("ORIGINAL_SOURCE_VERIFIED",p.stat().st_size)
