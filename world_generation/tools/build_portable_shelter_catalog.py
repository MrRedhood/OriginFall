#!/usr/bin/env python3
"""Pin original nomadic residence envelopes; only compact runtime metadata."""
import argparse
import hashlib
import json
import pathlib
import subprocess

SOURCE = 'assets/qa/nomadic_seasonal_residences_135_manifest.json'
IDS = [f'BLD-{i:06d}' for i in range(1341, 1351)]

def main():
    p = argparse.ArgumentParser()
    p.add_argument('--repo', default=str(pathlib.Path(__file__).resolve().parents[2]))
    p.add_argument('--manifest')
    p.add_argument('--output', default=str(pathlib.Path(__file__).resolve().parents[1] / 'game/data/city_portable_shelters.json'))
    args = p.parse_args()
    raw = pathlib.Path(args.manifest).read_bytes() if args.manifest else subprocess.check_output(['git', '-C', args.repo, 'show', f'HEAD:{SOURCE}'])
    src = json.loads(raw)
    rows=[]
    for a in src['records']:
        rid=a['id']
        assert rid in IDS and 'Round fabric shelters, tension cords and vestibules' in a['geometry_signature']
        r=a['game_ready']['R0']; assert r['degenerate_triangles']==0
        mn=r['min_meters'];mx=r['max_meters']; size=[b-a for a,b in zip(mn,mx)]
        rows.append(dict(id=rid,name=a['name'],biome=a['name'].replace(' Nomadic Seasonal Residence',''), source_mesh_sha256=r['mesh_sha256'], r0_min_mm=[round(v*1000) for v in mn],r0_max_mm=[round(v*1000) for v in mx],width_m=round(size[0],3),height_m=round(size[1],3),depth_m=round(size[2],3),site_width_m=round(2*max(abs(mn[0]),abs(mx[0])),3),site_depth_m=round(2*max(abs(mn[2]),abs(mx[2])),3),source_triangles=[a['game_ready'][k]['triangles'] for k in ['R0','R1','R2']]))
    assert [r['id'] for r in rows]==IDS
    doc=dict(schema=1,policy='originfall.portable_shelters.v1',source=SOURCE,source_sha256=hashlib.sha256(raw).hexdigest(),records=rows)
    pathlib.Path(args.output).write_text(json.dumps(doc,sort_keys=True,separators=(',',':'))+'\n')

if __name__=='__main__': main()
