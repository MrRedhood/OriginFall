"""Rehydrate a small pinned CC0 source set with integrity checks (no runtime network)."""
from pathlib import Path
import urllib.request,hashlib,json
r=Path(__file__).resolve().parent;out=r/"pbr_source";out.mkdir(exist_ok=True)
manifest=json.loads((r/"selective_pbr_source_manifest.json").read_text())
ua="OriginFall-AssetAuthoring/1.0 (https://github.com/MrRedhood/OriginFall; licensed offline game-art texture selection)"
for row in manifest["records"]:
 assert row["license"]=="CC0-1.0" and row["url"].startswith("https://dl.polyhaven.org/file/ph-assets/Textures/")
 p=out/row["file"];assert p.name==row["file"]
 data=p.read_bytes() if p.exists() else urllib.request.urlopen(urllib.request.Request(row["url"],headers={"User-Agent":ua}),timeout=60).read()
 assert len(data)==row["bytes"] and hashlib.sha256(data).hexdigest()==row["sha256"] and hashlib.md5(data).hexdigest()==row["md5"]
 p.write_bytes(data)
print("PBR_PINNED_SOURCES",len(manifest["records"]))
