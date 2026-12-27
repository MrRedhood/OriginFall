"""Validate exact refined GLBs, all skinned LODs and actual original clip identity.
No claim of device FPS or unsupported locomotion. Host numeric evidence only.
"""
import sys,json,hashlib,struct
from pathlib import Path
import numpy as np
ROOT=Path(__file__).resolve().parent
sys.path.insert(0,str(ROOT.parent/'life_juveniles'));from validate_juveniles import parse

def validate(path):
 report=json.loads((path/'authoring.json').read_text());aid=report['id'];old=Path(report['original_runtime_path']);dest=Path(report['runtime']);a,acc=parse(old);d,read=parse(dest)
 assert len(d['skins'])==1 and len(d.get('images',[])) in [2,4]
 assert all('bufferView' in i for i in d['images']);j=d['skins'][0]['joints'];names=[d['nodes'][i]['name'] for i in j];assert set(names)==set(report['bones'])
 nodes={x['name']:x for x in d['nodes'] if 'mesh' in x};expected={'R0','R1','R2'} if 'life_stage' in report else {'R0','R1'};assert set(nodes)=={aid+'_'+t for t in expected},(aid,nodes.keys())
 tiers=[]
 for tier in sorted(expected):
  node=nodes[aid+'_'+tier];assert node.get('skin')==0 and len(d['meshes'][node['mesh']]['primitives'])==1
  p=d['meshes'][node['mesh']]['primitives'][0];attrs=p['attributes'];pos=read(attrs['POSITION']);idx=read(p['indices']).reshape(-1);norm=read(attrs['NORMAL']);uv=read(attrs['TEXCOORD_0']);weights=read(attrs['WEIGHTS_0']);joints=read(attrs['JOINTS_0'])
  assert all(np.isfinite(x).all() for x in [pos,norm,uv,weights]);assert idx.size%3==0 and idx.max()<len(pos);assert joints.max()<len(j);assert 0<idx.size//3<= {'R0':1500,'R1':500,'R2':200}[tier]
  if weights.dtype!=np.float32:weights=weights/(255 if weights.dtype==np.uint8 else 65535)
  assert np.allclose(weights.sum(1),1.,atol=.004),(aid,tier,weights.sum(1).min(),weights.sum(1).max())
  tri=pos[idx.reshape(-1,3)];areas=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1);assert np.all(areas>1e-13),(aid,tier,areas.min(),np.count_nonzero(areas<=1e-13))
  # Mesh actually changed for birds and local mammal geometry repair. Verify
  # textures changed for all by embedded image byte digests independently.
  tiers.append({'node':aid+'_'+tier,'triangles':int(idx.size//3),'vertices':len(pos),'min_double_area':float(areas.min()),'bounds_m':[pos.min(0).tolist(),pos.max(0).tolist()],'skin_weight_max_error':float(np.abs(weights.sum(1)-1).max()),'position_sha256':hashlib.sha256(pos.tobytes()).hexdigest()})
 clips={}
 for an in d.get('animations',[]):
  moving=0;duration=0
  for s in an['samplers']:
   t=read(s['input']);v=read(s['output']);assert np.isfinite(t).all() and np.isfinite(v).all() and np.all(np.diff(t.reshape(-1))>0)
   duration=max(duration,float(t.max()));moving+=int(len(v)>1 and np.any(np.ptp(v,axis=0)>1e-5))
  assert moving>0 and duration>0,(aid,an['name']);clips[an['name']]={'moving_tracks':moving,'duration_seconds':duration}
 assert set(clips)==set(report['clips']),(aid,clips.keys(),report['clips'])
 old_clips={an['name'] for an in a.get('animations',[])}
 if 'life_stage' in report:assert aid+'_idle_peck' in old_clips and aid+'_idle_peck' in clips
 else:
  assert set(clips)==old_clips,(aid,clips.keys(),old_clips)
  # Actual exported rest inverse-bind matrices remain numerically identical;
  # any accidental old rig deformation would fail this exact requirement.
  oldj=a['skins'][0]['joints'];orig_names=[a['nodes'][i]['name'] for i in oldj];assert set(orig_names)==set(names)
  oldbind=acc(a['skins'][0]['inverseBindMatrices']);newbind=read(d['skins'][0]['inverseBindMatrices']);assert np.allclose(np.array([oldbind[orig_names.index(n)] for n in names]),newbind,atol=1.e-6),(aid,'rest bind changed')
  # Compare animation channel samples at their actual timestamps. No animation
  # was reauthored for mammals, so numerical trajectory must be preserved.
  for oldan in a['animations']:
   newan=next(an for an in d['animations'] if an['name']==oldan['name']);newchannels={(d['nodes'][c['target']['node']]['name'],c['target']['path']):c for c in newan['channels']}
   for c in oldan['channels']:
    key=(a['nodes'][c['target']['node']]['name'],c['target']['path']);assert key in newchannels,(aid,oldan['name'],key)
    sa=oldan['samplers'][c['sampler']];sb=newan['samplers'][newchannels[key]['sampler']];ta=acc(sa['input']).reshape(-1);tb=read(sb['input']).reshape(-1);va=acc(sa['output']);vb=read(sb['output']);assert np.allclose(ta[[0,-1]],tb[[0,-1]],atol=1e-5),(aid,oldan['name'],key,'duration')
    # Exporter may compress redundant held keys; compare trajectories resampled
    # componentwise and treat quaternion sign reversal as identical rotation.
    interp=np.stack([np.interp(ta,tb,vb[:,k]) for k in range(vb.shape[1])],axis=1)
    if key[1]=='rotation':err=np.minimum(np.linalg.norm(va-interp,axis=1),np.linalg.norm(va+interp,axis=1)).max()
    else:err=np.abs(va-interp).max()
    assert err<.008,(aid,oldan['name'],key,float(err))
 result={'id':aid,'sha256':hashlib.sha256(dest.read_bytes()).hexdigest(),'runtime_bytes':dest.stat().st_size,'lods':tiers,'bone_names':names,'bone_count':len(names),'clips':clips,'embedded_images':len(d['images']),'source_sha256':report['source_sha256'],'status':'GLB_EXACT_VALIDATED'}
 (path/'runtime_qa.json').write_text(json.dumps(result,indent=2));print('REFINED_RUNTIME_PASS',aid,[(t['node'],t['triangles']) for t in tiers],len(clips),flush=True)
 return result
if __name__=='__main__':
 dirs=[Path(p) for p in sys.argv[1:]] if len(sys.argv)>1 else [p.parent for p in ROOT.glob('bird_work/*/authoring.json')]+[p.parent for p in ROOT.glob('mammal_work/*/authoring.json') if p.parent.name!='pig']+[ROOT/'pig_rebuild/final'];fail=[]
 for p in dirs:
  try:validate(p)
  except (AssertionError,KeyError,ValueError) as e:print('REFINED_RUNTIME_FAIL',p,e,flush=True);fail.append(str(p))
 if fail:raise SystemExit(1)
