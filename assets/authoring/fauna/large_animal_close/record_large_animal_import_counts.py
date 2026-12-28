#!/usr/bin/env python3
"""Record actual imported vertex count from the measured Godot output."""
from pathlib import Path
import sys,re,json
p=Path(sys.argv[1]);d=json.loads(p.read_text());log=Path(sys.argv[2]).read_text()
m={a:(int(v),int(t)) for a,v,t in re.findall(r'^LARGE_ANIMAL_IMPORT_VERTS ((?:PAN|FAU)-\d+) (\d+) (\d+)$',log,re.M)}
assert set(m)=={r['id'] for r in d['records']}
for r in d['records']:
 v,t=m[r['id']];assert 0<v<=6100 and t==r['triangles'];r['godot_imported_vertices']=v
p.write_text(json.dumps(d,indent=2)+'\n')
print('LARGE_ANIMAL_IMPORTED_COUNTS_VERIFIED',m)
