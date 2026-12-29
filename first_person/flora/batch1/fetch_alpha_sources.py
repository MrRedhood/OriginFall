"""Rehydrate missing alpha PNGs from the same official CC0 model files."""
from pathlib import Path
import json,urllib.request,hashlib
r=Path(__file__).resolve().parent;m=json.loads((r/"prop_source_manifest.json").read_text())
catalog=json.loads((r/"scan_catalog.json").read_text())
for id,row in catalog.items():
 asset=row["source"]
 req=urllib.request.Request("https://api.polyhaven.com/files/"+asset,headers={"User-Agent":"OriginFall-AssetAuthoring/1.0"})
 files=json.load(urllib.request.urlopen(req,timeout=40))
 a=files["Alpha"]["1k"]["png"];rel="textures/"+asset+"_alpha_1k.png";p=r/"sources"/asset/rel;p.parent.mkdir(parents=True,exist_ok=True)
 data=p.read_bytes() if p.exists() else urllib.request.urlopen(urllib.request.Request(a["url"],headers={"User-Agent":"OriginFall-AssetAuthoring/1.0"}),timeout=60).read()
 assert len(data)==a["size"] and hashlib.md5(data).hexdigest()==a["md5"]
 p.write_bytes(data);m["records"].append({"id":id,"asset_id":asset,"path":rel,"url":a["url"],"sha256":hashlib.sha256(data).hexdigest(),"md5":a["md5"],"bytes":len(data),"license":"CC0-1.0","credit_url":"https://polyhaven.com/a/"+asset})
 print(asset,len(data),flush=True)
(r/"prop_source_manifest.json").write_text(json.dumps(m,indent=2)+"\n")
