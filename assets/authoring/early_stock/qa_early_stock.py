import struct,json,hashlib,math,pathlib,sys,subprocess,os
from PIL import Image,ImageDraw
p=pathlib.Path(sys.argv[1]).resolve(); f=next(p.glob('*.glb'));b=f.read_bytes()
magic,version,length=struct.unpack_from('<4sII',b);assert magic==b'glTF' and length==len(b) and version==2
n,t=struct.unpack_from('<II',b,12);g=json.loads(b[20:20+n]);bn,bt=struct.unpack_from('<II',b,20+n);buf=b[28+n:28+n+bn]
def data(i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];fmt={5126:'f',5125:'I',5123:'H',5121:'B'}[a['componentType']];num={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']];size=struct.calcsize(fmt)*num;stride=v.get('byteStride',size);start=v.get('byteOffset',0)+a.get('byteOffset',0);return [struct.unpack_from('<'+fmt*num,buf,start+j*stride) for j in range(a['count'])]
manifest=json.loads((p/'manifest.json').read_text());expected={}
for a in manifest['assets']:
 for tier,sides in a['tiers'].items():
  if tier=='MASTER':continue
  for side,s in sides.items():expected[a['id']+'_'+tier+'_'+side]=s['triangles']
hashes=set();rows=[]
for node in g['nodes']:
 if 'mesh' not in node:continue
 pr=g['meshes'][node['mesh']]['primitives'][0];vs=data(pr['attributes']['POSITION']);ix=[x[0] for x in data(pr['indices'])];assert 'COLOR_0' in pr['attributes'];assert all(0<=i<len(vs) for i in ix)
 deg=0
 for i in range(0,len(ix),3):
  A,B,C=(vs[ix[i+j]] for j in range(3));u=[B[k]-A[k] for k in range(3)];v=[C[k]-A[k] for k in range(3)]
  cr=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]]
  if sum(x*x for x in cr)<1e-18:deg+=1
 assert deg==0,(node['name'],deg)
 h=hashlib.sha256(repr((vs,ix)).encode()).hexdigest();assert h not in hashes;hashes.add(h)
 assert len(ix)//3==expected[node['name']],(node['name'],len(ix)//3,expected[node['name']])
 rows.append({'node':node['name'],'triangles':len(ix)//3,'vertices':len(vs),'degenerate':deg,'geometry_sha256':h,'aabb_m':[[min(pos[k] for pos in vs),max(pos[k] for pos in vs)] for k in range(3)]})
assert len(rows)==len(expected) and len(g['materials'])==1
# Real Godot import from isolated project. No game repo code.
proj=p/'godotqa';proj.mkdir(exist_ok=True)
import shutil;shutil.copyfile(f,proj/f.name)
(proj/'project.godot').write_text('config_version=5\n[application]\nconfig/name="OriginFall early stock QA"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
(proj/'verify.gd').write_text('''extends SceneTree
func _initialize():
    var packed=load("res://'''+f.name+'''") as PackedScene
    if packed==null:
        quit(1)
        return
    var root=packed.instantiate()
    var found={}
    for node in root.find_children("*","MeshInstance3D",true,false):
        var mesh=node.mesh
        var count=0
        for i in mesh.get_surface_count():
            var a=mesh.surface_get_arrays(i)
            count += a[Mesh.ARRAY_INDEX].size()/3
            if a[Mesh.ARRAY_COLOR].is_empty():
                quit(2)
                return
        found[node.name]=count
    print(JSON.stringify(found))
    root.free()
    quit(0)
''')
env=dict(os.environ,XDG_DATA_HOME='/tmp/originfall-early-timber-qa-data',XDG_CONFIG_HOME='/tmp/originfall-early-timber-qa-conf',XDG_CACHE_HOME='/tmp/originfall-early-timber-qa-cache')
for value in ('XDG_DATA_HOME','XDG_CONFIG_HOME','XDG_CACHE_HOME'):os.makedirs(env[value],exist_ok=True)
subprocess.run(['godot','--headless','--path',str(proj),'--editor','--import','--quit'],env=env,stdout=open(p/'godot_import.log','w'),stderr=subprocess.STDOUT,check=True)
out=subprocess.check_output(['godot','--headless','--path',str(proj),'-s','verify.gd'],env=env,stderr=subprocess.STDOUT,text=True)
found=json.loads(next(l for l in out.splitlines() if l.startswith('{')));assert found==expected,(found,expected)
blend=next(p.glob('*.blend'))
sourcecount=sum(len(sides) for a in manifest['assets'] for sides in a['tiers'].values());out=subprocess.check_output(['blender','-b',str(blend),'--python-expr',f"import bpy; o=[i for i in bpy.data.objects if i.type=='MESH']; assert len(o)=={sourcecount}; print('REOPENED',len(o))"],text=True,stderr=subprocess.STDOUT)
assert f"REOPENED {sourcecount}" in out
# Inspect actual transparent preview outputs, produce icons and contact sheet with labels.
cols=4;sz=256;nr=math.ceil(len(manifest['assets'])/cols);contact=Image.new('RGB',(sz*cols,(sz+38)*nr),(27,33,36));d=ImageDraw.Draw(contact)
for i,a in enumerate(manifest['assets']):
 im=Image.open(p/(a['id']+'_R0.png')).convert('RGBA');assert im.getchannel('A').getextrema()[0]==0
 ico=im.copy();ico.thumbnail((128,128));ico.save(p/(a['id']+'_icon.png'),optimize=True)
 im.thumbnail((sz,sz));x=i%cols*sz;y=i//cols*(sz+38);contact.paste(im,(x,y),im)
 d.text((x+8,y+sz+2),a['id']+' '+a['name'][:25],fill=(234,235,228))
 d.text((x+8,y+sz+17),a['name'][25:48],fill=(234,235,228))
contact.save(p/'contact.jpg',quality=87)
qa={'asset_count':len(manifest['assets']),'meshes':rows,'unique_geometry':len(hashes),'material_count':1,'texture_bytes':0,'godot_version':'4.8.stable.official.6b1d9928d','godot_import_exact':found,'blender_reopened_meshes':sourcecount,'bytes':len(b),'sha256':hashlib.sha256(b).hexdigest(),'limitations':'Art-only; stock quantity, ownership, active placement, physical-phone FPS unverified.'}
(p/'geometry.json').write_text(json.dumps(qa,indent=2))
print('VERIFIED',len(manifest['assets']),'primaries',len(rows),'unique_meshes',len(g['materials']),'materials',len(b),'GLB bytes')
