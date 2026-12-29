"""Reconstruct exact existing lion source masters from repository parts."""
import json,hashlib,argparse
from pathlib import Path
a=argparse.ArgumentParser();a.add_argument("source_dir",type=Path);a.add_argument("output_dir",type=Path);args=a.parse_args()
expected={"African_Lion_RIGGED": "e2fd73580f33b9f7c68c1c3bf0ecfadebac84b9ab40181c48d521ef3f50fc1d0", "African_Lion_REALISTIC":"6d844f301797af876b1289fa19bbcec0a1502744b7ff71e8bd92d628a9150361"}
args.output_dir.mkdir(exist_ok=True,parents=True)
for name,sha in expected.items():
 m=json.loads((args.source_dir/(name+".blend.parts.json")).read_text());assert m["sha256"]==sha
 p=args.output_dir/m["reconstruct_to"];assert p.name==name+".blend"
 with p.open("wb") as out:
  for e in m["parts"]:
   f=args.source_dir/e["path"];assert f.name==e["path"]
   b=f.read_bytes();assert len(b)==e["size"] and hashlib.sha256(b).hexdigest()==e["sha256"];out.write(b)
 assert p.stat().st_size==m["size"] and hashlib.sha256(p.read_bytes()).hexdigest()==sha
 print("LION_SOURCE_VERIFIED",name,p.stat().st_size,sha)
