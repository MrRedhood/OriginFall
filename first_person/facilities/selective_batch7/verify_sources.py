from pathlib import Path
import hashlib,json,sys
root=Path(sys.argv[1]);spec=json.loads((Path(__file__).parent/'source_shapes.json').read_text());assert len(spec)==3
for r in spec:
 p=root/r['pack'];assert p.is_file() and hashlib.sha256(p.read_bytes()).hexdigest()==r['sha256'],r
print('All three exact source GLB packs verified')
