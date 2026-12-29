"""Join the verified primary inventory to a sparse first-person upgrade overlay."""
import argparse, csv, json
from collections import Counter
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument("--repo",type=Path,required=True)
p.add_argument("--output",type=Path,required=True)
a=p.parse_args()
status=json.loads((a.repo/"first_person/facilities/upgrade_status.json").read_text())
inventory=json.loads((a.repo/status["canonical_primary_inventory"]).read_text())
prim=[r for r in inventory["entries"] if r["kind"]=="primary"]
ids={r["id"] for r in prim}
assert len(prim)==len(ids)==status["canonical_primary_count"]==4243
assert set(status["overrides"])<=ids,"unknown/duplicate IDs in overlay"
rows=[]
for r in prim:
 o=status["overrides"].get(r["id"],{})
 rows.append({"id":r["id"],"name":r["name"],"category":r["category"],"original_archive_status":r["status"],"first_person_status":o.get("status",status["status_default"]),"priority":o.get("priority",999),"variant":o.get("variant",""),"scope":o.get("scope","Original exterior/visual retained until reviewed"),"evidence":o.get("evidence","")})
rows.sort(key=lambda r:(r["priority"],r["category"],r["id"]))
a.output.parent.mkdir(parents=True,exist_ok=True)
with a.output.open("w",newline="") as f:
 w=csv.DictWriter(f,fieldnames=rows[0].keys());w.writeheader();w.writerows(rows)
print(json.dumps({"primary_ids":len(rows),"unique_ids":len(ids),"statuses":dict(Counter(r["first_person_status"] for r in rows))},sort_keys=True))
