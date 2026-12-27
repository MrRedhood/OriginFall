"""Stage only referenced verified existing runtime GLBs in this Godot subproject.
Run from any cwd, before editor import or Android export. No duplicate source blobs committed.
"""
from pathlib import Path
import json, shutil
project=Path(__file__).resolve().parents[1]
root=project.parent
target=project/'natural_assets';target.mkdir(exist_ok=True)
paths=sorted({r['path'] for r in json.loads((project/'data/natural_asset_bindings.json').read_text())})
names={}
for path in paths:
    name=Path(path).name
    if name in names and names[name]!=path:raise SystemExit('Conflicting staged filenames: '+name)
    names[name]=path
missing=[]
for path in paths:
    source=root/path
    if not source.is_file():missing.append(path);continue
    shutil.copy2(source,target/source.name)
if missing:raise SystemExit('Missing canonical asset packs: '+', '.join(missing))
print(f'Staged {len(paths)} source packs, no duplicate repo blobs.')
