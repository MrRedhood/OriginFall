#!/usr/bin/env python3
# Reconcile the exact historical CI artifact with independently measured geometry.
# Development evidence only; never certifies a newer APK or device VRAM.
import argparse, json, re, collections, pathlib, hashlib, zipfile
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('--artifact',type=pathlib.Path,required=True)
parser.add_argument('--geometry-report',type=pathlib.Path,required=True)
parser.add_argument('--out',type=pathlib.Path,required=True)
args=parser.parse_args()
expected='bf14498e849f8f4d474e505bb00087f0f9742e1ac60b81e244e4c0b28a062cbc'
if hashlib.sha256(args.artifact.read_bytes()).hexdigest()!=expected: raise ValueError('Historical CI artifact digest mismatch')
with zipfile.ZipFile(args.artifact) as artifact:
    def report(name):
        rows=[entry for entry in artifact.namelist() if pathlib.PurePosixPath(entry).name==name]
        if len(rows)!=1: raise ValueError('Missing or duplicated exact historical report '+name)
        return json.loads(artifact.read(rows[0]))
    s=report('stage-manifest.json')
    t=report('textures.json')
    a=report('etc2-actual-resources.json')
g=json.loads(args.geometry_report.read_text())
b={x['repo_path']:x for x in s['asset_packs'] if x.get('kind')=='building'}
r={x['repo_path']:x for x in s['texture_derivative_receipts']}
act={x['path']:x for x in a['textures']}
rows=[]
for p in g['packs']:
 x=b[p['path']];y=r[p['path']]; tex=[i for i in t['textures'] if i['pack']==x['target']]
 assert p['source_sha256']==x['canonical_sha256'] and p['active_geometry_sha256']==x['texture_input_sha256']==y['source_sha256']
 assert x['actual_sha256']==y['derivative_sha256']
 assert len(p['embedded_images'])==y['image_count']==sum(i['embedded_source_count'] for i in tex)
 old=sorted((i['width'],i['height']) for i in p['embedded_images']);assert old==sorted((i['old_width'],i['old_height']) for i in y['operations'])
 new=sorted((i['new_width'],i['new_height']) for i in y['operations']);assert new==sorted((i['width'],i['height']) for i in tex)
 for i in tex:
  z=act[i['archive_required_path']];assert z['compressed'] and z['ctex_bytes']==i['actual_etc2_ctex_bytes'] and z['width']==i['width'] and z['height']==i['height'] and z['mipmap_count']==max(z['width'],z['height']).bit_length()-1
 rows.append({'repo_path':p['path'],'target':x['target'],'source_sha256':x['canonical_sha256'],'geometry_sha256':x['texture_input_sha256'],'staged_sha256':x['actual_sha256'],'images':len(p['embedded_images']),'geometry_image_bytes':y['before_image_bytes'],'staged_image_bytes':y['after_image_bytes'],'actual_ctex_bytes':sum(i['actual_etc2_ctex_bytes'] for i in tex),'rgba8_mip_equivalent':sum(i['estimated_rgba8_with_mips'] for i in tex),'ops':dict(collections.Counter(i['action'] for i in y['operations'])),'textures':tex})
stagepaths=[i['target'] for i in s['asset_packs']+s['icon_atlases']]+[i['path'] for i in s['runtime_sources']]+[i['archive_required_path'] for i in t['textures']]
def bad(n):
 n=n.lower()
 return any(v in n.split('/') for v in ('blender','verification','tests','tools','qa','qa_soak','authoring','assets_archive')) or n.endswith(('.blend','.blend1','.py','.md','.log')) or bool(re.search(r'\.part[^/]*$|_contact\.(?:jpg|png|webp)$|(?:^|[/_-])master(?:$|[/_.-])',n))
assert not [i for i in stagepaths if bad(i)]
summary={'source_commit':s['source_commit'],'artifact':18288626247,'verified_artifact_sha256':'bf14498e849f8f4d474e505bb00087f0f9742e1ac60b81e244e4c0b28a062cbc','current_compared_buildings':151,'building_packs':len(rows),'building_images':sum(i['images'] for i in rows),'geometry_image_bytes':sum(i['geometry_image_bytes'] for i in rows),'staged_image_bytes':sum(i['staged_image_bytes'] for i in rows),'actual_building_ctex_bytes':sum(i['actual_ctex_bytes'] for i in rows),'rgba8_building_mip_equivalent':sum(i['rgba8_mip_equivalent'] for i in rows),'ops':dict(sum((collections.Counter(i['ops']) for i in rows),collections.Counter())),'actual_texture_count_all':a['actual_resources'],'stage_path_count':len(stagepaths),'forbidden_stage_target_paths':0,'texture_class_violations_all':t['textures_above_class_cap'],'physical_device_verified':False}
print(json.dumps(summary,indent=2));args.out.write_text(json.dumps({'summary':summary,'packs':rows},indent=2))
