"""Pin official licensed CC0 source bytes for exact existing ID matches."""
import hashlib,json,urllib.request
from pathlib import Path,PurePosixPath
root=Path(__file__).resolve().parent;out=root/"sources";out.mkdir(exist_ok=True)
mapping=json.loads((root/"scan_catalog.json").read_text())
ua="OriginFall-AssetAuthoring/1.0 (https://github.com/MrRedhood/OriginFall; licensed offline game-art model selection)"
def fetch(url):
 for attempt in range(3):
  try:return urllib.request.urlopen(urllib.request.Request(url,headers={"User-Agent":ua}),timeout=60).read()
  except Exception:
   if attempt==2:raise
rows=[]
for parent,v in mapping.items():
 asset=v["source"];f=json.loads(fetch("https://api.polyhaven.com/files/"+asset))["gltf"]["1k"]["gltf"]
 records={asset+"_1k.gltf":f,**f.get("include",{})}
 for rel,q in records.items():
  rel=PurePosixPath(rel);assert not rel.is_absolute() and ".." not in rel.parts
  p=out/asset/rel;p.parent.mkdir(parents=True,exist_ok=True)
  data=p.read_bytes() if p.exists() else fetch(q["url"])
  assert len(data)==q["size"] and hashlib.md5(data).hexdigest()==q["md5"]
  p.write_bytes(data)
  rows.append({"id":parent,"asset_id":asset,"path":str(rel),"url":q["url"],"sha256":hashlib.sha256(data).hexdigest(),"md5":q["md5"],"bytes":len(data),"license":"CC0-1.0","credit_url":"https://polyhaven.com/a/"+asset})
  print(asset,rel,len(data),flush=True)
 (root/"prop_source_manifest.json").write_text(json.dumps({"source":"Poly Haven CC0: https://polyhaven.com/license","records":rows},indent=2)+"\n")
print("PROP_SOURCE_READY",len(rows))
