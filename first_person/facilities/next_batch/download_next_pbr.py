"""Select only the approved Poly Haven CC0 maps, verify service-provided MD5, pin exact SHA."""
import hashlib,json,urllib.request,pathlib
ROOT=pathlib.Path(__file__).resolve().parent
OUT=ROOT/"pbr_source";OUT.mkdir(exist_ok=True)
UA="OriginFall-AssetAuthoring/1.0 (https://github.com/MrRedhood/OriginFall; licensed offline game-art texture selection)"
assets=["thatch_roof_angled","farm_soil"]
def get(url):
 return urllib.request.urlopen(urllib.request.Request(url,headers={"User-Agent":UA}),timeout=40).read()
rows=json.loads((ROOT/"pbr_source_manifest.json").read_text())["records"]
for asset in assets:
 files=json.loads(get("https://api.polyhaven.com/files/"+asset))
 for role,k,ext in (("diffuse","Diffuse","jpg"),("normal","nor_gl","png"),("roughness","Rough","jpg")):
  q=files[k]["1k"][ext];p=OUT/(asset+"_"+role+"."+ext)
  data=p.read_bytes() if p.exists() else get(q["url"])
  assert hashlib.md5(data).hexdigest()==q["md5"] and len(data)==q["size"],(asset,role)
  p.write_bytes(data)
  rows.append({"asset_id":asset,"role":role,"file":p.name,"url":q["url"],"md5":q["md5"],"sha256":hashlib.sha256(data).hexdigest(),"bytes":len(data),"license":"CC0-1.0","credit_url":"https://polyhaven.com/a/"+asset})
  print(asset,role,len(data),flush=True)
(ROOT/"next_pbr_source_manifest.json").write_text(json.dumps({"source":"Poly Haven CC0 assets: https://polyhaven.com/license","records":rows},indent=2)+"\n")
print("PBR_SOURCE_READY",len(rows),sum(x["bytes"] for x in rows))
