import pathlib,struct,json,hashlib,sys,subprocess,os,shutil
from PIL import Image, ImageDraw
p=pathlib.Path(__file__).resolve().parent
f=p/"Refined_Metal_Stock_Material_Variants.glb"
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
g,buf,data=read(f);bg,bb,bd=read(pathlib.Path(sys.argv[1]));manifest=json.loads((p/'manifest.json').read_text());assert len(g['materials'])==12 and not g.get('images')
rows=[]
for c in manifest['variants']:
 for tier in ('R0','R1','R2'):
  name='PRS-000182_'+c['key']+'_'+tier;orig='PRS-000182_'+tier
  pr,n,d,h=mesh(g,data,name);_,bn,dd,bh=mesh(bg,bd,orig)
  assert (n,d,h)==(bn,0,bh),(name,n,d,h,bn,bh)
  mat=g['materials'][pr['material']]['pbrMetallicRoughness']
  assert abs(mat.get('roughnessFactor',1)-c['roughness'])<1e-6 and abs(mat.get('metallicFactor',1)-c['metallic'])<1e-6
  colors=data(pr['attributes']['COLOR_0']);a=g['accessors'][pr['attributes']['COLOR_0']];denom={5121:255,5123:65535,5126:1}[a['componentType']]
  avg=[sum(v[i]/denom for v in colors)/len(colors) for i in range(3)]
  assert all(abs(avg[i]-x)<.13 for i,x in enumerate(c['palette_linear'])),(name,avg,c['palette_linear'])
  rows.append({'node':name,'original_node':orig,'triangle_count':n,'zero_degenerate':True,'matching_original_triangle_coordinate_hash':h,'roughness':mat['roughnessFactor'],'metallic':mat['metallicFactor'],'mean_vertex_rgb':avg})
assert len(rows)==36
proj=p/'godotqa';proj.mkdir(exist_ok=True);shutil.copyfile(f,proj/f.name)
(proj/'project.godot').write_text('config_version=5\n[application]\nconfig/name="OriginFall ingot material variants QA"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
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
        if mat==null or ar[Mesh.ARRAY_COLOR].is_empty() or not mat.vertex_color_use_as_albedo:
            quit(2)
            return
        out[node.name]={"triangles":ar[Mesh.ARRAY_INDEX].size()/3,"roughness":mat.roughness,"metallic":mat.metallic}
    print(JSON.stringify(out))
    root.free()
    quit(0)
''')
env=dict(os.environ,XDG_DATA_HOME='/tmp/ingot-variant-data',XDG_CONFIG_HOME='/tmp/ingot-variant-conf',XDG_CACHE_HOME='/tmp/ingot-variant-cache')
for val in ('XDG_DATA_HOME','XDG_CONFIG_HOME','XDG_CACHE_HOME'):os.makedirs(env[val],exist_ok=True)
subprocess.run(['godot','--headless','--path',str(proj),'--editor','--import','--quit'],env=env,stdout=open(p/'godot_import.log','w'),stderr=subprocess.STDOUT,check=True)
out=subprocess.check_output(['godot','--headless','--path',str(proj),'-s','verify.gd'],env=env,stderr=subprocess.STDOUT,text=True)
found=json.loads(next(l for l in out.splitlines() if l.startswith('{')));assert len(found)==36
for r in rows:
 z=found[r['node']];assert z['triangles']==r['triangle_count'] and abs(z['roughness']-r['roughness'])<1e-4 and abs(z['metallic']-r['metallic'])<1e-4
blend=p/'Refined_Metal_Stock_Material_Variants.blend'
out=subprocess.check_output(['blender','-b',str(blend),'--python-expr',"import bpy; m=[o for o in bpy.data.objects if o.type=='MESH']; assert len(m)==48; assert len([a for a in bpy.data.materials if a.name.startswith('OriginFall stock material')])==12; assert all(o.data.color_attributes.active_color for o in m); print('REOPENED 48 AND 12 MATERIALS')"],text=True,stderr=subprocess.STDOUT);assert 'REOPENED 48 AND 12 MATERIALS' in out
contact=Image.new('RGB',(1024,804),(31,34,36));d=ImageDraw.Draw(contact);icons=Image.new('RGBA',(512,384));iconmeta={}
for i,c in enumerate(manifest['variants']):
 key=c['key'];im=Image.open(p/(key+'_proof.png')).convert('RGBA');assert im.getchannel('A').getextrema()[0]==0
 ico=im.copy();ico.thumbnail((128,128));xy=(i%4*128,i//4*128);icons.paste(ico,xy);iconmeta[key]={'x':xy[0],'y':xy[1],'w':128,'h':128}
 im.thumbnail((256,256));xy=(i%4*256,i//4*268);contact.paste(im,xy,im);d.text((xy[0]+16,xy[1]+250),key.replace('_',' ').title(),fill=(244,241,236))
contact.save(p/'contact.jpg',quality=90);icons.save(p/'icons.png',optimize=True)
(p/'icons.json').write_text(json.dumps({'atlas_px':[512,384],'variants':iconmeta},indent=2))
(p/'geometry.json').write_text(json.dumps({'additional_primary_count':0,'noncounted_material_variants':12,'runtime_nodes':rows,'all_geometry_matches_original_primary':True,'materials':12,'textures':0,'blender_reopened_meshes':48,'real_godot_import':found,'glb_sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'glb_bytes':f.stat().st_size,'limitations':'Visual colors only, same checked geometry. Physical phone FPS and material properties unverified.'},indent=2))
print('VERIFIED 12 alternate surfaces; 36 exact original runtime geometry matches; actual Godot import material factors and vertex colors passed.')
