"""Reconstruct only original horse master from already-authorized repo source parts."""
from pathlib import Path
import argparse,hashlib,json
a=argparse.ArgumentParser();a.add_argument("source_dir",type=Path);a.add_argument("output_dir",type=Path);args=a.parse_args()
m=json.loads((args.source_dir/"Horse_RIGGED.blend.parts.json").read_text())
assert m["sha256"]=="0dad8f793aa8aa5012a260f28d3a80782168757199977755b75d3ef7416dec8a"
args.output_dir.mkdir(exist_ok=True,parents=True);p=args.output_dir/m["reconstruct_to"]
assert p.name=="Horse_RIGGED.blend"
with p.open("wb") as out:
 for entry in m["parts"]:
  f=args.source_dir/entry["path"];assert f.name==entry["path"]
  b=f.read_bytes();assert len(b)==entry["size"] and hashlib.sha256(b).hexdigest()==entry["sha256"]
  out.write(b)
assert p.stat().st_size==m["size"] and hashlib.sha256(p.read_bytes()).hexdigest()==m["sha256"]
print("ORIGINAL_SOURCE_VERIFIED",p.stat().st_size)
