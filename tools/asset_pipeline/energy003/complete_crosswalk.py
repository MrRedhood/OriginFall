"""Combine the three exact ENG visual audit CSVs after verified asset integration."""
import csv,collections,sys
from pathlib import Path
files=[Path(x) for x in sys.argv[1:4]]
target=Path(sys.argv[4])
rows=[]
for p in files:
    with p.open(newline='') as f: rows.extend(csv.DictReader(f))
assert [r['profile_id'] for r in rows]==[f'ENG-{n:06}' for n in range(1,184)]
for r in rows:
    if r['status']=='NEW_VISUAL_PENDING':r['status']='VERIFIED_PRIMARY'
counts=collections.Counter(r['status'] for r in rows)
assert counts=={'VERIFIED_PRIMARY':26,'SHARED_VISUAL':47,'EXISTING_HOST_OR_COMPOSITE':96,'HOST_HIDDEN_PENDING':14}
with target.open('w',newline='') as f:
    w=csv.DictWriter(f,fieldnames=rows[0].keys());w.writeheader();w.writerows(rows)
print(counts)
