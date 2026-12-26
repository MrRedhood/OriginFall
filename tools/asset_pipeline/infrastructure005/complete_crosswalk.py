"""Generate exact complete INF visual review after five verified art batches."""
from pathlib import Path
import csv,collections,sys
files=[Path(x) for x in sys.argv[1:6]]
target=Path(sys.argv[6]);rows=[]
for f in files:
    with f.open(newline='') as stream:rows.extend(csv.DictReader(stream))
assert [x['profile_id'] for x in rows]==[f'INF-{n:06}' for n in range(1,129)]
for r in rows:
    if r['status']=='NEW_VISUAL_PENDING':r['status']='VERIFIED_PRIMARY'
counts=collections.Counter(r['status'] for r in rows)
assert counts=={'VERIFIED_PRIMARY':44,'SHARED_VISUAL':11,'EXISTING_HOST_OR_COMPOSITE':58,'HOST_TERRAIN_PENDING':10,'HOST_HIDDEN_PENDING':5}
with target.open('w',newline='') as f:
    w=csv.DictWriter(f,fieldnames=rows[0].keys());w.writeheader();w.writerows(rows)
print(counts)
