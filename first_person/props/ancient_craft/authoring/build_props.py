"""Four original-ID early food preparation art assets. Static visual objects only."""
import bpy,bmesh,math,json,sys,hashlib
import numpy as np
from pathlib import Path
from mathutils import Vector
from PIL import Image
root=Path(__file__).resolve().parent;out=root/'candidates';out.mkdir(exist_ok=True)
id=sys.argv[sys.argv.index('--')+1]
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
rng=np.random.default_rng(int(id[-6:])+2026)
def texture(name,palette,kind):
 n=512;y,x=np.indices((n,n),dtype=np.float32);r=np.random.default_rng(sum(map(ord,name))+2026)
 fine=r.normal(0,1,(n,n));coarse=r.normal(0,1,(n,n))
 for _ in range(6):coarse=(coarse+np.roll(coarse,1,0)+np.roll(coarse,-1,0)+np.roll(coarse,1,1)+np.roll(coarse,-1,1))/5
 def grid(k):
  im=Image.fromarray(r.normal(0,1,(k,k)).astype(np.float32),'F').resize((n,n),Image.Resampling.BICUBIC)
  v=np.asarray(im,dtype=np.float32);return v/max(.01,v.std())
 if kind=='stone':
  broad=grid(13);mineral=grid(91);chip=grid(210)
  field=broad*2.8+mineral*3.0+chip*1.4+fine*.55
  specks=np.clip((-chip-1.25)*18,0,42)
  delta=broad*9+mineral*12+chip*5-specks
  color=np.clip(np.array(palette)[None,None,:]+delta[:,:,None],0,255).astype(np.uint8)
 elif kind=='wood':
  field=2*np.sin(x*.34+np.sin(y*.021)*1.8)+np.sin(x*.16+np.sin(y*.045))*.8+coarse*2+fine*.22
  color=np.clip(np.array(palette)[None,None,:]+field[:,:,None]*4.2,0,255).astype(np.uint8)
 elif kind=='fiber':
  field=np.sin(x*math.tau/5)*1.2+np.sin(y*math.tau/6)*1.7+np.sin(x*math.tau/5+y*math.tau/6)*.55+coarse*1.0+fine*.18
  color=np.clip(np.array(palette)[None,None,:]+field[:,:,None]*2.5,0,255).astype(np.uint8)
 else:
  broad=grid(19);medium=grid(87)
  field=broad*.75+medium*.55+fine*.32+np.sin(y*.17+np.sin(x*.021)*.8)*.45+np.sin(x*.033+y*.053)*.55
  color=np.clip(np.array(palette)[None,None,:]+(broad*7+medium*4+field*2)[:,:,None],0,255).astype(np.uint8)
 p=out/(name+'_diff.jpg');Image.fromarray(color).save(p,quality=94,subsampling=0)
 dy,dx=np.gradient(field);streng=.20 if kind=='stone' else .095
 normals=np.stack((-dx*streng,-dy*streng,np.ones_like(field)),axis=-1);normals/=np.linalg.norm(normals,axis=2,keepdims=True)
 q=out/(name+'_normal.png');Image.fromarray(np.clip(normals*127.5+127.5,0,255).astype(np.uint8)).save(q,optimize=True)
 rough=np.clip((.82 if kind in ('stone','clay') else .77)+field*.018,.52,.98)
 rr=out/(name+'_rough.jpg');Image.fromarray(np.clip(rough*255,0,255).astype(np.uint8)).save(rr,quality=91)
 mat=bpy.data.materials.new(name.replace('_',' '));mat.use_nodes=True;nt=mat.node_tree;bs=nt.nodes.get("Principled BSDF");bs.inputs["Specular IOR Level"].default_value=.18
 for file,role,space in ((p,'Base Color','sRGB'),(q,'Normal','Non-Color'),(rr,'Roughness','Non-Color')):
  node=nt.nodes.new("ShaderNodeTexImage");node.name=name+' '+role;node.image=bpy.data.images.load(str(file),check_existing=True);node.image.colorspace_settings.name=space;node.extension='REPEAT'
  if role=="Normal":
   nm=nt.nodes.new("ShaderNodeNormalMap");nm.inputs["Strength"].default_value=.65 if kind=='stone' else .46;nt.links.new(node.outputs["Color"],nm.inputs["Color"]);nt.links.new(nm.outputs["Normal"],bs.inputs["Normal"])
  else:nt.links.new(node.outputs["Color"],bs.inputs[role])
 return mat
# Create only materials that the selected existing asset actually uses.
stone=texture("Pale weathered grinding stone",(139,137,126),'stone') if id in ('FOD-000006','FOD-000007','FOD-000016') else None
mano=texture("Warm worn handstone",(151,140,118),'stone') if id in ('FOD-000006','FOD-000016') else None
wood=texture("Hand carved timber grip",(151,113,76),'wood') if id=='FOD-000007' else None
clay=texture("Shouldered brown earthenware",(137,108,88),'clay') if id=='FOD-000010' else None
lidmat=texture("Warm terracotta lid",(182,112,82),'clay') if id=='FOD-000010' else None
fiber=texture("Twisted natural plant cord",(176,158,112),'fiber') if id=='FOD-000010' else None
def geom(name,vertices,faces,uvs,material):
 mesh=bpy.data.meshes.new(name);mesh.from_pydata(vertices,[],faces);mesh.update();obj=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(obj);obj["canonical_visual_id"]=id;mesh.materials.append(material)
 u=mesh.uv_layers.new(name='UVMap')
 for p in mesh.polygons:
  p.use_smooth=True
  for li in p.loop_indices:u.data[li].uv=uvs[mesh.loops[li].vertex_index]
 bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(mesh);bm.free();mesh.update()
 return obj
def lathe(name,profiles,N,mat,irregular=.01,loop=False,groove=False,center=(0,0,0)):
 vs=[];uv=[];faces=[];R=len(profiles)
 for j,(zz,rx,ry) in enumerate(profiles):
  for i in range(N):
   a=math.tau*i/N;noise=1+irregular*(.55*math.sin(5*a+j*.47)+.33*math.sin(9*a-j*.31)+.12*math.cos(17*a+j*.72))
   dz=irregular*(rx+ry)*.10*math.sin(8*a+j*.44)
   if groove and j in (3,4,5):dz-=.008*max(0,math.cos(3*a))**14
   vs.append((center[0]+rx*math.cos(a)*noise,center[1]+ry*math.sin(a)*noise,center[2]+zz+dz));uv.append((i/N*3,j/max(R-1,1)*2.5))
 for j in range(R if loop else R-1):
  k=(j+1)%R
  for i in range(N):faces.append((j*N+i,j*N+(i+1)%N,k*N+(i+1)%N,k*N+i))
 if not loop:
  faces.append(tuple(reversed(range(N))));faces.append(tuple(range((R-1)*N,R*N)))
 return geom(name,vs,faces,uv,mat)
def rod(name,start,end,profile,N,mat,irreg=.008):
 a=Vector(start);b=Vector(end);v=b-a;frame=v.to_track_quat('Z','Y')
 o=lathe(name,[(t*v.length,r,r) for t,r in profile],N,mat,irreg)
 for vv in o.data.vertices:vv.co=a+frame@vv.co
 o.data.update();return o
if id=='FOD-000006':
 # Exterior metate slab and rounded handstone with deliberately worn shallow grinding face.
 lathe("Irregular heavy grinding slab",[(.004,.17,.13),(.022,.224,.158),(.070,.249,.183),(.103,.244,.180),(.128,.217,.156),(.135,.168,.123),(.130,.112,.083),(.128,.045,.033)],96,stone,.055)
 rod("Rounded lifted handstone",(-.10,-.015,.166),(.106,.018,.167),[(0,.024),(.08,.043),(.18,.055),(.41,.058),(.66,.056),(.87,.046),(1,.023)],64,mano,.055)
elif id=='FOD-000007':
 lathe("Lower rough quern stone",[(.004,.205,.205),(.018,.232,.232),(.068,.242,.242),(.124,.238,.238),(.142,.220,.220),(.145,.10,.10)],96,stone,.020)
 lathe("Upper annular quern stone with genuine feed opening",[(.151,.218,.218),(.168,.239,.239),(.225,.239,.239),(.254,.223,.223),(.264,.154,.154),(.260,.083,.083),(.249,.050,.050),(.154,.050,.050)],96,stone,.016,True,True)
 rod("Carved rotary wooden grip",(.143,.067,.248),(.154,.079,.345),[(0,.017),(.08,.018),(.35,.019),(.65,.017),(.94,.014),(1,.010)],32,wood,.025)
elif id=='FOD-000010':
 lathe("Tall shouldered fermentation jar",[(.004,.086,.086),(.023,.115,.115),(.07,.145,.145),(.18,.185,.185),(.31,.227,.227),(.43,.239,.239),(.54,.222,.222),(.63,.192,.192),(.69,.157,.157),(.735,.143,.143),(.751,.148,.148),(.757,.151,.151),(.757,.126,.126),(.738,.124,.124),(.685,.140,.140),(.60,.180,.180),(.43,.213,.213),(.22,.172,.172),(.055,.098,.098)],104,clay,.020)
 lathe("Fitted clay lid",[(.750,.125,.125),(.761,.151,.151),(.782,.153,.153),(.799,.130,.130),(.805,.067,.067),(.809,.037,.037),(.837,.028,.028),(.854,.024,.024)],80,lidmat,.018)
 # Two visible intertwined natural-fibre ring bindings, static art only.
 for wrap in (0,1):
  for strand in range(3):
   N,C=112,6;vs=[];uv=[];faces=[]
   for j in range(N):
    a=j*math.tau/N;phase=a*20+strand*math.tau/3
    R=.192+.004*math.cos(phase);zz=.625+wrap*.014+.004*math.sin(phase)
    for k in range(C):
     u=k*math.tau/C;rr=R+.0034*math.cos(u);vs.append((rr*math.cos(a),rr*math.sin(a),zz+.0034*math.sin(u)));uv.append((j/N*8,k/C))
   for j in range(N):
    for k in range(C):faces.append((j*C+k,j*C+(k+1)%C,((j+1)%N)*C+(k+1)%C,((j+1)%N)*C+k))
   geom("Actual twisted fibre binding",vs,faces,uv,fiber)
elif id=='FOD-000016':
 lathe("Deep open hand-carved stone mortar",[(.003,.086,.086),(.019,.104,.104),(.06,.130,.130),(.114,.146,.146),(.171,.148,.148),(.200,.138,.138),(.211,.126,.126),(.207,.108,.108),(.190,.099,.099),(.147,.092,.092),(.095,.067,.067),(.050,.035,.035),(.047,.020,.020)],96,stone,.048)
 rod("Oblong rounded pestle",(-.018,-.018,.071),(.089,.039,.291),[(0,.020),(.05,.035),(.16,.037),(.35,.030),(.62,.025),(.83,.023),(.96,.030),(1,.019)],56,mano,.032)
else:raise ValueError(id)
objs=[o for o in bpy.context.scene.objects if o.type=="MESH"]
lo=Vector(tuple(min(v.co[i] for o in objs for v in o.data.vertices) for i in range(3)));hi=Vector(tuple(max(v.co[i] for o in objs for v in o.data.vertices) for i in range(3)))
# Preserve measured original real-life local scale exactly, with a centered ground pivot.
target={"FOD-000006":(.499,.364,.212),"FOD-000007":(.482,.483,.344),"FOD-000010":(.480,.480,.855),"FOD-000016":(.298,.2976,.3055)}[id]
for o in objs:
 for v in o.data.vertices:
  v.co.x=(v.co.x-(lo.x+hi.x)/2)*target[0]/(hi.x-lo.x);v.co.y=(v.co.y-(lo.y+hi.y)/2)*target[1]/(hi.y-lo.y);v.co.z=(v.co.z-lo.z)*target[2]/(hi.z-lo.z)
 o.data.update()
bpy.ops.file.pack_all();bpy.context.preferences.filepaths.save_version=0;dest=out/(id+"_FP_CRAFT_MASTER.blend")
bpy.ops.wm.save_as_mainfile(filepath=str(dest),compress=True);print("CRAFT_MASTER",id,len(objs),dest.stat().st_size,flush=True)
