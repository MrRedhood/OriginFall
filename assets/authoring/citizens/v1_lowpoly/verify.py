#!/usr/bin/env python3
"""Strict independent binary audit of the checked V1 citizen derivatives.
Standard library only; CI must execute this against original and V1 packs.
"""
from __future__ import annotations
import argparse,collections,hashlib,json,math,struct
from pathlib import Path
from statistics import mean

LIMIT={'R0':2200,'R1':650,'R2':150}
WIDTH={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
FMT={5120:'b',5121:'B',5122:'h',5123:'H',5125:'I',5126:'f'}
def digest(b):return hashlib.sha256(b).hexdigest()
class GLB:
    def __init__(self,p):
        self.path=p;self.raw=p.read_bytes()
        assert struct.unpack_from('<4sII',self.raw)==(b'glTF',2,len(self.raw))
        n,t=struct.unpack_from('<II',self.raw,12);assert t==0x4e4f534a
        self.d=json.loads(self.raw[20:20+n]);size,t=struct.unpack_from('<II',self.raw,20+n)
        assert t==0x004e4942 and len(self.raw)==28+n+size
        self.b=self.raw[28+n:];assert len(self.d['buffers'])==1 and self.d['buffers'][0]['byteLength']<=len(self.b)
        assert not self.d.get('extensionsUsed')
    def view(self,i):
        v=self.d['bufferViews'][i];off=v.get('byteOffset',0)
        assert v['buffer']==0 and off>=0 and v['byteLength']>=0 and off+v['byteLength']<=len(self.b)
        return self.b[off:off+v['byteLength']]
    def data(self,i):
        a=self.d['accessors'][i];v=self.d['bufferViews'][a['bufferView']]
        dt=FMT[a['componentType']];w=WIDTH[a['type']]
        fmt=struct.Struct('<'+dt*w);step=v.get('byteStride',fmt.size);off=a.get('byteOffset',0)
        assert not a.get('sparse') and not a.get('normalized') and a['count']>0 and step>=fmt.size
        arr=self.view(a['bufferView'])
        assert off+(a['count']-1)*step+fmt.size<=len(arr)
        return [fmt.unpack_from(arr,off+i*step) for i in range(a['count'])]
    def node_mesh(self,name):
        ns=[n for n in self.d['nodes'] if n.get('name')==name]
        assert len(ns)==1 and 'mesh' in ns[0] and ns[0]['skin']==0
        return self.d['meshes'][ns[0]['mesh']]
    def clips(self):
        # Resolve numeric accessor indices to exact tuples; compare source
        # and output matrices/channel values without relying on new offsets.
        return [(a['name'],a['channels'],[(s.get('interpolation','LINEAR'),self.data(s['input']),self.data(s['output'])) for s in a['samplers']]) for a in self.d['animations']]
    def skin(self):
        s=self.d['skins'][0]
        return {k:v for k,v in s.items() if k!='inverseBindMatrices'},self.data(s['inverseBindMatrices'])

def check_mesh(glb,name,limit,n_bones):
    positions=[];tris=0;verts=0;lowest_area=math.inf;max_error=0.;mats=set();all_verts=[]
    for p in glb.node_mesh(name)['primitives']:
        assert p.get('mode',4)==4 and set(p['attributes'])=={'POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0'}
        attrs={k:glb.data(i) for k,i in p['attributes'].items()}
        n=len(attrs['POSITION']);assert n>0 and all(len(x)==n for x in attrs.values())
        verts+=n;positions.extend(attrs['POSITION']);mats.add(p['material'])
        for values in attrs.values():assert all(math.isfinite(v) for row in values for v in row)
        for j,w in zip(attrs['JOINTS_0'],attrs['WEIGHTS_0']):
            assert len(j)==len(w)==4 and all(0<=x<n_bones for x in j)
            assert all(0<=x<=1.000001 for x in w) and any(x>0 for x in w)
            err=abs(sum(w)-1);max_error=max(max_error,err);assert err<2e-5,(glb.path,name,err)
        for normal in attrs['NORMAL']:
            assert .8<sum(v*v for v in normal)<1.2,(glb.path,name,normal)
        ix=[i[0] for i in glb.data(p['indices'])];assert len(ix)%3==0 and all(0<=i<n for i in ix)
        tris+=len(ix)//3
        for i in range(0,len(ix),3):
            a,b,c=[attrs['POSITION'][ix[i+j]] for j in range(3)]
            ab=[b[j]-a[j] for j in range(3)];ac=[c[j]-a[j] for j in range(3)]
            cross=(ab[1]*ac[2]-ab[2]*ac[1],ab[2]*ac[0]-ab[0]*ac[2],ab[0]*ac[1]-ab[1]*ac[0])
            area=.5*math.sqrt(sum(x*x for x in cross));lowest_area=min(lowest_area,area)
            assert area>5e-13,(glb.path,name,area)
        all_verts.extend(zip(attrs['POSITION'],attrs['JOINTS_0'],attrs['WEIGHTS_0']))
    assert 0<tris<=limit,(name,tris,limit)
    aabb=[[min(p[i] for p in positions) for i in range(3)],[max(p[i] for p in positions) for i in range(3)]]
    return {'triangles':tris,'vertices':verts,'bounds':aabb,'min_triangle_area_m2':lowest_area,'max_skin_weight_sum_error':max_error,'materials':sorted(mats)},positions

def primitive_signature(glb,name):
    return [({k:glb.data(i) for k,i in p['attributes'].items()},glb.data(p['indices']),p['material']) for p in glb.node_mesh(name)['primitives']]

def aabb_delta(start,end):
    return max(abs(start[i][j]-end[i][j]) for i in range(2) for j in range(3))

def main():
    ap=argparse.ArgumentParser();ap.add_argument('--repo-root',type=Path,required=True);ap.add_argument('--geometry-root',type=Path,help='Generated output root; defaults to repo');ap.add_argument('--check-expected',action='store_true');ap.add_argument('--out',type=Path);args=ap.parse_args();root=args.repo_root.resolve();geo=(args.geometry_root or root).resolve()
    metadata_paths=['world_generation/game/data/citizen_visual_registry_v1.json','docs/assets/citizen_v1_lod_report.json','world_generation/game/data/v1_citizen_geometry_overlay.json']
    if args.check_expected:
        for rel in metadata_paths:assert (root/rel).read_bytes()==(geo/rel).read_bytes(),f'Generated metadata differs: {rel}'
    src=json.loads((root/'world_generation/game/data/citizen_visual_registry.json').read_text());orig={a['id']:a for a in src['archetypes'] if a['species_id']=='SPC-000001'}
    v1=json.loads((geo/'world_generation/game/data/citizen_visual_registry_v1.json').read_text());rows=v1['archetypes']
    build=json.loads((geo/'docs/assets/citizen_v1_lod_report.json').read_text());buildrows={r['id']:r for r in build['records']}
    overlay=json.loads((geo/'world_generation/game/data/v1_citizen_geometry_overlay.json').read_text())
    assert overlay['schema']==1 and overlay['kind']=='citizen_v1_geometry' and len(overlay['packs'])==26
    overlays={r['id']:r for r in overlay['packs']}
    assert len(orig)==len(rows)==len(buildrows)==len(overlays)==26 and {r['id'] for r in rows}==set(orig)==set(buildrows)
    assert v1['founder_bindings']==src['founder_bindings']
    groups=collections.Counter((r['stage'],r['sex']) for r in rows);assert len(groups)==12 and min(groups.values())>=2
    checks=0;report=[];geometry_digests=set()
    for row in rows:
        id=row['id'];old=orig[id];receipt=buildrows[id]
        for k in ('species_id','stage','sex','variant','height_m','rig_family','bones','cloth_materials'):
            assert old[k]==row[k],(id,k)
        assert set(row['lods'])==set(LIMIT)
        a=GLB(root/old['lods']['R0']['repo_path']);b=GLB(geo/row['lods']['R0']['repo_path'])
        assert digest(a.raw)==old['lods']['R0']['sha256']==receipt['source_hash']
        assert digest(b.raw)==receipt['v1_hash']
        assert len(a.raw)==receipt['source_bytes'] and len(b.raw)==receipt['v1_bytes'] and len(b.raw)<len(a.raw)
        o=overlays[id]
        assert o['repository_path']==old['lods']['R0']['repo_path'] and o['derivative_path']==row['lods']['R0']['repo_path']
        assert o['source_sha256']==digest(a.raw) and o['derivative_sha256']==digest(b.raw) and o['bytes']==len(b.raw) and o['triangles']==receipt['after']
        assert b.clips()==a.clips(),'animations changed'
        assert b.skin()==a.skin(),'skin inverse bind/joints changed'
        assert b.d['materials']==a.d['materials'] and b.d['textures']==a.d['textures'] and b.d['samplers']==a.d['samplers']
        assert [({k:v for k,v in im.items() if k!='bufferView'},a.view(im['bufferView'])) for im in a.d['images']]==[({k:v for k,v in im.items() if k!='bufferView'},b.view(im['bufferView'])) for im in b.d['images']]
        assert len(b.d['nodes'])==len(a.d['nodes'])+1
        for before,after in zip(a.d['nodes'],b.d['nodes']):
            k1={k:v for k,v in before.items() if k!='children'}; k2={k:v for k,v in after.items() if k!='children'}
            assert k1==k2,'existing node or bone transform changed'
            extra=[i for i in after.get('children',[]) if i not in before.get('children',[])]
            assert not extra or extra==[len(a.d['nodes'])],'bad new node parenting'
            assert [i for i in after.get('children',[]) if i<len(a.d['nodes'])]==before.get('children',[])
        n_bones=len(b.d['skins'][0]['joints']);assert n_bones==len(row['bones'])
        rec={'id':id,'stage':row['stage'],'sex':row['sex'],'source_bytes':len(a.raw),'v1_bytes':len(b.raw),'tiers':{}}
        for tier,lim in LIMIT.items():
            lod=row['lods'][tier]
            assert lod['repo_path']==receipt['v1_path'] and lod['bytes']==len(b.raw) and lod['sha256']==digest(b.raw)
            assert lod['visible_mesh']==id+'__'+tier and lod['node']==id
            assert lod['animations']==(old['lods'][tier]['animations'] if tier!='R2' else [])
            result,positions=check_mesh(b,lod['visible_mesh'],lim,n_bones)
            assert result['triangles']==lod['triangles']==receipt['after'][tier]
            base_tier='R1' if tier=='R2' else tier
            oldresult,_=check_mesh(a,old['lods'][base_tier]['visible_mesh'],10000,n_bones)
            result['source_triangles']=oldresult['triangles'];result['max_aabb_drift_m']=aabb_delta(oldresult['bounds'],result['bounds'])
            # Render-space silhouette extrema protection. R2 may lose small
            # extremities but must retain a recognizable body envelope.
            height=max(oldresult['bounds'][1][1]-oldresult['bounds'][0][1],.1)
            assert result['max_aabb_drift_m']<max(.075,height*(.09 if tier=='R2' else .045)),(id,tier,result)
            if tier=='R0':
                signature=digest(b''.join(struct.pack('<fff',*p) for p in positions))
                assert signature==row['r0_position_sha256']
                assert signature not in geometry_digests;geometry_digests.add(signature)
            if tier=='R1':
                before=primitive_signature(a,old['lods'][tier]['visible_mesh']);after=primitive_signature(b,lod['visible_mesh'])
                assert len(before)==len(after)
                for (ba,bi,bm),(aa,ai,am) in zip(before,after):
                    assert (bi,bm)==(ai,am),'R1 geometry topology or material changed'
                    for attr in ['TEXCOORD_0','JOINTS_0','WEIGHTS_0']:assert ba[attr]==aa[attr],(id,attr)
                    if not receipt['style_vertices_morphed']['R1']:assert ba==aa,'Unstyled R1 changed'
                if row['sex']=='female' and row['stage']!='infant':
                    assert receipt['style_vertices_morphed']['R1']>0 and before!=after,'Missing intended age-appropriate tunic/hair distinction'
            rec['tiers'][tier]=result;checks+=1
        report.append(rec)
    totals={'source_bytes':sum(r['source_bytes'] for r in report),'v1_bytes':sum(r['v1_bytes'] for r in report)}
    for tier in LIMIT:
        values=[r['tiers'][tier]['triangles'] for r in report]
        totals[tier]={'min':min(values),'max':max(values),'mean':mean(values),'total':sum(values)}
        totals[tier]['max_aabb_drift_m']=max(r['tiers'][tier]['max_aabb_drift_m'] for r in report)
    totals['R0_before_mean']=mean(r['tiers']['R0']['source_triangles'] for r in report)
    data={'schema':1,'result':'verified','source_preserved':True,'animation_and_skin_data_exact':True,'archetypes':len(report),'tiers':checks,'group_counts':{'|'.join(k):v for k,v in groups.items()},'metrics':totals,'records':report}
    if args.out:args.out.parent.mkdir(parents=True,exist_ok=True);args.out.write_text(json.dumps(data,indent=2)+'\n')
    print('V1_CITIZEN_BINARY_QA tiers=%d failures=0 metrics=%s'%(checks,json.dumps(totals,sort_keys=True)))

if __name__=='__main__':main()
