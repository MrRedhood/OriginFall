"""Reconstruct both exact original and current repaired rhino sources from
repository transport parts. Verify each part and total hash independently."""
import sys,hashlib,json
from pathlib import Path
src=Path(sys.argv[1]);dst=Path(__file__).resolve().parent/'source_original';dst.mkdir(exist_ok=True)
spec={
 'Rhinoceros_RIGGED.blend':(13532501,'0a45878593aa83b282b4347424ab5a52d279fa9ce913b54351228b8acd7f91ac',[
 ('Rhinoceros_RIGGED.blend.part01',3500000,'4cdc659bc677e1cecd2f9488cc544b82c9fca06d724d393a2445281c3a2be744'),
 ('Rhinoceros_RIGGED.blend.part02',3500000,'8bd2b7ae840a484346e55f613fe00291a8bbf227eb212d0de740236c736a5f1a'),
 ('Rhinoceros_RIGGED.blend.part03',3500000,'1102eebb573c5e9733ad7387111af2720d5ccb7b53f7ac9590924b7c702742ea'),
 ('Rhinoceros_RIGGED.blend.part04',3032501,'e951e6cef447cc8dea26926363d140dc497d27482f9c9c51c2e72b1e4d199005')]),
 'Rhinoceros_SKIN_REPAIRED.blend':(3885097,'53908e6f51689985a6fc540d5fd02631716ba44cb5d320eac659cf55a7de9142',[
 ('Rhinoceros_SKIN_REPAIRED.blend.part01',3400000,'55aa767df9b96dea8ed95e2e3a851672c3ebf2a7478b54f883b3da434865819b'),
 ('Rhinoceros_SKIN_REPAIRED.blend.part02',485097,'911b639a133696d1a27a4f42981d61431d1857730e263e47e39971151781a37d')])}
for name,(size,sha,parts) in spec.items():
 manifest=json.loads((src/(name+'.parts.json')).read_text());assert manifest['reconstruct_to']==name and manifest['size']==size and manifest['sha256']==sha
 assert [(row['path'],row['size'],row['sha256']) for row in manifest['parts']]==parts
 out=dst/name
 with out.open('wb') as f:
  for pf,ps,ph in parts:
   payload=(src/pf).read_bytes();assert len(payload)==ps and hashlib.sha256(payload).hexdigest()==ph;f.write(payload)
 assert out.stat().st_size==size and hashlib.sha256(out.read_bytes()).hexdigest()==sha
 print('SOURCE_VERIFIED',name,size,sha)
