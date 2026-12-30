"""Four source-matched historical domestic water utility exteriors. No explorable interior,
new buildings, gameplay mechanics or city-builder replacement."""
import bpy,bmesh,math,sys,json,hashlib
from pathlib import Path
from mathutils import Vector,Matrix
import numpy as np
from PIL import Image
ROOT=Path(__file__).resolve().parent;OUT=ROOT/'candidates';OUT.mkdir(exist_ok=True)
SPEC={
 'HUT-000037':dict(name='Clay water jar',dims=(.5623897314,.5397608876,.7840000391)),
 'HUT-000055':dict(name='Hearth-heated water kettle',dims=(.4922529757,.4090130329,.5312145352)),
 'HUT-000058':dict(name='Gravity roof header tank',dims=(1.1491199732,.8733266592,1.1832499504)),
 'HUT-000060':dict(name='Manual water lift pump',dims=(.4509709775,.26,.9071971774))}
ID,TIER=sys.argv[sys.argv.index('--')+1:sys.argv.index('--')+3];S=SPEC[ID];rank={'MASTER':0,'R0':1,'R1':2,'R2':3}[TIER]
sha='317f1eba8ad53402321139b27ce2061ba44391601550e3ce437cf09991efed61';assert hashlib.sha256((ROOT/'source_original'/'Household_Water_Utility_002.glb').read_bytes()).hexdigest()==sha
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
R=np.random.default_rng(int(ID[-6:])+20261230);n=(1024,512,256,128)[rank];objects=[];handle_parts=[];handle_pivot=None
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
 elif kind=='clay':
  turn=.75*np.sin((v+.003*np.sin(u*math.tau*2))*math.tau*27)
  field=.38*broad+.46*medium+.7*fine+.2*white+turn;delta=field*4.4+broad*3.2;rough=np.clip(.77+field*.025,.57,.93);strength=.13
 elif kind=='soot':
  field=.45*broad+.45*medium+.6*fine+.28*white;delta=field*4.0;rough=np.clip(.79+field*.033,.55,.92);strength=.11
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
if ID=='HUT-000037':
 clay=material('Warm fired terracotta',(166,98,66),'clay');inside=material('Dark inner terracotta',(132,77,53),'clay')
elif ID=='HUT-000055':
 iron=material('Soot-dark weathered kettle iron',(72,77,76),'soot');steel=material('Dull kettle iron handle and cover',(115,124,121),'metal')
 steel.node_tree.nodes.get('Principled BSDF').inputs['Metallic'].default_value=.77;iron.node_tree.nodes.get('Principled BSDF').inputs['Metallic'].default_value=.45
else:
 paint=material('Sage gray painted exterior metal',(118,146,136),'paint');steel=material('Dull galvanized metal fittings',(112,123,120),'metal')
 steel.node_tree.nodes.get('Principled BSDF').inputs['Metallic'].default_value=.76
 stone=material('Gray mineral pedestal',(173,170,155),'stone')
def cubic_path(curves,count):
 points=[]
 for k,curve in enumerate(curves):
  A,B,C,D=[Vector(v) for v in curve]
  for i in range(count+1):
   if k>0 and i==0:continue
   t=i/count;q=1-t;points.append(tuple(A*q**3+B*(3*q*q*t)+C*(3*q*t*t)+D*t**3))
 return points
def pipe_shell(name,points,outer,inner,mat,seg=None):
 # Decorative annular spout geometry, genuinely open ends, no actual fluid simulation.
 N=seg or (24,16,10,7)[rank];p=[Vector(v) for v in points];v=[];f=[];uv=[]
 for rr in (outer,inner):
  for i,c in enumerate(p):
   axis=(p[min(i+1,len(p)-1)]-p[max(0,i-1)]).normalized();ref=Vector((0,1,0)) if abs(axis.y)<.9 else Vector((1,0,0));a=axis.cross(ref).normalized();b=axis.cross(a).normalized()
   for j in range(N):
    t=j*math.tau/N;v.append(tuple(c+float(rr[i])*(math.cos(t)*a+math.sin(t)*b)))
 L=len(p);B=L*N
 for side in (0,1):
  for i in range(L-1):
   for j in range(N):
    k=(j+1)%N;face=(side*B+i*N+j,side*B+i*N+k,side*B+(i+1)*N+k,side*B+(i+1)*N+j)
    f.append(face if side==0 else face[::-1]);uv.append(((i/(L-1),j/N),(i/(L-1),(j+1)/N),((i+1)/(L-1),(j+1)/N),((i+1)/(L-1),j/N)))
 for i in (0,L-1):
  for j in range(N):
   k=(j+1)%N;a=i*N+j;b=i*N+k;f.append((a,b,B+b,B+a));uv.append(((0,0),(1,0),(1,1),(0,1)))
 return objmesh(name,v,f,uv,mat,True,True)
def jar():
 # Source silhouette: tall ovoid fired clay jar, narrow open neck, two real
 # continuous shoulder carry handles. Actual deep empty cavity, no fake lid.
 profile=[(.15,.0),(.166,.012),(.202,.078),(.244,.171),(.268,.28),(.277,.38),(.263,.49),(.218,.588),(.146,.675),(.115,.716),(.129,.735),(.139,.76),(.130,.781),(.105,.781),(.098,.748),(.091,.718),(.12,.675),(.185,.59),(.236,.49),(.247,.38),(.239,.28),(.216,.17),(.175,.064),(.14,.025)]
 if rank==3:profile=[(.15,0),(.215,.12),(.277,.38),(.218,.58),(.11,.716),(.139,.76),(.13,.78),(.099,.75),(.096,.714),(.18,.59),(.244,.38),(.16,.04)]
 lathe('Hollow hand-shaped terracotta water jar',(0,0,0),profile,clay,segments=(128,64,32,16)[rank],cap_start=True,cap_end=True,dent=.010)
 for side in(-1,1):
  pts=cubic_path([((side*.110,0,.68),(side*.205,0,.675),(side*.275,0,.62),(side*.277,0,.555)),((side*.277,0,.555),(side*.275,0,.52),(side*.258,0,.51),(side*.238,0,.50))],(24,12,6,3)[rank])
  tube('Attached solid clay loop handle',pts,[.020]*len(pts),clay,segments=(12,8,6,5)[rank])
def kettle():
 profile=[(.122,0),(.15,.015),(.179,.05),(.202,.105),(.205,.175),(.187,.24),(.151,.298),(.133,.316),(.131,.330),(.125,.337)]
 lathe('Soot-dark rounded kettle body',(0,0,0),profile,iron,segments=(96,48,28,14)[rank],cap_start=True,cap_end=True,dent=.017)
 lathe('Separately covered kettle lid',(0,0,.331),[(.13,0),(.148,.008),(.147,.021),(.118,.037),(.044,.047)],steel,segments=(80,40,20,12)[rank],cap_start=True,cap_end=True)
 lathe('Small rounded lid grip',(0,0,.379),[(.018,0),(.025,.008),(.023,.022),(.008,.025)],steel,segments=(32,18,12,8)[rank],cap_start=True,cap_end=True)
 # Curved spout and truly open tip, no actual water flow simulation.
 pp=cubic_path([((.17,0,.159),(.235,0,.174),(.248,0,.268),(.272,0,.335))],(22,14,7,4)[rank])
 rates=np.linspace(.041,.024,len(pp));pipe_shell('Hollow curved kettle spout',pp,rates,rates*.71,iron)
 # Actual separate high handle joins both shoulders.
 pp=[(-.195*math.cos(math.pi*t),0,.283+.235*math.sin(math.pi*t)) for t in np.linspace(0,1,(36,20,12,7)[rank])]
 tube('Continuous raised iron carry handle',pp,[.0105]*len(pp),steel,segments=(12,8,6,5)[rank])
 for x in(-.193,.193):
  lathe('Kettle handle shoulder boss',(x,0,.274),[(.018,0),(.02,.014),(.018,.024)],steel,segments=10,cap_start=True,cap_end=True)
def tank():
 # Matching source rectangular sage tank on elevated four-legged frame,
 # cap, rolled banding and scenic exterior pipes. Not engineering drawings.
 for x in(-.45,.45):
  for y in(-.31,.31):
   box('Steel header tank support leg',(x,y,.24),(.105,.105,.48),steel,.008)
   box('Flat welded foot plate',(x,y,.025),(.15,.15,.05),steel,.006)
 for y in(-.31,.31):
  box('Raised transverse support rail',(0,y,.17),(1.0,.07,.07),steel,.006)
 for x in(-.45,.45):
  box('Frame end rail',(x,0,.18),(.07,.68,.07),steel,.006)
 box('Rectangular sage tank body',(0,0,.78),(1.045,.79,.62),paint,.035)
 box('Tank lower folded edge rail',(0,0,.50),(1.10,.84,.067),steel,.014)
 box('Pale closed top cover',(0,0,1.115),(1.145,.873,.070),steel,.023)
 for y in(-.40,.40):
  for z in(.66,.75):box('Rolled tank horizontal body seam',(0,y,z),(1.045,.027,.025),steel,.010)
 for x in(-.36,.36):
  if rank<2:
   for z in(.54,1.065):
    lathe('Small exposed tank seam fastener',(x,-.408,z),[(.010,0),(.010,.009)],steel,segments=8,cap_start=True,cap_end=True)
 # One scenic external downpipe and elbow exactly in the source position family.
 pp=cubic_path([((.28,-.412,.747),(.28,-.48,.744),(.28,-.469,.64),(.28,-.46,.59)),((.28,-.46,.59),(.28,-.46,.42),(.28,-.46,.19),(.28,-.46,.07))],(12,7,4,3)[rank])
 pipe_shell('Open external water downpipe art',pp,[.027]*len(pp),[.016]*len(pp),steel)
def pump():
 global handle_pivot,handle_parts
 box('Mineral square pump pedestal',(0,0,.043),(.26,.26,.086),stone,.018)
 profile=[(.073,.0),(.079,.015),(.077,.06),(.067,.16),(.056,.52),(.056,.66),(.060,.73),(.054,.755),(.042,.772)]
 lathe('Tapered sage cast pump body',(0,0,.075),profile,paint,segments=(80,40,24,12)[rank],cap_start=True,cap_end=True)
 lathe('Cast pump foot rim',(0,0,.085),[(.083,0),(.086,.014),(.081,.027)],steel,segments=(48,24,14,8)[rank],cap_start=True,cap_end=True)
 lathe('Rounded upper pump collar',(0,0,.794),[(.061,0),(.064,.012),(.057,.027),(.031,.032)],paint,segments=(48,24,14,8)[rank],cap_start=True,cap_end=True)
 # Exterior hollow downward-curved spout, source silhouette preserved.
 pp=cubic_path([((.055,0,.64),(.126,0,.663),(.155,0,.606),(.182,0,.528)),((.182,0,.528),(.194,0,.492),(.198,0,.466),(.198,0,.440))],(12,8,5,3)[rank])
 pipe_shell('Sculpted hollow pump spout',pp,[.023]*len(pp),[.015]*len(pp),paint)
 # Separate original handle and pivot for future visual movement; no pump physics.
 handle_pivot=Vector((-.024,0,.806))
 pp=cubic_path([((-.024,0,.806),(-.073,0,.836),(-.124,0,.888),(-.153,0,.89)),((-.153,0,.89),(-.174,0,.837),(-.187,0,.779),(-.204,0,.720))],(14,8,5,3)[rank])
 handle_parts.append(tube('Separate curved pump handle',pp,[.012]*len(pp),steel,segments=(12,8,6,5)[rank]))
 handle_parts.append(tube('Dark rounded grip',[(-.185,0,.766),(-.204,0,.72)],[.021,.021],steel,segments=(12,8,6,5)[rank]))
 box('Cast handle support lug',(-.043,0,.807),(.056,.061,.051),paint,.009)
for_id={'HUT-000037':jar,'HUT-000055':kettle,'HUT-000058':tank,'HUT-000060':pump};for_id[ID]()
bpy.context.view_layer.update();V=[o.matrix_world@v.co for o in objects for v in o.data.vertices]
lo=Vector(tuple(min(v[i] for v in V) for i in range(3)));hi=Vector(tuple(max(v[i] for v in V) for i in range(3)));target=Vector(S['dims']);scale=Vector(tuple(target[i]/(hi[i]-lo[i]) for i in range(3)));mid=(lo+hi)/2;offset=Vector((mid.x,mid.y,lo.z))
def map_point(p):return Vector(tuple((p[i]-offset[i])*scale[i] for i in range(3)))
for o in objects:
 M=o.matrix_world.copy()
 for v in o.data.vertices:v.co=map_point(M@v.co)
 o.matrix_world=Matrix.Identity(4);o.data.update()
if handle_pivot is not None:
 # Stable exact semantic hinge pivot shared across every LOD; world geometry
 # stays unchanged; only the separable handle's local origin is normalized.
 handle_pivot=Vector((-.023688282817602158,0,.8132967352867126))
 if rank==0:
  anchor=bpy.data.objects.new(f'{ID}_FP_UTILITY_MASTER_HandlePivot',None);bpy.context.collection.objects.link(anchor);anchor.location=handle_pivot
  anchor['canonical_visual_id']=ID;anchor['role']='handle_pivot'
  for ob in handle_parts:
   mw=ob.matrix_world.copy();ob.parent=anchor;ob.matrix_world=mw
def clean(o):
 bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.triangulate(bm,faces=list(bm.faces));bad=[f for f in bm.faces if f.calc_area()<1e-11]
 if bad:bmesh.ops.delete(bm,geom=bad,context='FACES_ONLY')
 loose=[v for v in bm.verts if not v.link_faces]
 if loose:bmesh.ops.delete(bm,geom=loose,context='VERTS')
 bm.to_mesh(o.data);bm.free();o.data.update()
if rank:
 def join_group(objs,name,pivot=None):
  bpy.ops.object.select_all(action='DESELECT')
  for o in objs:o.select_set(True)
  bpy.context.view_layer.objects.active=objs[0];bpy.ops.object.join();o=bpy.context.object;o.name=name
  if pivot is not None:
   for v in o.data.vertices:v.co-=pivot
   o.location=pivot
  o['canonical_visual_id']=ID;o['tier']=TIER;o['exterior_only']=True;o['group']='handle' if pivot is not None else 'body';clean(o);return o
 a=join_group([o for o in objects if o not in handle_parts],f'{ID}_FP_UTILITY_{TIER}_Body')
 objects=[a] if not handle_parts else [a,join_group(handle_parts,f'{ID}_FP_UTILITY_{TIER}_Handle',handle_pivot)]
tris=0
for o in objects:o.data.calc_loop_triangles();tris+=len(o.data.loop_triangles);o['exterior_only']=True
name=f'{ID}_FP_UTILITY_{TIER}';meta=dict(id=ID,tier=TIER,triangles=tris,dimensions_blender_m=list(S['dims']),source_sha256=sha,texture_cap=n,exterior_only=True,parts=len(objects),handle_pivot_m=list(handle_pivot) if handle_pivot is not None else None)
if rank==0:
 bpy.context.preferences.filepaths.save_version=0;bpy.ops.wm.save_as_mainfile(filepath=str(OUT/(name+'.blend')),compress=True)
else:
 bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),export_format='GLB',export_extras=True,export_yup=True,export_animations=False);meta['bytes']=(OUT/(name+'.glb')).stat().st_size
(OUT/(name+'.json')).write_text(json.dumps(meta,indent=2)+'\n');print('UTILITY_BUILD',json.dumps(meta),flush=True)
