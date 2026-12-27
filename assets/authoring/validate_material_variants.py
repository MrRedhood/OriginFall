import pathlib,struct,json,hashlib,sys,subprocess,os,shutil
from PIL import Image, ImageDraw
p=pathlib.Path(__file__).resolve().parent
base_paths=[pathlib.Path(sys.argv[1]).resolve(),pathlib.Path(sys.argv[2]).resolve()]
f=p/'Priority_Wearable_Material_Variants.glb';b=f.read_bytes()
def read(path):
 b=path.read_bytes();magic,ver,length=struct.unpack_from('<4sII',b);assert magic==b'glTF' and ver==2 and length==len(b)
 n,t=struct.unpack_from('<II',b,12);g=json.loads(b[20:20+n]);bn,bt=struct.unpack_from('<II',b,20+n);buf=b[28+n:28+n+bn]
 def data(i):
  a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];fmt={5126:'f',5125:'I',5123:'H',5121:'B'}[a['componentType']];num={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']];size=struct.calcsize(fmt)*num;stride=v.get('byteStride',size);start=v.get('byteOffset',0)+a.get('byteOffset',0);return [struct.unpack_from('<'+fmt*num,buf,start+j*stride) for j in range(a['count'])]
 return g,buf,data
def mesh(g,data,name):
 ob=next(o for o in g['nodes'] if o.get('name')==name and 'mesh' in o);prs=g['meshes'][ob['mesh']]['primitives'];assert len(prs)==1
 pr=prs[0]; pos=data(pr['attributes']['POSITION']);ix=[v[0] for v in data(pr['indices'])];assert all(0<=i<len(pos) for i in ix)
 tris=[];deg=0
 for k in range(0,len(ix),3):
  A,B,C=(pos[ix[k+j]] for j in range(3));u=[B[n]-A[n] for n in range(3)];v=[C[n]-A[n] for n in range(3)];cr=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]]
  if sum(x*x for x in cr)<1e-18:deg+=1
  # Coordinate triangles invariant under UV-related vertex remapping; winding kept cyclic.
  vs=tuple(tuple(round(c,7) for c in q) for q in (A,B,C));tris.append(min(vs,(vs[1],vs[2],vs[0]),(vs[2],vs[0],vs[1])))
 return pr,len(ix)//3,deg,hashlib.sha256(repr(sorted(tris)).encode()).hexdigest()
g,buf,data=read(f);assert len(g['materials'])==2 and len(g['images'])==1 and all(t['source']==0 for t in g['textures'])
rows=[];manifest=json.loads((p/'manifest.json').read_text())
for conf,base in zip(manifest['variants'],base_paths):
 bg,bb,bd=read(base);id=conf['id'];key=conf['key']
 for tier in ('R0','R1','R2'):
  name=id+'_'+key+'_'+tier+'_MAIN';orig=id+'_'+tier+'_MAIN'
  pr,n,d,h=mesh(g,data,name);bp,bn,dd,bh=mesh(bg,bd,orig)
  assert (n,d,h)==(bn,0,bh),(name,n,d,h,bn,bh)
  mat=g['materials'][pr['material']]['pbrMetallicRoughness'];assert 'baseColorTexture' in mat
  assert abs(mat.get('roughnessFactor',1)-conf['roughness'])<1e-5
  uvs=data(pr['attributes']['TEXCOORD_0']);assert all(all(0<=w<=1 for w in uv) for uv in uvs)
  rows.append({'canonical_primary_id':id,'variant_node':name,'original_node':orig,'triangle_count':n,'zero_degenerate':d==0,'matching_oriented_triangle_coordinate_hash':h,'roughness':mat['roughnessFactor'],'uv_count':len(uvs),'base_color_texture_index':mat['baseColorTexture']['index']})
assert len(rows)==6
# Embedded atlas and source atlas both have genuine RGB data; exact bytes can differ after glTF packaging.
im=g['images'][0];bv=g['bufferViews'][im['bufferView']];start=bv.get('byteOffset',0);embedded=buf[start:start+bv['byteLength']]
import io
atlas=Image.open(p/'Wearable_Material_Variants_Atlas.png').convert('RGB');emb=Image.open(io.BytesIO(embedded)).convert('RGB')
assert atlas.size==emb.size==(256,256);assert atlas.tobytes()==emb.tobytes();assert len(set(atlas.get_flattened_data()))>100
# Real Godot import and per-node material/triangle/texture checks.
proj=p/'godotqa';proj.mkdir(exist_ok=True);shutil.copyfile(f,proj/f.name)
(proj/'project.godot').write_text('config_version=5\n[application]\nconfig/name="OriginFall material variants QA"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
(proj/'verify.gd').write_text('''extends SceneTree
func _initialize():
    var packed=load("res://'''+f.name+'''") as PackedScene
    if packed==null:
        quit(1)
        return
    var root=packed.instantiate()
    var out={}
    for node in root.find_children("*","MeshInstance3D",true,false):
        var mesh=node.mesh
        var mat=mesh.surface_get_material(0) as StandardMaterial3D
        var ar=mesh.surface_get_arrays(0)
        if mat==null or mat.albedo_texture==null or ar[Mesh.ARRAY_TEX_UV].is_empty():
            quit(2)
            return
        out[node.name]={"triangles":ar[Mesh.ARRAY_INDEX].size()/3,"roughness":mat.roughness,"texture":[mat.albedo_texture.get_width(),mat.albedo_texture.get_height()]}
    print(JSON.stringify(out))
    root.free()
    quit(0)
''')
env=dict(os.environ,XDG_DATA_HOME='/tmp/wea-variant-data',XDG_CONFIG_HOME='/tmp/wea-variant-conf',XDG_CACHE_HOME='/tmp/wea-variant-cache')
for val in ('XDG_DATA_HOME','XDG_CONFIG_HOME','XDG_CACHE_HOME'):os.makedirs(env[val],exist_ok=True)
subprocess.run(['godot','--headless','--path',str(proj),'--editor','--import','--quit'],env=env,stdout=open(p/'godot_import.log','w'),stderr=subprocess.STDOUT,check=True)
out=subprocess.check_output(['godot','--headless','--path',str(proj),'-s','verify.gd'],env=env,stderr=subprocess.STDOUT,text=True);found=json.loads(next(l for l in out.splitlines() if l.startswith('{')))
assert len(found)==6
for r in rows:
 z=found[r['variant_node']];assert z['triangles']==r['triangle_count'] and z['texture']==[256,256] and abs(z['roughness']-r['roughness'])<1e-4
blend=p/'Priority_Wearable_Material_Variants.blend'
out=subprocess.check_output(['blender','-b',str(blend),'--python-expr',"import bpy; m=[o for o in bpy.data.objects if o.type=='MESH']; assert len(m)==8; a=[i for i in bpy.data.images if i.name=='OriginFall Silk and Suede Atlas']; assert len(a)==1 and a[0].packed_file; print('REOPENED 8 AND ATLAS PACKED')"],text=True,stderr=subprocess.STDOUT);assert 'REOPENED 8 AND ATLAS PACKED' in out
contact=Image.new('RGB',(960,520),(31,34,36));d=ImageDraw.Draw(contact)
for i,conf in enumerate(manifest['variants']):
 im=Image.open(p/(conf['id']+'_'+conf['key']+'_proof.png')).convert('RGBA');assert im.getchannel('A').getextrema()[0]==0
 ico=im.copy();ico.thumbnail((128,128));ico.save(p/(conf['id']+'_'+conf['key']+'_icon.png'))
 im.thumbnail((480,480));contact.paste(im,(480*i,0),im);d.text((480*i+16,487),conf['id']+' — '+conf['name']+' (shared geometry)',fill=(244,241,236))
contact.save(p/'contact.jpg',quality=90)
icons=Image.new('RGBA',(256,128))
for i,conf in enumerate(manifest['variants']):icons.paste(Image.open(p/(conf['id']+'_'+conf['key']+'_icon.png')),(i*128,0))
icons.save(p/'icons.png',optimize=True)
(p/'icons.json').write_text(json.dumps({'atlas_px':[256,128],'variants':{c['id']+'_'+c['key']:{'x':i*128,'y':0,'w':128,'h':128} for i,c in enumerate(manifest['variants'])}},indent=2))
qa={'additional_primary_count':0,'noncounted_material_variants':2,'runtime_nodes':rows,'all_geometry_matches_original_primary':True,'texture_atlas_px':[256,256],'texture_original_rgb_colors':len(set(atlas.get_flattened_data())),'texture_embedded_pixels_match':True,'materials':2,'blender_reopened_meshes':8,'atlas_packed':True,'real_godot_import':found,'godot_version':'4.8.stable.official.6b1d9928d','glb_sha256':hashlib.sha256(b).hexdigest(),'glb_bytes':len(b),'limitations':'No separate primary count; no material performance, fabric physics, rig fit or physical Android FPS verified.'}
(p/'geometry.json').write_text(json.dumps(qa,indent=2))
print('VERIFIED 2 noncounted variants, 6 runtime LOD nodes, all geometry exactly original; textures and roughness verified via actual Godot import.')
