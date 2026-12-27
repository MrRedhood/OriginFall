#!/usr/bin/env python3
"""Offline developer artifact audit. Default reads actual private checkout bytes.
Snapshot mode validates the frozen registry, path SHAs and binding copies already
observed through GitHub; it does not reimport GLB bytes or imply runtime status.
"""
import argparse,collections,hashlib,json,pathlib,re,struct,sys
def load(p):
 def unique(pairs):
  result={}
  for k,v in pairs:
   if k in result:raise ValueError(f'duplicate JSON key: {k}')
   result[k]=v
  return result
 return json.loads(pathlib.Path(p).read_text(),object_pairs_hook=unique)
def gitsha(path):
 data=path.read_bytes()
 return hashlib.sha1(f'blob {len(data)}\0'.encode()+data).hexdigest()
def mesh_nodes(path):
 with path.open('rb') as f:
  magic,v,length=struct.unpack('<4sII',f.read(12))
  n,kind=struct.unpack('<II',f.read(8))
  if magic!=b'glTF' or v!=2 or length!=path.stat().st_size or kind!=0x4e4f534a or n>length-20:
   raise ValueError(f'invalid GLB header: {path}')
  glb=json.loads(f.read(n))
 return [node['name'] for node in glb['nodes'] if 'mesh' in node and 'name' in node]
def require(cond,msg):
 if not cond:raise ValueError(msg)
def verify(index_dir, register, binding_dir, repo=None, tree=None, staged_dir=None):
 index=load(index_dir/'index.json');pack_ev=load(index_dir/'pack_evidence.json')['packs']
 rows={};checked={};refs=collections.Counter()
 for line in register.read_text().splitlines():
  m=re.match(r'\| ✅ \| (.*?) \| (.*?) \| \[(.*?)\]\((.*?)\) \|',line)
  if m:
   i=m[1]; require(i not in checked,'duplicate checked ID '+i); checked[i]=(m[2],m[4])
 require(len(checked)==index['register_primary_count'],'register stale/count mismatch; rebuild audit after intake changes')
 require(gitsha(register)==index['register_git_blob_sha'],'fixed register snapshot blob changed')
 overlays=index.get('candidate_binding_overlay',{})
 require(set(overlays)<=set(index['binding_git_blob_sha']),'unknown candidate binding overlay')
 for path,base_sha in index['binding_git_blob_sha'].items():
  overlay=overlays.get(path)
  if overlay:
   require(overlay['base_git_blob_sha']==base_sha and overlay['base_commit']==index['snapshot_commit'],'candidate overlay provenance mismatch '+path)
   sha=overlay['candidate_git_blob_sha']
  else:sha=base_sha
  require(gitsha(binding_dir/pathlib.PurePosixPath(path).name)==sha,'expected active binding blob changed '+path)
  if repo is None:require(tree[path]['sha']==sha,'active binding validation tree blob changed '+path)
 checked={i:v for i,v in checked.items() if not i.startswith(('BLD-','PBL-'))}
 for file,num in index['shards'].items():
  records=load(index_dir/file)['records'];require(len(records)==num,'shard count mismatch '+file)
  for i,r in records.items():
   require(i not in rows,'duplicate cross-shard ID '+i)
   require(r['id']==i and i.lower().startswith(file.split('.')[0]+'-'),'wrong shard ID '+i)
   rows[i]=r
 require(set(rows)==set(checked),'register/index ID mismatch')
 require(len(rows)==index['nonbuilding_primary_count'],'wrong nonbuilding count')
 # Verify primary path and full observed mesh-node list against exact checkout or frozen tree evidence.
 actual={}
 for p,rec in pack_ev.items():
  if repo is not None:
   path=repo/p; require(path.is_file(),'pack not present '+p)
   require(gitsha(path)==rec['git_blob_sha'],'pack changed '+p)
   nodes=mesh_nodes(path)
   require(nodes==rec['observed_mesh_node_names'],'pack mesh nodes changed '+p)
  else:
   if rec['verification'] in ('local_frozen_art12_pending_main','local_frozen_candidate_pending_main'):
    path=staged_dir/p;require(path.is_file(),'staged pack missing '+p)
    require(gitsha(path)==rec['git_blob_sha'],'staged pack changed '+p)
    nodes=mesh_nodes(path);require(nodes==rec['observed_mesh_node_names'],'staged mesh nodes changed '+p)
   else:
    require(p in tree and tree[p]['sha']==rec['git_blob_sha'],'pack not in exact tree '+p)
    nodes=rec['observed_mesh_node_names']
  require(len(nodes)==len(set(nodes)),'duplicate observed mesh name in '+p)
  actual[p]=set(nodes)
 a=load(binding_dir/'animal_animation_bindings.json')['animals']
 natural_rows=load(binding_dir/'natural_asset_bindings.json')
 n={r['id']:r for r in natural_rows}
 require(len(n)==len(natural_rows),'duplicate natural binding')
 v=load(binding_dir/'vegetation_motion_bindings.json')
 g=load(binding_dir/'gather_bindings.json')['profiles']
 icons=load(binding_dir/'resource_icon_bindings.json')['assets']
 used=set()
 for i,r in rows.items():
  require(checked[i]==(r['name'],r['source_status']),'register row changed '+i)
  require(r['status'] in ('exact_visual_observed','pending_publish_exact_staged'),'unresolved '+i)
  p=r['pack'];require(p in actual,'unknown pack '+i)
  require('R0'in r['lod_nodes'],'R0 missing '+i)
  named=[]
  for tier,names in r['lod_nodes'].items():
   require(tier in ('R0','R1','R2') and names,'invalid LOD tier '+i)
   for name in names:
    require(name in actual[p] and re.fullmatch(re.escape(i)+'_'+tier+r'(?:_[A-Za-z0-9_]+)?',name),'bad LOD exact node '+name)
    named.append(name)
  require(len(set(named))==len(named),'duplicate node across tiers '+i)
  for name in r.get('additional_mesh_names',[]):
   require(name in actual[p] and name.startswith(i+'_') and name not in named,'bad extra mesh '+name)
   named.append(name)
  for name in named:
   require((p,name) not in used,'duplicate ownership '+p+' '+name); used.add((p,name))
  # Existing runtime references must match exactly, not become parallel authoritative mappings.
  active=r.get('authority_refs',{})
  for field,existing in [('animal_animation',a),('natural_visual',n),('vegetation_motion',v),('gather_profile',g),('stock_icon',icons)]:
   require((field in active)==(i in existing),'active binding coverage mismatch '+field+' '+i)
   if field in active:refs[field]+=1
  if i in a:
   b=a[i];require(b['repository_path']==p and b['mesh'] in actual[p] and all(x in actual[p] for x in b['lods']),'animal binding mismatch '+i)
  if i in n:require(n[i]['path']==p,'natural binding mismatch '+i)
  if i in v:require(pathlib.PurePosixPath(p).name==v[i]['pack'],'vegetation pack mismatch '+i)
  if i in icons:require(icons[i]['asset_id']==i,'stock icon binding mismatch '+i)
  source=r['source_status'];source_sha=r['source_status_git_blob'] or r.get('restored_source_status_git_blob')
  require(bool(source_sha),'missing source evidence '+i)
  if repo is not None:
   require((repo/source).is_file() and gitsha(repo/source)==source_sha,'status source changed/absent '+source)
   if 'verified_qa_source' in r:require(gitsha(repo/r['verified_qa_source'])==r['verified_qa_git_blob'],'QA source changed '+i)
  elif source not in tree:
   require((staged_dir/source).is_file() and gitsha(staged_dir/source)==source_sha,'staged status source missing '+source)
  else:require(tree[source]['sha']==source_sha,'source status path mismatch '+source)
  if repo is None and 'verified_qa_source' in r:
   qasource=r['verified_qa_source']
   if qasource in tree:require(tree[qasource]['sha']==r['verified_qa_git_blob'],'QA source path mismatch '+i)
   else:
    require(staged_dir is not None,'local candidate QA not provided '+i)
    qapath=staged_dir/qasource
    require(qapath.is_file() and gitsha(qapath)==r['verified_qa_git_blob'],'staged QA source mismatch '+i)
 require(not(index['unresolved'] or index['issues']),'audit declares unresolved rows')
 return {'verified_rows':len(rows),'packs':len(actual),'mesh_names_owned':len(used),'active_binding_refs':dict(refs),'statuses':dict(collections.Counter(r['status'] for r in rows.values())),'validation':'actual_checkout' if repo else 'fixed_snapshot_visual_paths_plus_explicit_local_candidate_binding_overlay_and_staged_status_repairs'}
def main():
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('--repo',default='.');p.add_argument('--snapshot-tree');p.add_argument('--snapshot-register');p.add_argument('--snapshot-bindings');p.add_argument('--staged-dir')
 args=p.parse_args();i=pathlib.Path(__file__).resolve().parent
 if args.snapshot_tree:
  t={r['path']:r for r in map(json.loads,open(args.snapshot_tree))}
  r=verify(i,pathlib.Path(args.snapshot_register),pathlib.Path(args.snapshot_bindings),tree=t,staged_dir=pathlib.Path(args.staged_dir))
 else:
  repo=pathlib.Path(args.repo).resolve(); b=repo/'world_generation/game/data'
  # natural/vegetation/gather live one level outside game/data; explicit adapter reads from source locations
  import tempfile
  with tempfile.TemporaryDirectory() as temp:
   b2=pathlib.Path(temp)
   for name in ('animal_animation_bindings.json','resource_icon_bindings.json'):
    (b2/name).write_bytes((b/name).read_bytes())
   for name in ('natural_asset_bindings.json','vegetation_motion_bindings.json','gather_bindings.json'):
    (b2/name).write_bytes((repo/'world_generation/data'/name).read_bytes())
   r=verify(i,repo/'completed assets.md',b2,repo=repo)
 print(json.dumps(r,indent=2))
if __name__=='__main__':main()
