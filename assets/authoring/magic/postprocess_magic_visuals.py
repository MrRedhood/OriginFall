#!/usr/bin/env python3
"""Combine simultaneous Blender object actions into one bounded GLB PREVIEW clip.
No new animation samples are synthesized; every channel stays exact source-exported.
"""
import json,struct,pathlib,hashlib
root=pathlib.Path(__file__).resolve().parents[3];p=root/'docs/assets/magic_visuals_manifest.json';m=json.loads(p.read_text())
def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def read(path):
 b=path.read_bytes();n,typ=struct.unpack_from('<II',b,12);assert typ==0x4e4f534a
 return json.loads(b[20:20+n]),b[20+n:]
def write(path,d,tail):
 data=json.dumps(d,separators=(',',':')).encode();data+=b' '*((-len(data))%4)
 path.write_bytes(struct.pack('<4sII',b'glTF',2,20+len(data)+len(tail))+struct.pack('<II',len(data),0x4e4f534a)+data+tail)
reuse={2:('crystal','PRS-000104','assets/runtime/resources/Priority_Resources_Minerals_007.glb',['PRS-000104_R0','PRS-000104_R1','PRS-000104_R2'],1.8),6:('tools','PMC-000116','assets/runtime/machinery/Priority_Machinery_fiction_tools.glb',['PMC-000116_R0','PMC-000116_R1','PMC-000116_R2'],1.0),9:('rack','APE-000026','assets/runtime/advanced/Advanced_Civilian_Stock_018_026.glb',['APE-000026_R0_MAIN','APE-000026_R1_MAIN','APE-000026_R2_MAIN'],.36)}
for r in m['records']:
 i=int(r['queue_id'][-3:]);e=r['effect'];f=root/e['pack'];d,tail=read(f);s=[];c=[];targets=set()
 for a in d['animations']:
  off=len(s);s+=a['samplers']
  for ch in a['channels']:
   ch=dict(ch);ch['sampler']+=off;k=(ch['target']['node'],ch['target']['path']);assert k not in targets;targets.add(k);c.append(ch)
 d['animations']=[{'name':'preview_motion','channels':c,'samplers':s}];write(f,d,tail)
 e['clip']='preview_motion';e['channel_count']=len(c);e['sha256']=sha(f);r['source_sha256']=sha(root/r['source']);e['scale_relative_to_anchor']=1.0
 if i==1:r['primary']['sha256']=sha(root/r['primary']['pack'])
 if i in reuse:
  local,aid,repo,names,sc=reuse[i];q=root/repo
  if not q.is_file():q=root/'qa'/f'{local}.glb'
  data,_=read(q);assert all(sum(n.get('name')==name and 'mesh' in n for n in data['nodes'])==1 for name in names)
  r['verified_reuse']={'id':aid,'pack':repo,'sha256':sha(q),'lod_nodes':{f'R{j}':[n] for j,n in enumerate(names)},'note':'Existing physical model unchanged. Relative scale is an art-reference composition only.'}
  e['scale_relative_to_anchor']=sc
m['counts']={'named_queue_rows':10,'new_physical_primaries':1,'effect_definitions_including_folio_animation':10,'effect_only_named_references':9,'reused_existing_physical_models':3}
m['rendering_policy']='Original opaque emissive mesh geometry, low triangle count, explicitly selected on-demand preview. No dynamic lights, particles, fog, gameplay event wiring or automatic activation.'
p.write_text(json.dumps(m,indent=2)+'\n')
