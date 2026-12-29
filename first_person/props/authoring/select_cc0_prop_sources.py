"""Fetch just three matching photogrammetry props from official Poly Haven CC0 sources."""
from pathlib import Path,PurePosixPath
import hashlib,json,urllib.request
ROOT=Path(__file__).resolve().parent
out=ROOT/"sources";out.mkdir(exist_ok=True)
ua="OriginFall-AssetAuthoring/1.0 (https://github.com/MrRedhood/OriginFall; licensed offline game-art model selection)"
mapping={"PFS-000001":"food_apple_01","HUT-000039":"Barrel_02","LGT-000040":"Lantern_01"}
rows=[]
def fetch(url):
 return urllib.request.urlopen(urllib.request.Request(url,headers={"User-Agent":ua}),timeout=45).read()
for parent,asset in mapping.items():
 f=json.loads(fetch("https://api.polyhaven.com/files/"+asset))["gltf"]["1k"]["gltf"]
 records={asset+"_1k.gltf":f,**f.get("include",{})}
 for rel,q in records.items():
  rel=PurePosixPath(rel);assert not rel.is_absolute() and ".." not in rel.parts
  p=out/asset/rel;p.parent.mkdir(parents=True,exist_ok=True)
  data=p.read_bytes() if p.exists() else fetch(q["url"])
  assert len(data)==q["size"] and hashlib.md5(data).hexdigest()==q["md5"]
  p.write_bytes(data)
  rows.append({"id":parent,"asset_id":asset,"path":str(rel),"url":q["url"],"sha256":hashlib.sha256(data).hexdigest(),"md5":q["md5"],"bytes":len(data),"license":"CC0-1.0","credit_url":"https://polyhaven.com/a/"+asset})
  print(asset,rel,len(data),flush=True)
(ROOT/"prop_source_manifest.json").write_text(json.dumps({"source":"Poly Haven CC0: https://polyhaven.com/license","records":rows},indent=2)+"\n")
print("PROP_SOURCE_READY",len(rows))
