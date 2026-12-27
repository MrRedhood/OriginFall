import json,shutil,sys,hashlib
from pathlib import Path
ROOT=Path(__file__).resolve().parent;D=ROOT/'godotqa';rows=[]
paths=[p for p in ROOT.glob('bird_work/*/runtime_qa.json')]+[p for p in ROOT.glob('mammal_work/*/runtime_qa.json') if p.parent.name!='pig']+[ROOT/'pig_rebuild/final/runtime_qa.json']
for p in sorted(paths):
 rec=json.loads(p.read_text());auth=json.loads((p.parent/'authoring.json').read_text());file=Path(auth['runtime']);assert rec['sha256']==hashlib.sha256(file.read_bytes()).hexdigest(),p
 rec['file']=file.name;shutil.copy2(file,D/'fauna'/file.name);rows.append(rec)
(D/'verify_spec.json').write_text(json.dumps(rows,indent=2));print('GODOT_STAGED',len(rows))
