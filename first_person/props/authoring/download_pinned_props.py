"""Download exact previously reviewed CC0 files, never substitute changed versions."""
import hashlib,json,urllib.request
from pathlib import Path,PurePosixPath
root=Path(__file__).resolve().parent
manifest=json.loads((root/"prop_source_manifest.json").read_text())
for r in manifest["records"]:
 rel=PurePosixPath(r["path"])
 assert not rel.is_absolute() and ".." not in rel.parts
 target=root/"sources"/r["asset_id"]/rel
 target.parent.mkdir(parents=True,exist_ok=True)
 req=urllib.request.Request(r["url"],headers={"User-Agent":"OriginFall-AssetAuthoring/1.0"})
 data=target.read_bytes() if target.exists() else urllib.request.urlopen(req,timeout=60).read()
 assert len(data)==r["bytes"] and hashlib.sha256(data).hexdigest()==r["sha256"]
 target.write_bytes(data)
print("Pinned prop sources verified",len(manifest["records"]))
