"""Restore verified, immutable original elephant files from sparse checkout."""
import sys,hashlib,json,shutil
from pathlib import Path
src=Path(sys.argv[1]);dst=Path(__file__).resolve().parent/'source_original';dst.mkdir(exist_ok=True)
def check(p,size,sha):
 d=p.read_bytes();assert len(d)==size and hashlib.sha256(d).hexdigest()==sha,p;return d
p=src/'African_Elephant_MASTER.blend'
check(p,7331522,'21330ed1f61ea1e30e13810f6b7127931ebd2360565e4fdad5b5b21dbb6e8243');shutil.copy2(p,dst/p.name) if p.resolve()!=(dst/p.name).resolve() else None
p=src/'African_Elephant_SKIN_REPAIRED.blend.parts.json';m=json.loads(p.read_text())
assert m['reconstruct_to']=='African_Elephant_SKIN_REPAIRED.blend' and m['size']==3825017 and m['sha256']=='6b288efba3e261e2a984ce94a438694e49de213660f9be2cf01d23da0cd91313'
expected=[('African_Elephant_SKIN_REPAIRED.blend.part01',3400000,'889809d657e9f44e76b80fb6d3ecea8210b84677eead9621b0c858fc5f320b71'),('African_Elephant_SKIN_REPAIRED.blend.part02',425017,'06cd5d30d98fb61aab6164f08f4bb51d65b79857912b1de0c4f5d5b0d4d2b132')]
assert [(x['path'],x['size'],x['sha256']) for x in m['parts']]==expected
out=dst/m['reconstruct_to'];out.write_bytes(b''.join(check(src/n,s,h) for n,s,h in expected));check(out,m['size'],m['sha256'])
print('Verified original master + both repaired rig parts')
