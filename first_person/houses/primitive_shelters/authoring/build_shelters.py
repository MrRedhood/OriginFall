"""Three source-matched primitive exterior shelters. No explorable interior,
new buildings, gameplay mechanics or city-builder replacement."""
import bpy,bmesh,math,sys,json,hashlib
from pathlib import Path
from mathutils import Vector,Matrix
import numpy as np
from PIL import Image
ROOT=Path(__file__).resolve().parent;OUT=ROOT/'candidates';OUT.mkdir(exist_ok=True)
SPEC={
 'BLD-000001':dict(name='Lean-to branch shelter',dims=(2.99000001,2.09556055,1.98713481)),
 'BLD-000004':dict(name='Brushwood dome hut',dims=(4.63349581,4.49123764,2.69829208)),
 'BLD-000009':dict(name='Snow shelter',dims=(3.2929765,3.74560642,2.02110869))}
ID,TIER=sys.argv[sys.argv.index('--')+1:sys.argv.index('--')+3];S=SPEC[ID];rank={'MASTER':0,'R0':1,'R1':2,'R2':3}[TIER]
source=ROOT/'source_original'/'Primitive_Shelters_001.glb';sha='fb4d252bd4e45f12e68b86065e824f7ec87154176506f0d31a301c5b5e6e79a4';assert hashlib.sha256(source.read_bytes()).hexdigest()==sha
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
if ID!='BLD-000009':
 bark=material('Hand_gathered_branch_bark',(119,78,47),'bark');rope=material('Plant_fiber_lashing',(139,116,71),'rope')
if ID=='BLD-000001':
 green=material('Living_leaf_blade',(42,72,25),'leaf');green2=material('Dry_green_leaf_blade',(65,91,34),'leaf');base_mat=material('Overlapped_brush_roof',(39,67,26),'brush');stone=material('Gray_anchor_stone',(119,123,120),'stone')
if ID=='BLD-000004':
 tan=material('Woven_dried_reed_panel',(177,151,104),'brush');gray=material('Weathered_gray_reed_panel',(144,140,115),'brush')
if ID=='BLD-000009':snow=material('Compact_granular_snow',(218,231,234),'snow');snow2=material('Weathered_snow_block',(202,219,225),'snow')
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
def leaf_batch(name,count,mat,roof_y0=-.94,roof_y1=1.0):
 v=[];f=[];uv=[]
 for i in range(count):
  x=float(R.uniform(-1.45,1.45));y=float(R.uniform(roof_y0,roof_y1));z=1.88-(y+.94)*.77+float(R.uniform(.008,.075))
  ang=float(R.uniform(-math.pi,math.pi));d=Vector((math.cos(ang),math.sin(ang),-.77*math.sin(ang))).normalized();s=Vector((-d.y,d.x,0)).normalized();s.z=-.77*s.y;s.normalize()
  length=float(R.uniform(.11,.29));w=length*float(R.uniform(.22,.44));c=Vector((x,y,z))
  points=[c-d*length*.5,c-d*length*.20-s*w*.78,c+d*length*.14-s*w,c+d*length*.5,c+d*length*.14+s*w,c-d*length*.20+s*w,c+Vector((0,0,.012))]
  k=len(v);v.extend(tuple(p) for p in points);coords=[(0,.5),(.28,0),(.65,0),(1,.5),(.65,1),(.28,1),(.5,.5)]
  for j in range(6):f.append((k+j,k+(j+1)%6,k+6));uv.append((coords[j],coords[(j+1)%6],coords[6]))
 return objmesh(name,v,f,uv,mat,True,False)
if ID=='BLD-000001':
 # Exact external silhouette: high front posts and one sloped green branch roof.
 for x in (-1.32,1.32):
  branch('Forkless upright timber post',(x,-.91,.03),(x,-.91,1.91),.077,.069)
  lash((x,-.91,1.86),(0,0,1),.090)
 branch('Front ridge beam',(-1.48,-.91,1.91),(1.48,-.91,1.91),.074,.069)
 branch('Low rear support beam',(-1.48,.98,.40),(1.48,.98,.40),.068,.062)
 for x in np.linspace(-1.34,1.34,5):branch('Short rear roof bearing on anchor stone',(float(x),.99,.17),(float(x),.99,.40),.054,.046)
 for x in np.linspace(-1.40,1.40,(12,10,8,5)[rank]):
  branch('Sloping roof branch',(float(x),-.91,1.865),(float(x),1.0,.38),.040,.031)
  if rank<=1:lash((float(x),-.91,1.875),(0,1,-.75),.056,2)
 # Continuous woven foliage underlayer; no room or furnished interior.
 verts=[(-1.48,-.96,1.89),(1.48,-.96,1.89),(1.48,1.07,.34),(-1.48,1.07,.34)]
 objmesh('Windproof overlapping brush roof',verts,[(0,1,2,3)],[((0,0),(3,0),(3,2),(0,2))],base_mat)
 for k,x in enumerate(np.linspace(-1.34,1.34,5)):
  bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2 if rank<=1 else 1,radius=.105,location=(float(x),1.015,.105));o=bpy.context.object;o.name='Rear anchor stone';o.scale=(1.15,.92,.83);o.data.materials.append(stone);objects.append(o)
  bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2 if rank<=1 else 1,radius=.105,location=(float(x),-.965,.095));o=bpy.context.object;o.name='Front anchor stone';o.scale=(.92,.87,.78);o.data.materials.append(stone);objects.append(o)
 count=(2600,950,260,36)[rank];leaf_batch('Layered leafy branch canopy',int(count*.66),green);leaf_batch('Mixed olive leaves',int(count*.34),green2)
 if rank<=1:
  for i in range(40 if rank==0 else 16):
   y=float(R.uniform(-.8,.93));z=1.89-(y+.94)*.77+.035;x=float(R.uniform(-1.3,1.2))
   branch('Smaller leafy roof twig',(x,y,z),(x+float(R.uniform(.13,.34)),y+float(R.uniform(-.12,.12)),z+.02),.012,.006)
elif ID=='BLD-000004':
 rx=2.32;ry=2.245;H=2.68
 def dome(a,p,delta=0):return ((rx+delta)*math.cos(p)*math.cos(a),(ry+delta)*math.cos(p)*math.sin(a),H*math.sin(p)+.015)
 def door(a,p):return abs(math.atan2(math.sin(a+math.pi/2),math.cos(a+math.pi/2)))<.34 and p<.53
 # Individual curving bark ribs, horizontal lash bands, original open entrance visible only from exterior.
 ribs=(14,14,12,8)[rank]
 for j in range(ribs):
  a=math.tau*j/ribs
  if door(a,0):continue
  ps=np.linspace(0,math.pi/2-.03,(18,12,8,5)[rank]);pts=[dome(a,float(p),.006) for p in ps]
  tube('Bent dome support rib',pts,[.040-.012*i/(len(pts)-1) for i in range(len(pts))],bark)
 for p in (.30,.62,.95,1.24):
  pts=[dome(math.tau*j/(ribs*2),p,.012) for j in range(ribs*2+1)]
  if p<.53:
   # Skip entrance segment below lintel; two exposed branches terminate near doorway.
   pts=[dome(a,p,.012) for a in np.linspace(-math.pi/2+.39,3*math.pi/2-.39,ribs*2)]
  tube('Horizontal binding branch',pts,[.024]*len(pts),bark,segments=8 if rank<=1 else 5)
 # Curved reed mat patches, laid in overlapping rows and varying muted natural hues.
 bands=(5,5,4,3)[rank];segs=(16,16,12,10)[rank];sub=(4,3,2,1)[rank]
 for b in range(bands):
  p0=math.pi*.5*b/bands;p1=math.pi*.5*(b+1)/bands
  for i in range(segs):
   a0=math.tau*(i+.45*(b%2))/segs;a1=a0+math.tau/segs
   pcm=(p0+p1)/2;acm=(a0+a1)/2
   if door(acm,pcm):continue
   pp0=max(0,p0-.025);pp1=min(math.pi/2-.016,p1+.025);aa0=a0-.009;aa1=a1+.009
   v=[];f=[];uv=[]
   for j in range(sub+1):
    for k in range(sub+1):
     a=aa0+(aa1-aa0)*k/sub;p=pp0+(pp1-pp0)*j/sub
     off=float(.012+.014*math.sin(i*2.7+b)*math.sin(j/sub*math.pi))
     v.append(dome(a,p,off))
   for j in range(sub):
    for k in range(sub):
     t=j*(sub+1)+k;f.append((t,t+1,t+sub+2,t+sub+1));uv.append(((k/sub,j/sub),((k+1)/sub,j/sub),((k+1)/sub,(j+1)/sub),(k/sub,(j+1)/sub)))
   objmesh('Curved overlapping woven reed exterior panel',v,f,uv,tan if (i+2*b)%5 else gray,True,False)
 # Small cap patch covers pole seam; no interior furniture, floors or explorable room.
 p=math.pi/2-.022;pts=[dome(math.tau*j/12,p,.015) for j in range(12)]+[(0,0,H+.018)];f=[(j,(j+1)%12,12) for j in range(12)];uv=[((0,0),(1,0),(.5,1))]*12;objmesh('Roof apex woven cap',pts,f,uv,tan,True,False)
 for x in (-.70,.70):
  branch('Doorway upright',(x,-2.16,.02),(x,-2.10,1.37),.047,.043)
 branch('Doorway cross lintel',(-.70,-2.10,1.37),(.70,-2.10,1.37),.041,.041)
 for x in (-.70,.70):lash((x,-2.10,1.37),(1,0,0),.063)
elif ID=='BLD-000009':
 rx=1.646;ry=1.645;H=2.0
 def dome(a,p,dr=0):return ((rx+dr)*math.cos(p)*math.cos(a),(ry+dr)*math.cos(p)*math.sin(a),H*math.sin(p)+.014)
 def door(a,p):return abs(math.atan2(math.sin(a+math.pi/2),math.cos(a+math.pi/2)))<.42 and p<.43
 def tile(name,evalp,a0,a1,p0,p1,thick,mat,sub):
  v=[];f=[];uv=[]
  for dr in (0,-thick):
   for j in range(sub+1):
    for k in range(sub+1):
     a=a0+(a1-a0)*k/sub;p=p0+(p1-p0)*j/sub;v.append(evalp(a,p,dr))
  count=(sub+1)**2
  for side in (0,1):
   for j in range(sub):
    for k in range(sub):
     t=side*count+j*(sub+1)+k;face=(t,t+1,t+sub+2,t+sub+1);f.append(face if side==0 else face[::-1]);uv.append(((k/sub,j/sub),((k+1)/sub,j/sub),((k+1)/sub,(j+1)/sub),(k/sub,(j+1)/sub)))
  edges=[list(range(sub+1)),[j*(sub+1)+sub for j in range(sub+1)],list(range(sub*(sub+1),count)),[j*(sub+1) for j in range(sub+1)]]
  for edge in edges:
   for i in range(sub):
    a,b=edge[i],edge[i+1];f.append((a,b,b+count,a+count));uv.append(((0,0),(1,0),(1,1),(0,1)))
  o=objmesh(name,v,f,uv,mat,True,True)
  for face in o.data.polygons:face.use_smooth=rank!=0 and face.index<2*sub*sub
  return o
 # Rounded staggered snow blocks, curved external shell, narrow seams, actual tunnel opening.
 bands=(5,5,4,3)[rank];sub=(4,3,2,1)[rank]
 for b in range(bands):
  p0=math.pi*.5*b/bands;p1=min(math.pi/2-.035,math.pi*.5*(b+1)/bands);segs=max(5,int((20 if rank<2 else 14)*math.cos((p0+p1)/2)))
  for i in range(segs):
   a0=math.tau*(i+.5*(b%2))/segs;a1=a0+math.tau/segs
   mat=snow if (i+b)%5 else snow2
   if door((a0+a1)/2,(p0+p1)/2):
    # Precisely trim the original omitted base segments to the tunnel jambs.
    front=3*math.pi/2;opening=.34;low=max(0,p0+.003);high=min(p1-.003,.335)
    if high>low+.005:
     for sa,sb in ((a0+.004,min(a1-.004,front-opening)),(max(a0+.004,front+opening),a1-.004)):
      if sb>sa+.008:tile('Cut packed-snow exterior jamb',dome,sa,sb,low,high,.14,mat,sub)
    upper=max(p0+.003,.335)
    if p1-.003>upper+.005:tile('Cut packed-snow exterior header',dome,a0+.004,a1-.004,upper,p1-.003,.14,mat,sub)
    continue
   tile('Staggered carved exterior snow block',dome,a0+.004,a1-.004,max(0,p0+.003),p1-.003,.14,mat,sub)
 # Rounded snow closure cap; no furnace, floor or modeled room.
 p=math.pi/2-.037;pts=[dome(math.tau*j/16,p,0) for j in range(16)]+[(0,0,H+.014)];f=[(j,(j+1)%16,16) for j in range(16)];objmesh('Packed crown snow cap',pts,f,[((0,0),(1,0),(.5,1))]*16,snow,True,False)
 # Short external arched tunnel. Physical open entrance, thick segmented arch no interior room.
 def tunnel(a,p,dr=0):return ((.59+dr)*math.cos(a),-1.28-.819*p,(.66+dr)*math.sin(a)+.026)
 arch=(8,8,6,5)[rank];rows=(2,2,2,1)[rank]
 for j in range(rows):
  for i in range(arch):tile('Arched entry snow block',tunnel,math.pi*i/arch+.006,math.pi*(i+1)/arch-.006,j/rows+.003,(j+1)/rows-.003,.12,snow if (i+j)%4 else snow2,sub)

else:raise ValueError(ID)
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
 bpy.context.view_layer.objects.active=objects[0];bpy.ops.object.join();o=bpy.context.object;o.name=f'{ID}_FP_SHELTER_{TIER}';o['canonical_visual_id']=ID;o['tier']=TIER;o['exterior_only']=True;objects=[o]
 bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.triangulate(bm,faces=list(bm.faces));invalid=[f for f in bm.faces if f.calc_area()<1e-11]
 if invalid:bmesh.ops.delete(bm,geom=invalid,context='FACES_ONLY')
 loose=[v for v in bm.verts if not v.link_faces]
 if loose:bmesh.ops.delete(bm,geom=loose,context='VERTS')
 bm.to_mesh(o.data);bm.free();o.data.update()
tris=0
for o in objects:o.data.calc_loop_triangles();tris+=len(o.data.loop_triangles)
name=f'{ID}_FP_SHELTER_{TIER}';meta=dict(id=ID,tier=TIER,triangles=tris,dimensions_blender_m=list(S['dims']),source_sha256=sha,texture_cap=n,exterior_only=True,parts=len(objects),actual_leaf_count=(int(count*.66)+int(count*.34)) if ID=='BLD-000001' else 0)
if rank==0:bpy.ops.wm.save_as_mainfile(filepath=str(OUT/(name+'.blend')))
else:
 bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),export_format='GLB',export_extras=True,export_yup=True,export_animations=False);meta['bytes']=(OUT/(name+'.glb')).stat().st_size
(OUT/(name+'.json')).write_text(json.dumps(meta,indent=2)+'\n');print('SHELTER_BUILD',json.dumps(meta),flush=True)
