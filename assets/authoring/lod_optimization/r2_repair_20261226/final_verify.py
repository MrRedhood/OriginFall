import json,struct,hashlib,subprocess,shutil,copy
from pathlib import Path
import numpy as np
root=Path(__file__).resolve().parent; dest=root/'payload'
def glb(p):
 b=p.read_bytes();assert b[:4]==b'glTF'
 n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);return j,b[28+n:]
def prim(j):return {n['name']:j['meshes'][n['mesh']]['primitives'][0] for n in j['nodes'] if 'mesh'in n}
def data(j,b,i):
 a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];o=v.get('byteOffset',0);assert not a.get('byteOffset',0) and not v.get('byteStride');return b[o:o+v['byteLength']]
def streams(j,b,p):return {k:data(j,b,i) for k,i in dict(p['attributes'],indices=p['indices']).items()}
def metrics(j,b,p):
 s=streams(j,b,p);a=j['accessors'][p['indices']];ix=np.frombuffer(s['indices'],dtype={5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']]);pos=np.frombuffer(s['POSITION'],dtype='<f4').reshape(-1,3);assert ix.max()<len(pos) and len(ix)%3==0
 assert all(np.isfinite(np.frombuffer(s[k],dtype='<f4')).all() for k in ('POSITION','NORMAL','TEXCOORD_0'))
 t=pos[ix.reshape(-1,3)];deg=int((np.linalg.norm(np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]),axis=1)<=1e-10).sum());assert not deg
 return dict(triangles=len(ix)//3,vertices=len(pos),materials=1,min_meters=pos.min(0).tolist(),max_meters=pos.max(0).tolist(),degenerate_triangles=deg,mesh_sha256=hashlib.sha256(s['POSITION']+s['indices']).hexdigest())
def git(p):return subprocess.check_output(['git','hash-object',str(p)],text=True).strip()
def put(p,cat,name=None):
 q=dest/cat/(name or p.name);q.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(p,q);return q
rows=[];report=[]
for p in [root/'well']+sorted(root.glob('pack*')):
 pack='004' if p.name=='well' else p.name[-3:]; c=p/('candidate7' if pack=='004' else 'candidate1')
 og=next(p.glob('*.glb')); cg=c/og.name; ob=next(p.glob('*.blend'));cb=c/ob.name; om=next(p.glob('*manifest.json'));m=json.loads(om.read_text())
 vis=json.loads((c/'visual_metrics.json').read_text());targets={v['mesh']:v for v in vis};assert all(v['visual_threshold_pass'] for v in vis)
 j,b=glb(og);k,d=glb(cg);jp=prim(j);kp=prim(k);assert jp==kp
 assert all(j[x]==k[x] for x in j if x not in ('accessors','bufferViews'))
 for im in j['images']:
  v=j['bufferViews'][im['bufferView']];o=v.get('byteOffset',0);n=v['byteLength'];assert b[o:o+n]==d[o:o+n]
 assert all(streams(j,b,jp[n])==streams(k,d,kp[n]) for n in jp if n not in targets)
 bf=json.loads((c/'source_before.json').read_text());f=c/'source_after2.json';af=json.loads((f if f.exists() else c/'source_after.json').read_text())
 assert bf['packed_images']==af['packed_images'] and set(bf['objects'])==set(af['objects'])
 assert all(all(af['objects'][n][x]==v for x,v in item.items() if x!='vertices') for n,item in bf['objects'].items() if n not in targets)
 god=json.loads(next(l.split('GODOT IMPORT: ',1)[1] for l in (c/'godot.log').read_text().splitlines() if 'GODOT IMPORT: ' in l))
 assert len(god)==len(kp)==(50 if pack=='004' else 60)
 ms={n:metrics(k,d,q) for n,q in kp.items()};assert len(set(x['mesh_sha256'] for x in ms.values()))==len(ms)
 assert {n:x['triangles'] for n,x in ms.items()}==god
 old=copy.deepcopy(m);history=[]
 sheet=f'distance_lod_repair_{pack}_20261226_comparison.jpg'
 for r in m['records']:
  n=r['id']+'_R2'
  if n not in targets:continue
  before=metrics(j,b,jp[n]);after=ms[n];assert before['triangles']==r['game_ready']['R2']['triangles'] and before['triangles']>250>=after['triangles']
  assert af['objects'][n]['triangles']==after['triangles']
  r['game_ready']['R2'].update(after);r['lods']['R2'].update(triangles=af['objects'][n]['triangles'],vertices=af['objects'][n]['vertices'])
  rec=dict(asset_id=r['id'],source=n,optimized=n,source_triangles=before['triangles'],triangles=after['triangles'],target=250,glb_triangles=after['triangles'],godot_triangles=god[n],degenerate=0,mesh_sha256=after['mesh_sha256'],material_count=1,vertex_count=after['vertices'],views=targets[n]['views'],rendered_after='Blender round-trip imported actual GLB',exporter_omitted_triangles=0,**{'pass':True})
  history.append(rec);rows.append([pack,r['id'],before['triangles'],after['triangles'],min(v['silhouette_iou'] for v in rec['views']),max(v['mean_rgb_error'] for v in rec['views'])])
 m.setdefault('distance_lod_validation',[]).extend(history);m['asset_validation']['distance_lod_budget_repair_20261226']={'base_commit':'2f72b225598171e22c424a787772ba19c23e059f','original_blobs':{x.name:git(x) for x in (og,ob,om)},'repaired_count':len(targets),'untouched_glb_mesh_streams_exact':len(kp)-len(targets),'untouched_blender_mesh_fingerprints_exact':len(bf['objects'])-len(targets),'packed_blender_images_and_glb_atlas_exact':True,'actual_godot_import':'Godot 4.8 GL Compatibility; all named mesh triangle counts exact','visual_proof':sheet,'android_fps':'not measured','prior_validation_history_preserved':True}
 if pack=='004':m['asset_validation']['distance_lod_budget_repair_20261226']['resolved_previous_remaining_note']='BLD-000033 R2 now 244 triangles; prior historical rejection recorded unchanged.'
 put(cb,'assets/blender/buildings');put(cg,'assets/runtime/buildings');put(c/'qa_contact.jpg','assets/qa',sheet)
 q=dest/'assets/qa'/om.name;q.write_text(json.dumps(m,indent=2,ensure_ascii=False)+'\n')
 for x,y in [(og,cg),(ob,cb),(om,q)]:report.append([str(x.name),git(x),git(y)])
 print(pack,len(kp),len(targets),'PASS')
for p in [root/'well/repair_well.py',root/'well/patch_glb.py',root/'well/compare_glb.py',root/'selective_r2.py',root/'compare_metrics.py',root/'source_fingerprint.py',root/'final_verify.py']:
 put(p,'assets/authoring/lod_optimization/r2_repair_20261226')
(root/'MERGE.md').write_text('# Controlled R2 repair, asset-only payload\n\nBase 2f72b225598171e22c424a787772ba19c23e059f. No new primary assets. Copy payload paths only, preserving unrelated original registry entries. Source MASTER, other R0/R1/R2/states and atlas streams independently verified exact; all 410 names imported in actual Godot 4.8 GL Compatibility; no physical Android FPS claim. All 16 repaired R2s meet <=250 triangles.\n\n|Pack|Asset|Before|After|Min IoU|Max RGB error|\n|---|---|---:|---:|---:|---:|\n'+''.join('|'+ '|'.join(map(str,r))+'|\n' for r in rows)+'\nExact original and replacement Git blobs:\n\n|File|Original|Replacement|\n|---|---|---|\n'+''.join('|'+ '|'.join(r)+'|\n' for r in report))
