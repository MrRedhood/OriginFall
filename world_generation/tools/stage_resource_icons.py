#!/usr/bin/env python3
"""Copy only exact verified recipe/resource icon atlases from repository assets."""
from pathlib import Path
import hashlib,json,shutil
project=Path(__file__).resolve().parents[1];root=project.parent
data=json.loads((project/"game/data/resource_icon_bindings.json").read_text())
assert data["schema"]==1
out=project/"game/resource_icons";out.mkdir(exist_ok=True)
for name,row in data["packs"].items():
    if Path(name).name!=name or not name.endswith(".png"):raise ValueError(name)
    source=(root/row["repository_path"]).resolve()
    if root.resolve() not in source.parents or not source.is_file() or hashlib.sha256(source.read_bytes()).hexdigest()!=row["sha256"]:
        raise ValueError("Missing or mismatched icon "+name)
    shutil.copy2(source,out/name)
print("Staged exact "+str(len(data["packs"]))+" verified icon atlases")
