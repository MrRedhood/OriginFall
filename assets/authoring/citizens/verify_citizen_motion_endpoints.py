#!/usr/bin/env python3
"""Verify exact cyclic transform endpoint values for every registered citizen GLB clip.
Input: repository root with the staged citizen registry and original .glb packs.
Uses only stdlib; no meshes or animation are synthesized.
"""
import json,math,pathlib,struct,sys
root=pathlib.Path(sys.argv[1]);reg=json.loads((root/'world_generation/game/data/citizen_visual_registry.json').read_text())
pairs=set()
for row in reg['archetypes']:
    for lod in row['lods'].values():
        for clip in lod.get('animations',[]):pairs.add((lod['repo_path'],clip))
def read(p):
    data=p.read_bytes();magic,ver,n=struct.unpack_from('<4sII',data)
    assert magic==b'glTF' and ver==2 and n==len(data)
    j,ty=struct.unpack_from('<I4s',data,12);assert ty==b'JSON'
    gltf=json.loads(data[20:20+j]);n,ty=struct.unpack_from('<I4s',data,20+j);assert ty==b'BIN\x00'
    return gltf,memoryview(data)[28+j:28+j+n]
def endpoints(g,bin,acc):
    a=g['accessors'][acc];assert a['componentType']==5126 and 'sparse' not in a
    size={'SCALAR':1,'VEC3':3,'VEC4':4}[a['type']]
    b=g['bufferViews'][a['bufferView']];start=b.get('byteOffset',0)+a.get('byteOffset',0);stride=b.get('byteStride',size*4)
    assert a['count']>0 and stride>=size*4
    xs=struct.unpack_from('<'+'f'*size,bin,start)
    ys=struct.unpack_from('<'+'f'*size,bin,start+(a['count']-1)*stride)
    assert all(map(math.isfinite,xs+ys))
    return xs,ys
max_delta=0.0;channels=0
last_path=None
for path,name in sorted(pairs):
    if last_path!=path:
        g,bin=read(root/path);last_path=path
    a=[x for x in g['animations'] if x['name']==name];assert len(a)==1,(path,name)
    label=name.lower();assert label in ['idle','walk','idle_rest_breathing'] or label.endswith(('_idle','_walk'))
    for c in a[0]['channels']:
        s=a[0]['samplers'][c['sampler']];assert s.get('interpolation','LINEAR') in ['LINEAR','STEP']
        t0,t1=endpoints(g,bin,s['input']);assert t1[0]>t0[0] or g['accessors'][s['input']]['count']==1
        x,y=endpoints(g,bin,s['output'])
        kind=c['target']['path'];assert kind in ['translation','rotation','scale']
        d=max(abs(a-b) for a,b in zip(x,y))
        if kind=='rotation':
            assert len(x)==len(y)==4
            d=min(d,max(abs(a+b) for a,b in zip(x,y)))
        else:assert len(x)==len(y)==3
        assert d<=1e-6,(path,name,kind,d)
        max_delta=max(max_delta,d);channels+=1
print(f'CITIZEN_GLB_CYCLE_ENDPOINTS {len(pairs)} distinct registered pack/clips {channels} transform channels max_difference={max_delta:.10g} PASS')
