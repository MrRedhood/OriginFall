"""Reconstruct only original donkey master from already-authorized repo source parts."""
from pathlib import Path
import argparse,hashlib,json
a=argparse.ArgumentParser();a.add_argument("source_dir",type=Path);a.add_argument("output_dir",type=Path);args=a.parse_args()
m=json.loads((args.source_dir/"Donkey_RIGGED.blend.parts.json").read_text())
assert m["sha256"]=="1491c55326eb7c4c9dfcdaf99726dca89b421e953d816785bca22b1bce764339"
args.output_dir.mkdir(exist_ok=True,parents=True);p=args.output_dir/m["reconstruct_to"]
assert p.name=="Donkey_RIGGED.blend"
with p.open("wb") as out:
 for entry in m["parts"]:
  f=args.source_dir/entry["path"];assert f.name==entry["path"]
  b=f.read_bytes();assert len(b)==entry["size"] and hashlib.sha256(b).hexdigest()==entry["sha256"]
  out.write(b)
assert p.stat().st_size==m["size"] and hashlib.sha256(p.read_bytes()).hexdigest()==m["sha256"]
print("ORIGINAL_SOURCE_VERIFIED",p.stat().st_size)
