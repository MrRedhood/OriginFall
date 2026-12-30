"""Four source-matched storage/carrying exterior assets. No explorable interior,
new buildings, gameplay mechanics or city-builder replacement."""
import bpy,bmesh,math,sys,json,hashlib
from pathlib import Path
from mathutils import Vector,Matrix
import numpy as np
from PIL import Image
ROOT=Path(__file__).resolve().parent;OUT=ROOT/'candidates';OUT.mkdir(exist_ok=True)
SPEC={
 'BLD-000021':dict(name='Raised Basket Cache',dims=(1.96,1.75,2.024642),source='Storage_Preservation_003.glb',sha='2e264251f50d8e6e9ad527f33ab255c5aa5cdb465161e1a56a1ecd50e8d97f97'),
 'BLD-000118':dict(name='Basket Weaving Hut',dims=(4.4788084,4.4793711,3.2045081),source='Plant_Processing_012.glb',sha='4f1be59c7a60430538f187d9f30b29f613ef0c2b5e505808633dea6d4b0c502f'),
 'HUT-000101':dict(name='Covered refuse barrel',dims=(.6754671,.649175,.8842369),source='Household_Waste_Vent_Power_003.glb',sha='d51c26bc0eccce3e11b77b00e0f9011dcf83eeb9be1cb2ec2fe2ab7a0e133912'),
 'VEH-000004':dict(name='Hand barrow',dims=(1.86,.685,.42),source='Vehicles_HumanPowered_001.glb',sha='28e5f1ccd03ca04fa2a89cadfd15563653539c194a7ae479695ddc09f14f725a')}
ID,TIER=sys.argv[sys.argv.index('--')+1:sys.argv.index('--')+3];S=SPEC[ID];rank={'MASTER':0,'R0':1,'R1':2,'R2':3}[TIER]
sha=S['sha'];assert hashlib.sha256((ROOT/'source_original'/S['source']).read_bytes()).hexdigest()==sha
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
R=np.random.default_rng(int(ID[-6:])+20261230);n=(1024,512,256,128)[rank];objects=[]
def material(name,palette,kind):
 rng=np.random.default_rng(sum(map(ord,name))+2026);y,x=np.indices((n,n),dtype=np.float32);u=x/n;v=y/n
 def noise(rows,cols):
  a=np.asarray(Image.fromarray(rng.normal(0,1,(rows,cols)).astype(np.float32),'F').resize((n,n),Image.Resampling.BICUBIC),dtype=np.float32);return a/max(.01,a.std())
 broad=noise(13,13);medium=noise(70,70);fine=noise(180,180);white=rng.normal(0,1,(n,n)).astype(np.float32)
 if kind=='bark':
  grain=np.sin((v+.01*np.sin(u*math.tau*2)+broad*.003)*math.tau*47);field=grain*1.3+noise(150,15)*1.8+medium*.7+fine*.2;delta=field*8+broad*7;rough=.84+field*.025;strength=.18
 elif kind=='leaf':
  # Leaf veins and a lighter midrib; texture maps along real leaf surfaces.
  stem=np.exp(-((v-.5)/.014)**2)*2.8;veins=np.exp(-((np.sin((u*7+np.abs(v-.5)*5)*math.pi))/.18)**2)*.7
  field=stem+veins+medium*.45+fine*.13;delta=field*7+broad*8;rough=.61+field*.026;strength=.11
 elif kind=='brush':
  fiber=np.sin((v+.008*np.sin(u*math.tau*6))*math.tau*80);cross=np.sin((u+.006*np.sin(v*math.tau*3))*math.tau*13);field=fiber*1.6+cross*.65+medium*.45+fine*.3;delta=field*7+broad*8;rough=.87+field*.02;strength=.17
 elif kind=='rope':
  field=np.sin((v+u*.45)*math.tau*60)*1.4+fine*.36;delta=field*6;rough=.85+field*.02;strength=.18
 elif kind=='snow':
  # Very subtle granular snow, icy blue shadows supplied by lighting, no dark stone grain.
  field=broad*.3+medium*.52+fine*.6+white*.22;delta=broad*1.8+medium*2.5+fine*1.1;rough=.92+field*.012;strength=.08
 elif kind=='paint':
  scratches=np.maximum(0,noise(150,12)-1.25)*np.maximum(0,noise(22,22)+.4)
  field=.24*broad+.38*medium+.85*fine+.45*white+.36*scratches
  delta=1.8*broad+field*2.+scratches*5.;rough=np.clip(.65+.034*field,.48,.83);strength=.09
 elif kind=='metal':
  brush=noise(160,10)*.65+.37*fine+.25*white
  field=.42*broad+.38*medium+brush;delta=broad*2+field*3.2;rough=np.clip(.56+.049*field,.38,.78);strength=.08
 elif kind=='stone':
  field=broad*.8+medium*.9+fine*.4;delta=field*11;rough=.85+field*.02;strength=.18
 else:raise ValueError(kind)
 color=np.clip(np.array(palette)[None,None,:]+delta[:,:,None],0,255).astype(np.uint8);dy,dx=np.gradient(field);normal=np.stack((-dx*strength,-dy*strength,np.ones_like(field)),axis=-1);normal/=np.linalg.norm(normal,axis=2,keepdims=True)
 paths=[]
 for suffix,data,ext in [('albedo',color,'jpg'),('normal',np.clip(normal*127.5+127.5,0,255).astype(np.uint8),'png'),('roughness',np.clip(rough*255,0,255).astype(np.uint8),'jpg')]:
  p=OUT/f'{ID}_{TIER}_{name}_{suffix}.{ext}';im=Image.fromarray(data);im.save(p,quality=94,subsampling=0) if ext=='jpg' else im.save(p,optimize=True);paths.append(p)
 m=bpy.data.materials.new(name);m.use_nodes=True;nt=m.node_tree;bs=nt.nodes.get('Principled BSDF')
 for p,role,space in zip(paths,('Base Color','Normal','Roughness'),('sRGB','Non-Color','Non-Color')):
  t=nt.nodes.new('ShaderNodeTexImage');t.image=bpy.data.images.load(str(p));t.image.colorspace_settings.name=space;t.image.pack()
  if role=='Normal':
   nm=nt.nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.60;nt.links.new(t.outputs['Color'],nm.inputs['Color']);nt.links.new(nm.outputs['Normal'],bs.inputs['Normal'])
  else:nt.links.new(t.outputs['Color'],bs.inputs[role])
 return m
if ID=='HUT-000101':
 paint=material('Weathered_sage_gray_barrel',(128,150,144),'paint')
 metal=material('Dull_galvanized_rolled_rim',(137,144,143),'metal')
 metal.node_tree.nodes.get('Principled BSDF').inputs['Metallic'].default_value=.76
else:
 bark=material('Hand_worked_timber',(150,105,64),'bark');rope=material('Natural_plant_fiber_lashing',(140,114,69),'rope')
 tan=material('Woven_dried_reed',(172,148,102),'brush');pale=material('Pale_split_reed',(192,168,122),'brush');dark=material('Reed_inner_shadow',(120,103,68),'brush')
 stone=material('Gray_footing_stone',(118,125,121),'stone') if ID=='BLD-000021' else None
 rooftimber=material('Pale_split_roof_timber',(182,157,117),'bark') if ID=='BLD-000021' else None
def objmesh(name,verts,faces,uvs,mat,smooth=False,closed=False):
 m=bpy.data.meshes.new(name);m.from_pydata(verts,[],faces);m.update();o=bpy.data.objects.new(name,m);bpy.context.collection.objects.link(o);m.materials.append(mat);uv=m.uv_layers.new(name='UVMap')
 for p in m.polygons:
  p.use_smooth=smooth
  for k,li in enumerate(p.loop_indices):uv.data[li].uv=uvs[p.index][k]
 if closed:
  bm=bmesh.new();bm.from_mesh(m);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(m);bm.free();m.update()
 o['canonical_visual_id']=ID;objects.append(o);return o
def tube(name,points,radii,mat,segments=None):
 segments=segments or (12,10,6,5)[rank];v=[];f=[];uv=[];pts=[Vector(p) for p in points];n=len(pts);arc=[0.]
 for i in range(1,n):arc.append(arc[-1]+(pts[i]-pts[i-1]).length)
 prev=None
 for i,p in enumerate(pts):
  axis=(pts[min(i+1,n-1)]-pts[max(0,i-1)]).normalized()
  if prev is None:
   ref=Vector((0,0,1)) if abs(axis.z)<.8 else Vector((0,1,0));a=axis.cross(ref)
  else:
   a=prev-axis*prev.dot(axis)
   if a.length<.01:
    ref=Vector((0,0,1)) if abs(axis.z)<.8 else Vector((0,1,0));a=axis.cross(ref)
  a.normalize();prev=a.copy();b=axis.cross(a).normalized()
  for j in range(segments):
   t=math.tau*j/segments;rr=radii[i]*(1+.06*math.sin(j*2.71+i*.7));v.append(tuple(p+rr*(math.cos(t)*a+math.sin(t)*b)))
 for i in range(n-1):
  for j in range(segments):
   k=(j+1)%segments;f.append((i*segments+j,i*segments+k,(i+1)*segments+k,(i+1)*segments+j));uv.append(((arc[i]*2,j/segments),(arc[i]*2,(j+1)/segments),(arc[i+1]*2,(j+1)/segments),(arc[i+1]*2,j/segments)))
 for pidx,rev in [(0,True),(n-1,False)]:
  seq=list(range(segments));seq=seq[::-1] if rev else seq;f.append(tuple(pidx*segments+j for j in seq));uv.append(tuple((.5+.5*math.cos(math.tau*j/segments),.5+.5*math.sin(math.tau*j/segments)) for j in seq))
 return objmesh(name,v,f,uv,mat,True,True)
def branch(name,a,b,r0,r1,mat=None):
 a,b=Vector(a),Vector(b);p=[a]
 if rank<3:
  for t in (.28,.67):p.append(a.lerp(b,t)+Vector(tuple(R.uniform(-.013,.013,3))))
 p.append(b);rads=[r0+(r1-r0)*i/(len(p)-1) for i in range(len(p))]
 return tube(name,p,rads,mat or bark)
def lash(center,axis,radius,turns=3):
 # Helical plant-fiber bindings visible at close detail, not a separate gameplay item.
 if rank>=2:return
 c=Vector(center);a=Vector(axis).normalized();b=a.cross(Vector((0,1,0)))
 if b.length<.1:b=a.cross(Vector((1,0,0)))
 b.normalize();d=a.cross(b).normalized();points=[]
 for i in range(turns*12+1):
  t=i/12;angle=t*math.tau;points.append(c+a*((t-turns/2)*.012)+radius*(b*math.cos(angle)+d*math.sin(angle)))
 tube('Spiral plant-fiber lash',points,[.008]*len(points),rope,segments=6 if rank==1 else 8)
def box(name,c,size,mat,bevel=0):
 bpy.ops.mesh.primitive_cube_add(size=1,location=c);o=bpy.context.object;o.dimensions=size;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.name=name;o.data.materials.append(mat)
 if bevel and rank<3:
  m=o.modifiers.new('Worn edge','BEVEL');m.width=bevel;m.segments=2 if rank<=1 else 1;bpy.ops.object.modifier_apply(modifier=m.name)
 o['canonical_visual_id']=ID;objects.append(o);return o
def lathe(name,c,profile,mat,segments=None,cap_start=False,cap_end=False,dent=.0):
 seg=segments or (64,36,22,12)[rank];v=[];f=[];uv=[]
 for k,(radius,z) in enumerate(profile):
  for i in range(seg):
   a=math.tau*i/seg;rr=radius*(1+dent*(.55*math.sin(a*5+k*.80)+.31*math.sin(a*9-k*.55)))
   v.append((c[0]+rr*math.cos(a),c[1]+rr*math.sin(a),c[2]+z))
 for k in range(len(profile)-1):
  for i in range(seg):
   j=(i+1)%seg;f.append((k*seg+i,k*seg+j,(k+1)*seg+j,(k+1)*seg+i));uv.append(((i/seg,k/(len(profile)-1)),((i+1)/seg,k/(len(profile)-1)),((i+1)/seg,(k+1)/(len(profile)-1)),(i/seg,(k+1)/(len(profile)-1))))
 for k,rev in ((0,True),(len(profile)-1,False)):
  if (k==0 and cap_start) or (k>0 and cap_end):
   seq=list(range(seg));seq=seq[::-1] if rev else seq;f.append(tuple(k*seg+i for i in seq));uv.append(tuple((.5+.5*math.cos(math.tau*i/seg),.5+.5*math.sin(math.tau*i/seg)) for i in seq))
 return objmesh(name,v,f,uv,mat,True,True)
def weave_rings(name,c,r,h,mat,closed=True):
 if rank==3:return
 N=(40,20,14,0)[rank];rows=(16,6,4,0)[rank];K=(6,4,4,0)[rank];v=[];f=[];uv=[]
 for k in range(rows):
  z=.022+(h-.045)*k/(rows-1);rr=r*(.77+.23*z/h);base=len(v)
  for i in range(N):
   a=math.tau*i/N
   for j in range(K):
    p=math.tau*j/K;ra=rr+.006*math.cos(p)+.0022*math.sin(a*12+k*math.pi);zz=z+.006*math.sin(p)
    v.append((c[0]+ra*math.cos(a),c[1]+ra*math.sin(a),c[2]+zz))
  for i in range(N):
   for j in range(K):
    f.append((base+i*K+j,base+((i+1)%N)*K+j,base+((i+1)%N)*K+(j+1)%K,base+i*K+(j+1)%K));uv.append(((i/N,j/K),((i+1)/N,j/K),((i+1)/N,(j+1)/K),(i/N,(j+1)/K)))
 objmesh(name,v,f,uv,mat,True,True)
def basket(c,r,h,closed):
 x,y,z=c
 # Tapered outer and inner shell with rounded rolled rim and closed bottom.
 profile=[(.73*r,0),(.77*r,.014),(.81*r,h*.18),(.88*r,h*.56),(r,h-.018),(1.025*r,h),(.92*r,h+.005),(.89*r,h-.020),(.79*r,h*.12),(.71*r,.035)]
 lathe('Woven basket shell',(x,y,z),profile,tan,cap_start=True,cap_end=True,dent=.014 if rank<2 else .0)
 weave_rings('Continuous interlaced reed coils',(x,y,z),r,h,pale)
 if rank<2:
  N=(22,8)[rank]
  for i in range(N):
   a=math.tau*i/N
   segments=7 if rank==0 else 4
   pts=[(x+r*(.76+.25*j/segments)*math.cos(a+.012*math.sin(j)),y+r*(.76+.25*j/segments)*math.sin(a+.012*math.sin(j)),z+.02+(h-.03)*j/segments) for j in range(segments+1)]
   tube('Interlaced vertical basket ribs',pts,[.0045]*len(pts),rope,segments=4 if rank==1 else 6)
 if closed:
  lathe('Independent woven lid',(x,y,z+h-.008),[(.90*r,0),(1.025*r,.006),(1.025*r,.020),(.90*r,.028),(.19*r,.045)],pale,cap_start=True,cap_end=True)
  if rank<=2:
   branch('Lid loop grip',(x-.050,y,z+h+.024),(x,y,z+h+.074),.012,.013,rope)
   branch('Lid loop grip',(x,y,z+h+.074),(x+.050,y,z+h+.024),.013,.012,rope)
 if not closed:lathe('Basket shadowed inner floor',(x,y,z+.029),[(.70*r,0),(.70*r,.007)],dark,cap_start=True,cap_end=True)
def planked_roof(z0,z1,xr,yr):
 # Independent wood boards follow original single-sloped shelter roof.
 count=(18,12,8,4)[rank];angle=math.atan2(z1-z0,2*yr)
 for i in range(count):
  x=-xr+(i+.5)*2*xr/count
  ob=box('Separate overlapping roof boards',(x,0,(z0+z1)/2),(2*xr/count-.010 if rank<3 else 2*xr/count,math.hypot(2*yr,z1-z0),.046),rooftimber,.004)
  ob.rotation_euler.x=angle
 for x in(-xr+.04,0,xr-.04):branch('Roof purlin',(x,-yr,z0-.02),(x,yr,z1-.02),.031,.028)
def cache():
 for x in(-.78,.78):
  for y in(-.70,.70):
   box('Rough stone foot socket',(x,y,.065),(.23,.22,.13),stone,.018)
   branch('Raised timber post',(x,y,.03),(x,y,1.67 if y<0 else 1.98),.072,.058)
   if rank<=1:lash((x,y,.84),(0,0,1),.078)
 for y in(-.70,.70):
  branch('Raised platform rail',(-.82,y,.82),(.82,y,.82),.073,.073)
 for x in(-.77,.77):
  branch('Platform end rail',(x,-.71,.81),(x,.71,.81),.051,.05)
 for i in range((15,10,7,4)[rank]):
  x=-.8+(i+.5)*1.6/(15,10,7,4)[rank]
  box('Split timber storage platform',(x,0,.875),(1.6/(15,10,7,4)[rank]-.004,1.46,.075),bark,.004)
 planked_roof(1.68,2.005,.98,.875)
 for x in(-.52,-.01,.50):
  for y in(-.35,.34):basket((x,y,.92),.214,.35,True)
def weaving_hut():
 for i in range(6):
  a=math.tau*i/6;x,y=1.68*math.cos(a),1.68*math.sin(a)
  branch('Natural round timber post',(x,y,.03),(x,y,1.98),.085,.068)
  if rank<2:
   branch('Timber roof brace',(x,y,1.62),(x*.72,y*.72,2.17),.047,.035)
   lash((x,y,1.98),(0,0,1),.085)
 # Independent radial canopy thatch courses, concentric tapered shape.
 bands=(7,6,4,3)[rank];seg=(54,36,22,12)[rank];RADIUS=2.24
 for band in range(bands):
  q0=band/bands;q1=min(.988,(band+1)/bands+.055)
  for i in range(seg):
   a0=math.tau*(i+.5*(band%2))/seg;a1=a0+math.tau/seg*1.012
   def point(a,q):
    r=RADIUS*(1-q);z=1.945+1.24*q+.032*math.sin(a*3+band*.8)*math.sin(math.pi*q);return (r*math.cos(a),r*math.sin(a),z)
   v=[point(a0,q0),point(a1,q0),point(a1,q1),point(a0,q1)];objmesh('Overlapping radial dry thatch panel',v,[(0,1,2,3)],[((0,0),(1,0),(1,1),(0,1))],pale if (i+band)%5 else tan,False)
   if rank<=1 and band==0:
    for j in range(2 if rank==1 else 4):
     a=a0+(a1-a0)*(j+.3)/(2 if rank==1 else 4);p0=point(a,.035);p1=point(a,-.020-.012*math.sin(i+j));tube('Frayed reed eave', [p0,p1],[.006,.003],tan,segments=4)
 lathe('Woven roof apex cap',(0,0,3.12),[(.11,0),(.065,.065),(.020,.083)],tan,segments=(16,12,8,6)[rank],cap_start=True,cap_end=True)
 for i,(x,y,h) in enumerate([(0.72,-1.17,.47),(0,-1.37,.42),(-.72,-1.17,.37),(-1.22,-.62,.32)]):basket((x,y,.035),.267,h,False)
def barrel():
 # Source color and silhouette: sage painted metal, dull rolled ribs,
 # actual closed domed lid and original carrying handles.
 seg=(64,40,24,12)[rank]
 lathe('Dented painted refuse drum',(0,0,0),[(.265,0),(.282,.025),(.304,.075),(.312,.22),(.305,.46),(.310,.66),(.317,.75),(.312,.775)],paint,segments=seg,cap_start=True,cap_end=True,dent=.020 if rank<2 else .009)
 for z in(.142,.650):
  lathe('Rolled galvanized reinforcement hoop',(0,0,z),[(.306,-.022),(.326,-.014),(.329,.015),(.312,.025),(.304,.016)],metal,segments=seg,dent=.007)
 lathe('Separate closed pressed metal lid',(0,0,.773),[(.318,-.008),(.334,.009),(.333,.033),(.309,.049),(.237,.057),(.055,.069)],metal,segments=seg,cap_start=True,cap_end=True)
 # Bent top carry grip and two side handles, originals remain separate geometry.
 tube('Top lid grip',[(-.065,0,.845),(-.05,0,.888),(.05,0,.888),(.065,0,.845)],[.016]*4,metal,segments=(12,10,6,5)[rank])
 for x in(-.32,.32):
  side=1 if x>0 else -1;box('Side handle bracket',(x,0,.58),(.035,.15,.055),metal,.005)
  tube('Formed handle loop',[(x,-.065,.594),(x+side*.020,-.052,.565),(x+side*.020,.052,.565),(x,.065,.594)],[.012]*4,metal,segments=(10,8,6,5)[rank])
 if rank<=1:
  for x in(-.32,.32):
   for y in(-.046,.046):
    lathe('Riveted handle fastener',(x,y,.605),[(.010,0),(.010,.006)],metal,segments=8,cap_start=True,cap_end=True)
def barrow():
 # Rectangular tapered open woven tray on two long carry rails, no wheels.
 for y in(-.305,.305):
  box('Long solid carrying handles',(0,y,.075),(1.86,.074,.084),bark,.012)
 for x in(-.46,.46):box('Tray lower timber support',(x,0,.105),(.073,.64,.071),bark,.006)
 # Four walls with real cavity, separate base, rim framing and reed ribs.
 x0,y0=.47,.225;x1,y1=.58,.29;z0,z1=.145,.408
 v=[(-x0,-y0,z0),(x0,-y0,z0),(x0,y0,z0),(-x0,y0,z0),(-x1,-y1,z1),(x1,-y1,z1),(x1,y1,z1),(-x1,y1,z1)]
 inner=[(-x0+.028,-y0+.023,z0+.022),(x0-.028,-y0+.023,z0+.022),(x0-.028,y0-.023,z0+.022),(-x0+.028,y0-.023,z0+.022),(-x1+.022,-y1+.022,z1),(x1-.022,-y1+.022,z1),(x1-.022,y1-.022,z1),(-x1+.022,y1-.022,z1)]
 f=[(3,2,1,0),(8,9,10,11)]
 for i in range(4):
  j=(i+1)%4;f.extend([(i,j,j+4,i+4),(i+8,i+12,j+12,j+8),(i+4,j+4,j+12,i+12)])
 objmesh('Actual open rectangular reed tray',v+inner,f,[((0,0),(1,0),(1,1),(0,1))]*len(f),tan,False,True)
 for y in(-y1,y1):box('Top timber tray rim',(0,y,z1),(2*x1+.036,.046,.038),bark,.005)
 for x in(-x1,x1):box('Closed rim end joint',(x,0,z1),(.046,2*y1,.038),bark,.005)
 rows=(11,7,4,0)[rank]
 for i in range(rows):
  t=(i+.6)/(rows+1);xx=x0+(x1-x0)*t;yy=y0+(y1-y0)*t;zz=z0+(z1-z0)*t
  for y in(-yy,yy):branch('Horizontal woven tray rib',(-xx,y,zz),(xx,y,zz),.006,.006,pale)
  for x in(-xx,xx):branch('End woven tray rib',(x,-yy,zz),(x,yy,zz),.006,.006,pale)
 for side in(-1,1):
  for k in range((11,7,5,3)[rank]):
   t=(k+.5)/(11,7,5,3)[rank]*2-1
   branch('Vertical basket reinforcing splint',(t*x0,side*y0,z0),(t*x1,side*y1,z1),.012,.010,rope)
  for k in range((5,4,3,2)[rank]):
   t=(k+.5)/(5,4,3,2)[rank]*2-1
   branch('End basket reinforcing splint',(side*x0,t*y0,z0),(side*x1,t*y1,z1),.010,.009,rope)
{'BLD-000021':cache,'BLD-000118':weaving_hut,'HUT-000101':barrel,'VEH-000004':barrow}[ID]()
# Exact reference bounds and grounded centered placement; exterior-only candidate.
bpy.context.view_layer.update();V=[o.matrix_world@v.co for o in objects for v in o.data.vertices]
lo=Vector(tuple(min(v[i] for v in V) for i in range(3)));hi=Vector(tuple(max(v[i] for v in V) for i in range(3)));target=Vector(S['dims']);scale=Vector(tuple(target[i]/(hi[i]-lo[i]) for i in range(3)));mid=(lo+hi)/2;offset=Vector((mid.x,mid.y,lo.z))
for o in objects:
 M=o.matrix_world.copy()
 for v in o.data.vertices:
  p=M@v.co;v.co=Vector(tuple((p[i]-offset[i])*scale[i] for i in range(3)))
 o.matrix_world=Matrix.Identity(4);o.data.update()
if rank:
 bpy.ops.object.select_all(action='DESELECT')
 for o in objects:o.select_set(True)
 bpy.context.view_layer.objects.active=objects[0];bpy.ops.object.join();o=bpy.context.object;o.name=f'{ID}_FP_STORAGE_{TIER}';o['canonical_visual_id']=ID;o['tier']=TIER;o['exterior_only']=True;objects=[o]
 bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.triangulate(bm,faces=list(bm.faces));invalid=[f for f in bm.faces if f.calc_area()<1e-11]
 if invalid:bmesh.ops.delete(bm,geom=invalid,context='FACES_ONLY')
 loose=[v for v in bm.verts if not v.link_faces]
 if loose:bmesh.ops.delete(bm,geom=loose,context='VERTS')
 bm.to_mesh(o.data);bm.free();o.data.update()
tris=0
for o in objects:o.data.calc_loop_triangles();tris+=len(o.data.loop_triangles)
name=f'{ID}_FP_STORAGE_{TIER}';meta=dict(id=ID,tier=TIER,triangles=tris,dimensions_blender_m=list(S['dims']),source_sha256=sha,texture_cap=n,exterior_only=True,parts=len(objects),physical_basket_count=6 if ID=='BLD-000021' else 4 if ID=='BLD-000118' else 1 if ID=='VEH-000004' else 0)
if rank==0:bpy.ops.wm.save_as_mainfile(filepath=str(OUT/(name+'.blend')))
else:
 bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),export_format='GLB',export_extras=True,export_yup=True,export_animations=False);meta['bytes']=(OUT/(name+'.glb')).stat().st_size
(OUT/(name+'.json')).write_text(json.dumps(meta,indent=2)+'\n');print('STORAGE_BUILD',json.dumps(meta),flush=True)
