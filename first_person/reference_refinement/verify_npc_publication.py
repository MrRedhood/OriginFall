from pathlib import Path
import json,sys,hashlib
r=Path(sys.argv[1]);sha=sys.argv[2];roster=json.loads(Path(__file__).with_name("npc_reference_roster.json").read_text())
assert len(roster)==52 and len({p["identity"] for p in roster})==42
records={}
for i in range(4):
 root=r/f"npc-checked-{i}"
 ids={p["id"] for p in roster[i*13:(i+1)*13]}
 assert (root/"qa/source_commit.txt").read_text().strip()==sha
 assert {p.stem for p in (root/"masters").glob("*.blend")}==ids
 assert len(list((root/"renders").glob("*.png")))==26
 for id in ids:
  data=json.loads((root/"masters"/f"{id}.json").read_text());assert data["id"]==id and data["bones"]==53
  records[id]=data
 qa=json.loads((root/"qa/runtime_binary_qa.json").read_text())
 assert len(qa)==39 and {x["file"] for x in qa}=={f"{id}_{t}.glb" for id in ids for t in ("R0","R1","R2")}
 for x in qa:
  assert not x["failures"] and hashlib.sha256((root/"runtime"/x["file"]).read_bytes()).hexdigest()==x["sha256"]
 assert "files=39" in (root/"qa/godot_qa.log").read_text() and "failures=0" in (root/"qa/godot_qa.log").read_text()
for i in range(1,11):
 a=records[f"OFST-NPC-M{i:02}-CASUAL"];b=records[f"OFST-NPC-M{i:02}-WORK"]
 assert a["identity"]==b["identity"] and a["source_preset"]==b["source_preset"] and a["rig_signature"]==b["rig_signature"]
 assert a["face_signature"]==b["face_signature"],f"mismatched facial geometry: {a['identity']}"
assert len({x["face_signature"] for x in records.values()})==42
print("52 distinct outfit masters, 156 checked GLBs, 42 unique facial identities, ten matching male wardrobe pairs")
