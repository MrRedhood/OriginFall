#!/usr/bin/env python3
"""Blender 4.3.2 derivation of strictly bounded citizen meshes.

Process the source GLB mesh geometry in its GLTF coordinate space. Retain the
original rig, inverse bind matrices, animation channels/samplers and texture
buffers byte-for-byte. Only the requested tiers and new R2 node are replaced;
source .blend, GLB, and primary identity registry are not modified.
"""
from __future__ import annotations
import argparse, copy, hashlib, json, math, struct, sys
from pathlib import Path
from collections import defaultdict
import bpy
import numpy as np

LIMITS = {'R0': 2200, 'R1': 650, 'R2': 150}
TARGETS = {'R0': 2100, 'R1': 590, 'R2': 140}
DTYPES = {5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'}
SIZES={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
ATTRS={'POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0'}
AREA_EPS=1e-12

def load_glb(path):
    b=Path(path).read_bytes()
    magic,version,length=struct.unpack_from('<4sII',b)
    assert (magic,version,length)==(b'glTF',2,len(b)),path
    jslen,kind=struct.unpack_from('<II',b,12)
    assert kind==0x4e4f534a
    doc=json.loads(b[20:20+jslen])
    binlen,kind=struct.unpack_from('<II',b,20+jslen)
    assert kind==0x004e4942 and len(b)==28+jslen+binlen
    assert len(doc['buffers'])==1 and not doc.get('extensionsUsed')
    return doc,bytearray(b[28+jslen:]),b

def get_array(doc,buf,idx):
    a=doc['accessors'][idx]; v=doc['bufferViews'][a['bufferView']]
    assert not a.get('sparse') and not a.get('normalized')
    dt=np.dtype(DTYPES[a['componentType']]); width=SIZES[a['type']]
    off=v.get('byteOffset',0)+a.get('byteOffset',0)
    stride=v.get('byteStride',width*dt.itemsize)
    return np.ndarray((a['count'],width),dtype=dt,buffer=buf,offset=off,strides=(stride,dt.itemsize)).copy()

def digest(b):return hashlib.sha256(b).hexdigest()

def tris(doc,mesh_idx):
    return sum(doc['accessors'][p['indices']]['count']//3 for p in doc['meshes'][mesh_idx]['primitives'])

def add_array(doc,buf,vals,kind,component,target=None,extents=False):
    arr=np.ascontiguousarray(vals,dtype=np.dtype(DTYPES[component]))
    buf.extend(b'\0'*((-len(buf))%4)); off=len(buf); raw=arr.tobytes()
    buf.extend(raw)
    view={'buffer':0,'byteOffset':off,'byteLength':len(raw)}
    if target:view['target']=target
    doc['bufferViews'].append(view)
    a={'bufferView':len(doc['bufferViews'])-1,'componentType':component,'count':len(arr),'type':kind}
    if extents:
        a['min']=arr.min(axis=0).tolist();a['max']=arr.max(axis=0).tolist()
    doc['accessors'].append(a)
    return len(doc['accessors'])-1

def style_morph(doc,buf,mesh_idx,row):
    """Age-appropriate recognizable garment/hair silhouettes, not body-sex morphs.

    All males retain their authored straight/short tunic. Female variants receive
    a subtly longer wrap-tunic hem (flare at low height), and already-separate
    hair caps gain a slightly longer rear/side bob. Preserve source materials,
    identity, cloth coverage, rig, all UVs and all skin influences.
    """
    if row['sex']!='female' or row['stage']=='infant':return 0
    h=float(row['height_m'])
    if not .5<h<2.3:return 0
    variant=int(row['variant'])
    flare=.20 if variant%2 else .14
    extension=.036 if variant%2 else .028
    def smooth(x):
        t=max(0.,min(1.,x));return t*t*(3.-2.*t)
    def transform(p,style):
        x,y,z=map(float,p)
        if style=='hem':
            f=smooth((.53*h-y)/(.18*h))*smooth((y-.22*h)/(.08*h))
            return np.array([x*(1+flare*f),y-extension*h*f,z*(1+.07*f)])
        # Rear/side hair only, leave face, crown, scalp/skin and forehead intact.
        # Front of the existing human mesh faces +Z.
        f=smooth((.96*h-y)/(.10*h))*smooth((.025*h-z)/(.085*h))
        return np.array([x*(1+.11*f),y-.027*h*f,z*(1+.05*f)])
    changed=0
    for prim in doc['meshes'][mesh_idx]['primitives']:
        mat=doc['materials'][prim['material']]['name']
        semantic=mat.removeprefix(row['id']+'_')
        if semantic in ['woven_overgarment','body_woven_close','body_seam_close','cloth_seam']:style='hem'
        elif semantic in ['hair','hair_variation']:style='hair'
        else:continue
        attrs=prim['attributes']
        pos=get_array(doc,buf,attrs['POSITION']).astype(np.float64)
        normal=get_array(doc,buf,attrs['NORMAL']).astype(np.float64)
        updated=np.array([transform(x,style) for x in pos])
        delta=np.linalg.norm(updated-pos,axis=1);changed+=int(np.count_nonzero(delta>1e-7))
        if np.max(delta)<1e-8:continue
        # Transform existing smooth normals by the local morph Jacobian.
        # No retained UV/skin attributes get edited. Use central differences
        # only in this one authoring pass, never at runtime.
        outnorm=[];eps=.00001
        for p,n,d in zip(pos,normal,delta):
            if d<1e-8:outnorm.append(n);continue
            jac=np.empty((3,3))
            for axis in range(3):
                q=np.zeros(3);q[axis]=eps
                jac[:,axis]=(transform(p+q,style)-transform(p-q,style))/(2*eps)
            transformed=np.linalg.solve(jac.T,n);transformed/=np.linalg.norm(transformed);outnorm.append(transformed)
        attrs['POSITION']=add_array(doc,buf,updated,'VEC3',5126,34962,True)
        attrs['NORMAL']=add_array(doc,buf,outnorm,'VEC3',5126,34962)
    return changed

def source_geometry(doc,buf,mesh_idx):
    """Weld same-position/influence vertices; keep UVs and material per corner."""
    positions=[]; weights=[]; faces=[]; loops_uv=[]; mats=[]
    lookup={}; seen_faces=set(); skipped=0
    for prim in doc['meshes'][mesh_idx]['primitives']:
        assert prim.get('mode',4)==4 and set(prim['attributes'])==ATTRS
        a={k:get_array(doc,buf,idx) for k,idx in prim['attributes'].items()}
        idx=get_array(doc,buf,prim['indices']).reshape((-1,3))
        remap=[]
        for loc,j,w in zip(a['POSITION'],a['JOINTS_0'],a['WEIGHTS_0']):
            # glTF primitive/material/UV splits share exact coordinates. Only
            # weld if their skin influence is also equivalent.
            influence=tuple(sorted((int(i),round(float(x),7)) for i,x in zip(j,w) if x>1e-7))
            key=(tuple(round(float(x),7) for x in loc),influence)
            if key not in lookup:
                lookup[key]=len(positions);positions.append(tuple(float(x) for x in loc));weights.append(influence)
            remap.append(lookup[key])
        for t in idx:
            tri=tuple(remap[int(i)] for i in t)
            p=np.array([positions[i] for i in tri],dtype=np.float64)
            if len(set(tri))!=3 or np.linalg.norm(np.cross(p[1]-p[0],p[2]-p[0]))<=AREA_EPS:
                skipped+=1;continue
            # Preserve genuine overlapping material shells. Remove only
            # duplicate triangles with identical topology and material.
            k=(tuple(sorted(tri)),int(prim['material']))
            if k in seen_faces:skipped+=1;continue
            seen_faces.add(k)
            faces.append(tri);mats.append(int(prim['material']))
            loops_uv.extend([tuple(float(x) for x in a['TEXCOORD_0'][i]) for i in t])
    assert positions and faces
    return positions,weights,faces,loops_uv,mats,skipped

def make_obj(geo,n_bones):
    pos,weights,faces,uv,mats,_=geo
    mesh=bpy.data.meshes.new('Citizen_Optimization_Source')
    mesh.from_pydata(pos,[],faces);mesh.update()
    obj=bpy.data.objects.new('Citizen_Optimization_Source',mesh)
    bpy.context.scene.collection.objects.link(obj)
    for i in range(max(mats)+1):mesh.materials.append(bpy.data.materials.get('GltfMat%d'%i) or bpy.data.materials.new('GltfMat%d'%i))
    uv_layer=mesh.uv_layers.new(name='TEXCOORD_0')
    for p,mat in zip(mesh.polygons,mats):p.material_index=mat;p.use_smooth=True
    uv_layer.data.foreach_set('uv',np.asarray(uv,dtype=np.float32).ravel())
    vg=[obj.vertex_groups.new(name='Joint%03d'%i) for i in range(n_bones)]
    for i,row in enumerate(weights):
        assert row,'Source contains unweighted vertex'
        for joint,weight in row:
            assert 0<=joint<n_bones and 0<weight<=1.000001
            vg[joint].add([i],weight,'REPLACE')
    return obj

def extract(obj):
    mesh=obj.data;mesh.calc_loop_triangles()
    uv=mesh.uv_layers.active
    assert uv is not None
    pos=np.array([tuple(v.co) for v in mesh.vertices],dtype=np.float64)
    jw={}
    for v in mesh.vertices:
        influences=sorted(((g.group,float(g.weight)) for g in v.groups if g.weight>1e-8),key=lambda p:(-p[1],p[0]))[:4]
        assert influences and all(math.isfinite(x[1]) for x in influences),"Lost skin weights"
        sw=sum(x[1] for x in influences);assert sw>0
        js=[x[0] for x in influences]; ws=[x[1]/sw for x in influences]
        jw[v.index]=(tuple((js+[0]*4)[:4]),tuple((ws+[0.]*4)[:4]))
    # Blender stores the already-triangulated loop UVs; split by corner UV,
    # normal and joint weights (glTF attributes are indexed by vertices).
    rows=defaultdict(lambda:{'verts':[],'indices':[],'lookup':{}})
    skipped=0
    for tri in mesh.loop_triangles:
        vi=tuple(tri.vertices);p=pos[list(vi)]
        if len(set(vi))!=3 or np.linalg.norm(np.cross(p[1]-p[0],p[2]-p[0]))<=AREA_EPS:
            skipped+=1;continue
        row=rows[tri.material_index]
        for v_idx,l_idx in zip(tri.vertices,tri.loops):
            point=tuple(float(x) for x in mesh.vertices[v_idx].co)
            norm=tuple(float(x) for x in mesh.corner_normals[l_idx].vector)
            if np.linalg.norm(norm)<1e-8:norm=tuple(float(x) for x in tri.normal)
            uv_coords=tuple(float(x) for x in uv.data[l_idx].uv)
            joints,weights=jw[v_idx]
            assert all(math.isfinite(x) for x in point+norm+uv_coords+weights)
            data=(point,norm,uv_coords,joints,weights)
            key=(v_idx,tuple(round(x,7) for x in norm),tuple(round(x,7) for x in uv_coords))
            if key not in row['lookup']:
                row['lookup'][key]=len(row['verts']);row['verts'].append(data)
            row['indices'].append(row['lookup'][key])
    n=sum(len(r['indices'])//3 for r in rows.values())
    assert n>0
    return rows,n,skipped

def simplify(doc,buf,mesh_idx,target,n_bones):
    geo=source_geometry(doc,buf,mesh_idx)
    ratio=min(1.0,target/len(geo[2]))
    result=None; attempts=0
    for attempt in range(7):
        obj=make_obj(geo,n_bones)
        bpy.context.view_layer.objects.active=obj;obj.select_set(True)
        if ratio<1:
            dec=obj.modifiers.new('Android Preserve Skin & UV','DECIMATE')
            dec.decimate_type='COLLAPSE';dec.ratio=ratio;dec.use_collapse_triangulate=True
            bpy.ops.object.modifier_apply(modifier=dec.name)
        result=extract(obj)
        mesh=obj.data;bpy.data.objects.remove(obj,do_unlink=True)
        if mesh.users==0:bpy.data.meshes.remove(mesh)
        attempts=attempt+1
        if result[1]<=target:break
        ratio*=0.8
    if result[1]>target:raise ValueError(f"Cannot fit mesh {mesh_idx} under target {target}: {result[1]}")
    return result,{'source_filtered_degenerate_or_duplicate':geo[-1],'output_filtered_degenerate':result[-1],'attempts':attempts}

def pack_geometry(doc,buf,rows):
    prims=[]
    for mat,row in sorted(rows.items()):
        dat=row['verts']
        attrs={}
        for i,(name,kind,comp) in enumerate([('POSITION','VEC3',5126),('NORMAL','VEC3',5126),('TEXCOORD_0','VEC2',5126),('JOINTS_0','VEC4',5121),('WEIGHTS_0','VEC4',5126)]):
            attrs[name]=add_array(doc,buf,[v[i] for v in dat],kind,comp,34962,name=='POSITION')
        indices=add_array(doc,buf,row['indices'],'SCALAR',5123 if len(dat)<=65535 else 5125,34963)
        prims.append({'attributes':attrs,'indices':indices,'material':mat,'mode':4})
    return prims

def compact(doc,buf):
    """Copy only referenced accessors/views. Keep animation/skin/image data exact."""
    used=set()
    for mesh in doc['meshes']:
        for p in mesh['primitives']:used.update(p['attributes'].values());used.add(p['indices'])
    for a in doc['animations']:
        for s in a['samplers']:used.add(s['input']);used.add(s['output'])
    for s in doc['skins']:used.add(s['inverseBindMatrices'])
    amap={old:new for new,old in enumerate(sorted(used))}
    access=[copy.deepcopy(doc['accessors'][i]) for i in sorted(used)]
    used_views={a['bufferView'] for a in access}|{im['bufferView'] for im in doc['images']}
    vmap={old:new for new,old in enumerate(sorted(used_views))};newbuf=bytearray();views=[]
    for i in sorted(used_views):
        view=copy.deepcopy(doc['bufferViews'][i]);off=view.get('byteOffset',0)
        newbuf.extend(b'\0'*((-len(newbuf))%4));view['byteOffset']=len(newbuf)
        newbuf.extend(buf[off:off+view['byteLength']]);views.append(view)
    for a in access:a['bufferView']=vmap[a['bufferView']]
    for m in doc['meshes']:
        for p in m['primitives']:p['attributes']={k:amap[i] for k,i in p['attributes'].items()};p['indices']=amap[p['indices']]
    for a in doc['animations']:
        for s in a['samplers']:s['input']=amap[s['input']];s['output']=amap[s['output']]
    for s in doc['skins']:s['inverseBindMatrices']=amap[s['inverseBindMatrices']]
    for im in doc['images']:im['bufferView']=vmap[im['bufferView']]
    doc['accessors']=access;doc['bufferViews']=views;doc['buffers'][0]['byteLength']=len(newbuf)
    return newbuf

def glb_bytes(doc,buf):
    js=json.dumps(doc,separators=(',',':'),ensure_ascii=True).encode();js+=b' '*((-len(js))%4)
    buf=bytes(buf)+b'\0'*((-len(buf))%4)
    return struct.pack('<4sII',b'glTF',2,28+len(js)+len(buf))+struct.pack('<II',len(js),0x4e4f534a)+js+struct.pack('<II',len(buf),0x004e4942)+buf

def derivative(source,target,row):
    doc,buf,oldbytes=load_glb(source)
    assert digest(oldbytes)==row['lods']['R0']['sha256'] and len(oldbytes)==row['lods']['R0']['bytes'],'Source pack differs from checked original registry'
    id=row['id'];assert len(doc['skins'])==1
    n_bones=len(doc['skins'][0]['joints']);assert n_bones<=255
    tier_nodes={}
    for tier in ('R0','R1'):
        wanted=row['lods'][tier]['visible_mesh']
        found=[(i,n) for i,n in enumerate(doc['nodes']) if n.get('name')==wanted]
        assert len(found)==1 and found[0][1]['skin']==0
        tier_nodes[tier]=found[0]
    before={t:tris(doc,n['mesh']) for t,(i,n) in tier_nodes.items()}
    for tier in ('R0','R1'):assert before[tier]==row['lods'][tier]['triangles']
    reports={}
    morph={tier:style_morph(doc,buf,n["mesh"],row) for tier,(_,n) in tier_nodes.items()}
    # R2 derives from the existing R1 silhouette, not from the reduced R0.
    (r2,_,_),reports['R2']=simplify(doc,buf,tier_nodes['R1'][1]['mesh'],TARGETS['R2'],n_bones)
    (r0,_,_),reports['R0']=simplify(doc,buf,tier_nodes['R0'][1]['mesh'],TARGETS['R0'],n_bones)
    doc['meshes'][tier_nodes['R0'][1]['mesh']]['primitives']=pack_geometry(doc,buf,r0)
    # Keep R1 completely identical unless existing source fails its strict
    # triangle/geometry validation. Source V1 human R1=476 or 500 triangles.
    # Validate its degeneracy by exact decoded original geometry below.
    r1_idx=tier_nodes['R1'][1]['mesh']
    # Do not condense already-good R1; source geometry often intentionally splits
    # UVs and seams. Only run the R1 Blender cleanup if actual geometry invalid.
    r1_bad=source_geometry(doc,buf,r1_idx)[-1]
    if before['R1']>LIMITS['R1'] or r1_bad:
        (r1,_,_),reports['R1']=simplify(doc,buf,r1_idx,TARGETS['R1'],n_bones)
        doc['meshes'][r1_idx]['primitives']=pack_geometry(doc,buf,r1)
    else:reports['R1']={'original_topology_uv_skin_preserved':True}
    r2_mesh_idx=len(doc['meshes'])
    doc['meshes'].append({'name':id+'_R2_Mesh','primitives':pack_geometry(doc,buf,r2)})
    r2_node_name=id+'__R2';n2=copy.deepcopy(tier_nodes['R1'][1]);n2['name']=r2_node_name;n2['mesh']=r2_mesh_idx
    assert not any(n.get('name')==r2_node_name for n in doc['nodes'])
    source_r1_node=tier_nodes['R1'][0]
    parents=[n for n in doc['nodes'] if source_r1_node in n.get('children',[])]
    assert len(parents)==1
    parents[0]['children'].append(len(doc['nodes']));doc['nodes'].append(n2)
    after={t:tris(doc,n['mesh']) for t,(i,n) in tier_nodes.items()};after['R2']=tris(doc,r2_mesh_idx)
    for tier,n in after.items():assert 0<n<=LIMITS[tier]
    compactbuf=compact(doc,buf)
    final=glb_bytes(doc,compactbuf)
    assert source.resolve()!=target.resolve()
    target.parent.mkdir(parents=True,exist_ok=True);target.write_bytes(final)
    rel=row['lods']['R0']['repo_path'].replace('assets/runtime/citizens/','assets/runtime/citizens/v1/',1)
    assert str(target).endswith(rel)
    for tier in ('R0','R1','R2'):
        lod=copy.deepcopy(row['lods']['R0' if tier=='R0' else 'R1'])
        lod.update(repo_path=rel,path='res://citizen_assets/'+rel.removeprefix('assets/runtime/citizens/'),triangles=after[tier],bytes=len(final),sha256=digest(final),visible_mesh=id+'__'+tier)
        if tier=='R2':lod['animations']=[]  # static crowd presentation, original skeleton retained
        row['lods'][tier]=lod
    # Geometry hash, not visual identity/hash of untouched master:
    a=[]
    for p in doc['meshes'][tier_nodes['R0'][1]['mesh']]['primitives']:a.append(get_array(doc,compactbuf,p['attributes']['POSITION']).tobytes())
    row['r0_position_sha256']=digest(b''.join(a))
    return {'id':id,'source_path':str(source),'source_hash':digest(oldbytes),'source_bytes':len(oldbytes),'v1_path':rel,'v1_hash':digest(final),'v1_bytes':len(final),'before':before,'after':after,'mesh_processing':reports,'style_vertices_morphed':morph,'style':'longer flared wrap tunic with distinct rear/side hair where available' if row['sex']=='female' and row['stage']!='infant' else 'original straight tunic or infant swaddle'}

def main():
    ap=argparse.ArgumentParser();ap.add_argument('--repo-root',type=Path,required=True);ap.add_argument('--output',type=Path,help='Isolated generated root; defaults to repo root for authoring only');ap.add_argument('--check-expected',action='store_true',help='Fail if all generated metadata does not exactly reproduce checked metadata in source repo');ap.add_argument('--id',action='append',default=[]);ap.add_argument('--sample',action='store_true')
    args=ap.parse_args(sys.argv[sys.argv.index('--')+1:])
    assert bpy.app.version==(4,3,2),f'Exact Blender 4.3.2 required: {bpy.app.version_string}'
    root=args.repo_root.resolve();out=(args.output or root).resolve()
    assert not args.check_expected or (out!=root and not args.sample),'Expected-metadata verification requires an isolated full output root'
    orig=json.loads((root/'world_generation/game/data/citizen_visual_registry.json').read_text())
    ids={a['id'] for a in orig['archetypes'] if a['species_id']=='SPC-000001'}
    if args.id:assert set(args.id)<=ids;ids=set(args.id)
    rows=[copy.deepcopy(a) for a in orig['archetypes'] if a['id'] in ids]
    assert rows
    report=[]
    for row in rows:
        src=root/row['lods']['R0']['repo_path'];dest=out/row['lods']['R0']['repo_path'].replace('assets/runtime/citizens/','assets/runtime/citizens/v1/',1)
        rec=derivative(src,dest,row)
        rec['source_path']=str(src.relative_to(root));report.append(rec)
        print('V1_CITIZEN',row['id'],rec['before'],rec['after'],rec['source_bytes'],rec['v1_bytes'],flush=True)
    if not args.sample:
        founders=orig['founder_bindings'];assert len(rows)==26 and set(founders.values())<=ids
        reg={'schema':1,'profile':'v1_human_mobile','scope':'V1 mobile citizen derivatives; original registry and authoring sources preserved. No simulation identity change.','archetypes':rows,'founder_bindings':founders}
        report_meta={'schema':1,'blender_version':bpy.app.version_string,'limits':LIMITS,'records':report}
        overlay={'schema':1,'kind':'citizen_v1_geometry','packs':[{'repository_path':x['source_path'],'derivative_path':x['v1_path'],'source_sha256':x['source_hash'],'derivative_sha256':x['v1_hash'],'bytes':x['v1_bytes'],'id':x['id'],'triangles':x['after']} for x in report]}
        metadata={
            'world_generation/game/data/citizen_visual_registry_v1.json':reg,
            'docs/assets/citizen_v1_lod_report.json':report_meta,
            'world_generation/game/data/v1_citizen_geometry_overlay.json':overlay,
        }
        for rel,data in metadata.items():
            raw=(json.dumps(data,indent=2)+'\n').encode()
            if args.check_expected:
                expected=(root/rel).read_bytes()
                assert expected==raw,f'V1 generated metadata drift: {rel}; expected {digest(expected)}, actual {digest(raw)}'
            output=out/rel;output.parent.mkdir(parents=True,exist_ok=True);output.write_bytes(raw)
    print('V1_CITIZEN_BUILD_COMPLETE',len(report),flush=True)

if __name__=='__main__':main()
