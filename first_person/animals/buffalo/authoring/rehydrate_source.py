"""Reconstruct only original buffalo master from already-authorized repo source parts."""
from pathlib import Path
import argparse,hashlib,json
a=argparse.ArgumentParser();a.add_argument("source_dir",type=Path);a.add_argument("output_dir",type=Path);args=a.parse_args()
m=json.loads((args.source_dir/"WaterBuffalo_RIGGED.blend.parts.json").read_text())
assert m["sha256"]=="f9a5cc80288ec1ffbd8bf5c4995e8080465cbc7ff672d0d32b7d142d9a0f9c30"
args.output_dir.mkdir(exist_ok=True,parents=True);p=args.output_dir/m["reconstruct_to"]
assert p.name=="WaterBuffalo_RIGGED.blend"
with p.open("wb") as out:
 for entry in m["parts"]:
  f=args.source_dir/entry["path"];assert f.name==entry["path"]
  b=f.read_bytes();assert len(b)==entry["size"] and hashlib.sha256(b).hexdigest()==entry["sha256"]
  out.write(b)
assert p.stat().st_size==m["size"] and hashlib.sha256(p.read_bytes()).hexdigest()==m["sha256"]
print("ORIGINAL_SOURCE_VERIFIED",p.stat().st_size)
