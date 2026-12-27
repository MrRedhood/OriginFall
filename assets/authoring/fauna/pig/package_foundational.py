import sys,json,hashlib,shutil
from pathlib import Path
from PIL import Image,ImageDraw
base=Path(__file__).resolve().parent
for a in json.loads((base/'foundational_rows.json').read_text()):
 k,t,i=a['key'],a['title'],a['id']
 if k not in sys.argv[1:]: continue
 root=base/k;r=root/'rigged';p=r/'preview';out=root/'package'
 dirs=['assets/blender/fauna','assets/runtime/fauna','assets/runtime/map_icons','assets/qa',f'assets/authoring/fauna/{k}']
 for d in dirs:(out/d).mkdir(parents=True,exist_ok=True)
 def sha(b):return hashlib.sha256(b).hexdigest()
 def dump(p,v):p.write_text(json.dumps(v,indent=2)+'\n')
 b=(r/f'{t}_rigged.blend').read_bytes(); parts=[];sd=out/dirs[0]
 for n,off in enumerate(range(0,len(b),3500000),1):
  name=f'{t}_RIGGED.blend.part{n:02}';v=b[off:off+3500000];(sd/name).write_bytes(v);parts.append(dict(path=name,size=len(v),sha256=sha(v)))
 assert sha(b''.join((sd/q['path']).read_bytes() for q in parts))==sha(b)
 idx=dict(reconstruct_to=f'{t}_RIGGED.blend',parts=parts,size=len(b),sha256=sha(b))
 dump(sd/f'{t}_RIGGED.blend.parts.json',idx)
 for pattern in ('sculpt*.py','tighten*.py','coat*.py','bake*.py','rig*.py','validate*.py','check_*.gd','reopen*.py','join_blender_source.py'):
  for f in root.glob(pattern):shutil.copyfile(f,out/dirs[4]/f.name)
 for f in ('render_foundational.py','check_foundational_poses.py','run_foundational_qa.sh','package_foundational.py','foundational_rows.json'):
  shutil.copyfile(base/f,out/dirs[4]/f)
 for tier in ('mobile','HQ'):shutil.copyfile(r/f'{t}_{tier}.glb',out/dirs[1]/f'{t}_{tier}.glb')
 im=Image.open(p/'map.png').convert('RGBA');assert im.getchannel('A').getextrema()[0]==0 and im.getchannel('A').getextrema()[1]>0
 shutil.copyfile(p/'map.png',out/dirs[2]/f'{t}_map.png')
 def sheet(labels,path,cols,w,h):
  im=Image.new('RGB',(cols*w,((len(labels)+cols-1)//cols)*(h+20)),(78,83,81));d=ImageDraw.Draw(im)
  for j,l in enumerate(labels):
   q=Image.open(p/(l+'.png')).convert('RGBA');q.thumbnail((w,h));x=j%cols*w;y=j//cols*(h+20);im.paste(q,(x+(w-q.width)//2,y+(h-q.height)//2),q);d.text((x+4,y+h+2),l,fill='white')
  im.save(path,quality=90)
 qa=out/dirs[3];sheet(['MASTER','HQ','R0','R1'],qa/f'{k}_contact.jpg',2,380,315);sheet(['walk','alert','drink'],qa/f'{k}_poses.jpg',3,300,240)
 reopen=json.loads((r/'reopen.json').read_text());samples=json.loads((root/'deform-final.json').read_text())
 assert reopen['actions']==15 and reopen['packed_images']==8 and len(samples)==45 and sum(x['over_2x'] for x in samples)==0
 m={**a,'source':idx,'source_reopen':reopen,'mobile':json.loads((r/'mobile_validation.json').read_text()),'HQ':json.loads((r/'HQ_validation.json').read_text()),'godot_mobile':(root/'godot_mobile.log').read_text().split('FAUNA_IMPORT_OK ')[-1].strip(),'godot_HQ':(root/'godot_HQ.log').read_text().split('FAUNA_IMPORT_OK ')[-1].strip(),'pose_bounds':json.loads((p/'pose_bounds.json').read_text()),'deformation':dict(sample_count=45,cutoff_m=a['cutoff'],over_2x=0,max_ratio=max(x['max'] for x in samples),samples=samples),'runtime_sha256':{tier:sha((r/f'{t}_{tier}.glb').read_bytes()) for tier in ('mobile','HQ')},'visual_review':'Original separate exterior anatomy with sculpted source, detailed baked skin and city-scale optimised mesh; stylised realism, not photorealistic close-up. Some extreme close R0 bake imperfections remain. R1 distant silhouettes. Physical Android FPS not measured.'}
 dump(qa/f'{k}_manifest.json',m);dump(qa/f'{k}_queue_mapping.json',a)
 files={str(f.relative_to(out)):str(f.relative_to(out)) for f in out.rglob('*') if f.is_file()}
 payload=dict(source_directory=str(out),files=files,count=1,primaries=[dict(id=i,name=a['name'],row=a['row'])],reuse=[],qa=f"Original sculpt and packed source, {reopen['bones']} bones, 15 real animated clips; actual Blender reopen, no degenerate runtime mesh, Godot mobile/HQ verified; 45 sampled poses 0 edges >2x above {a['cutoff']}m, max {m['deformation']['max_ratio']:.6f}.")
 dump(root/'payload.json',payload)
 print(k,len(files),sum(f.stat().st_size for f in out.rglob('*') if f.is_file()),m['runtime_sha256'],payload['qa'])
