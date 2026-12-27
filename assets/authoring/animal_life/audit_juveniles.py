"""Audit dedicated juvenile GLBs from the actual finalized worker asset manifests."""
from pathlib import Path
import hashlib,json,struct,shutil,argparse
p=argparse.ArgumentParser()
p.add_argument('--adult-audit',type=Path,required=True)
p.add_argument('--worker-manifest',type=Path,action='append',required=True)
p.add_argument('--asset-dir',type=Path,required=True)
p.add_argument('--output',type=Path,required=True)
a=p.parse_args();adult=json.loads(a.adult_audit.read_text());result={}
a.asset_dir.mkdir(parents=True,exist_ok=True)
for manifest_file in a.worker_manifest:
 data=json.loads(manifest_file.read_text());data=data.get('variants',[]) if isinstance(data,dict) else data
 if isinstance(data,dict):data=list(data.values())
 for record in data:
  aid=record.get('adult_id',record.get('adult_species_id'));i=record.get('variant_id',record.get('id'))
  assert aid in adult and i=='JUV-'+aid and i not in result
  repo=record['repository_path'];name=Path(repo).name
  possible=[Path(record['local_glb'])] if 'local_glb' in record else []
  possible.extend([manifest_file.parent/i/name,manifest_file.parent/'delivery'/repo])
  src=next((x for x in possible if x.is_file()),None)
  assert src,(i,possible)
  b=src.read_bytes();sha=hashlib.sha256(b).hexdigest();assert sha==record['sha256'],(i,sha,record['sha256'])
  n=struct.unpack_from('<I',b,12)[0];g=json.loads(b[20:20+n]);mesh=next(x for x in g['nodes'] if x.get('name')==i+'_R0')
  bones=[g['nodes'][j]['name'] for j in g['skins'][mesh['skin']]['joints']]
  clips=[x['name'] for x in g.get('animations',[])]
  lods=[x['name'] for x in g['nodes'] if x.get('name','').startswith(i+'_R') and 'mesh' in x]
  assert set(clips)==set(record['native_clips']) and len(set(bones))==len(bones) and set(bones)==set(record['bones']) and set(lods)==set(record['lods'])
  target=a.asset_dir/name
  if target.exists():assert hashlib.sha256(target.read_bytes()).hexdigest()==sha
  else:shutil.copyfile(src,target)
  mapping=record.get('clip_mapping',{})
  # Some worker manifests map by explicit semantic labels, never fabricate missing native clips.
  mapping={k:v for k,v in mapping.items() if isinstance(v,str) and v in clips}
  result[i]={'species_id':i,'adult_species_id':aid,'name':record.get('name',i),'path':'res://animal_assets/'+name,'repository_path':repo,'mesh':i+'_R0','lods':lods,'bones':bones,'native_clips':clips,'profile':'large','sha256':sha,'yaw_offset_radians':adult[aid]['yaw_offset_radians'],'clip_mapping':mapping,'source_source':'actual verified juvenile GLB and juvenile worker mapping; no adult mesh scaling'}
a.output.write_text(json.dumps(result,indent=2));print('JUVENILE_AUDIT_OK',len(result))
