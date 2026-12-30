"""Five source-matched historical lighting props with lit/off states. No real flame systems,
new buildings, gameplay mechanics or city-builder replacement."""
import bpy,bmesh,math,sys,json,hashlib
from pathlib import Path
from mathutils import Vector,Matrix
import numpy as np
from PIL import Image
ROOT=Path(__file__).resolve().parent;OUT=ROOT/'candidates';OUT.mkdir(exist_ok=True)
# Exact original glTF Y-up bounds converted to authoring Z-up. All floor
# offsets corrected while preserving original horizontal source pivot.
SPEC={
 'LGT-000007':dict(name='Covered ember carrier',lo=(-.162500918,-.158,0),hi=(.162500918,.158,.42397642),ground=.01),
 'LGT-000008':dict(name='Fat-burning stone lamp',lo=(-.112,-.0896,0),hi=(.112,.0896,.07879038),ground=.008,flame_lo=(.023831192,-.014,.068),flame_hi=(.067831188,.014,.153)),
 'LGT-000009':dict(name='Shell oil lamp',lo=(-.105553828,-.073707953,0),hi=(.105553828,.08588,.056561336),ground=.00756,flame_lo=(.05731643,-.014,.04744),flame_hi=(.093316428,.014,.12244)),
 'LGT-000013':dict(name='Clay wick lamp',lo=(-.085,-.085,0),hi=(.136381656,.085,.075992894),ground=-.0038173534,flame_lo=(.115187734,-.013,.0648173534),flame_hi=(.149187729,.013,.1378173534)),
 'LGT-000014':dict(name='Bronze oil lamp',lo=(-.135568798,-.05822,0),hi=(.148857504,.05822,.152187021),ground=-.00460536964,flame_lo=(.125831187,-.016,.0706053696),flame_hi=(.169831187,.016,.161605373))}
ID,TIER=sys.argv[sys.argv.index('--')+1:sys.argv.index('--')+3];S=SPEC[ID];rank={'MASTER':0,'R0':1,'R1':2,'R2':3}[TIER]
sha='18648f911c1e99426d1a4b9224b1f9111d58dc6b11d77bca02a3216f34b2e70b';assert hashlib.sha256((ROOT/'source_original'/'Lighting_Primitive_001.glb').read_bytes()).hexdigest()==sha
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
 elif kind=='clay':
  turn=np.sin((v+.004*np.sin(u*math.tau*3))*math.tau*24)*.8
  field=.38*broad+.52*medium+.75*fine+.19*white+turn
  delta=field*4.5+broad*3.4;rough=np.clip(.77+field*.025,.58,.92);strength=.12
 elif kind=='shell':
  ridge=.66*np.cos(u*math.tau*18+.12*np.sin(v*math.tau*3))+.23*np.cos(u*math.tau*36)
  field=ridge*(.22+.52*v)+.35*medium+.24*fine
  delta=field*6+broad*2;rough=np.clip(.33+field*.028,.23,.47);strength=.11
 elif kind=='bronze':
  patina=np.clip(noise(35,40)-.2,0,2)
  field=.36*broad+.5*medium+.53*fine+.2*white
  delta=field*4.1-patina*9.;rough=np.clip(.50+.05*field+.07*patina,.32,.74);strength=.13
 elif kind=='stone':
  field=broad*.8+medium*.9+fine*.4;delta=field*6+broad*2.;rough=.85+field*.02;strength=.18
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
# Separate historical materials preserve original source colors and identity.
wick=material('Charred dark fibre detail',(51,44,37),'rope')
if ID=='LGT-000007':
 clay=material('Weathered warm terracotta',(166,96,63),'clay');lid=material('Sooted dark ceramic cover',(65,58,53),'clay')
 bark=material('Pale worn timber carrying loop',(172,141,99),'bark')
 dark=material('Dark recessed ceramic apertures',(43,31,25),'clay')
elif ID=='LGT-000008':
 stone=material('Carved pale gray limestone',(171,166,151),'stone')
elif ID=='LGT-000009':
 shellmat=material('Natural pearl ivory shell',(197,185,166),'shell')
elif ID=='LGT-000013':
 clay=material('Fired salmon clay lamp',(185,112,82),'clay')
 dark=material('Dark clay spout accent',(117,71,49),'clay')
else:
 bronze=material('Dull antique bronze warm brown',(149,96,56),'bronze');bronze.node_tree.nodes.get('Principled BSDF').inputs['Metallic'].default_value=.78
 patina=material('Green weathered bronze patina',(86,127,106),'bronze');patina.node_tree.nodes.get('Principled BSDF').inputs['Metallic'].default_value=.34
 dark=material('Dark antiqued bronze rim',(94,68,45),'bronze');dark.node_tree.nodes.get('Principled BSDF').inputs['Metallic'].default_value=.68
def solid_glow(name,base,emit,strength):
 m=bpy.data.materials.new(name);m.use_nodes=True;p=m.node_tree.nodes.get('Principled BSDF')
 p.inputs['Base Color'].default_value=(*base,1);p.inputs['Roughness'].default_value=.8
 p.inputs['Emission Color'].default_value=(*emit,1);p.inputs['Emission Strength'].default_value=strength
 return m
slot_off=solid_glow('Recessed off apertures',(.025,.014,.009),(.0,.0,.0),0)
slot_lit=solid_glow('Subtle amber decorative aperture emission',(.31,.055,.012),(1.,.14,.018),1.55)
slot_ob=None
def lathe_ellipse(name,c,rx,ry,profile,mat,seg=None,rough_edge=0.0,cap0=False,cap1=False):
 N=seg or (112,56,28,14)[rank];v=[];f=[];uv=[]
 for k,(rad,z) in enumerate(profile):
  for i in range(N):
   a=math.tau*i/N;r=rad*(1+rough_edge*(.48*math.sin(5*a+k*.17)+.35*math.sin(11*a+k*.23)))
   dz=rough_edge*.015*math.sin(a*7+k*.38)
   v.append((c[0]+rx*r*math.cos(a),c[1]+ry*r*math.sin(a),c[2]+z+dz))
 for k in range(len(profile)-1):
  for i in range(N):
   j=(i+1)%N;f.append((k*N+i,k*N+j,(k+1)*N+j,(k+1)*N+i));uv.append(((i/N,k/(len(profile)-1)),((i+1)/N,k/(len(profile)-1)),((i+1)/N,(k+1)/(len(profile)-1)),(i/N,(k+1)/(len(profile)-1))))
 for k,rev in((0,True),(len(profile)-1,False)):
  if (k==0 and cap0)or(k>0 and cap1):
   ids=list(range(N));ids=ids[::-1] if rev else ids
   f.append(tuple(k*N+i for i in ids));uv.append(tuple((.5+.5*math.cos(math.tau*i/N),.5+.5*math.sin(math.tau*i/N)) for i in ids))
 return objmesh(name,v,f,uv,mat,True,True)
def bowl(name,c,rx,ry,h,mat,irregular=.015):
 # Actual closed solid bowl with separate outer surface and inner concavity,
 # rounded lip, protected center; geometry only, no real-world function.
 profile=[(.24,0),(.43,.025*h),(.65,.18*h),(.86,.48*h),(.98,.82*h),(1.0,.96*h),(.965,h),(.90,.96*h),(.83,.77*h),(.62,.45*h),(.35,.27*h),(.18,.24*h)]
 if rank==3:profile=[(.27,0),(.72,.30*h),(1,.89*h),(.93,h),(.80,.68*h),(.25,.25*h)]
 return lathe_ellipse(name,c,rx,ry,profile,mat,rough_edge=irregular,cap0=True,cap1=True)
def wick_shape(a,b):
 # Inert sculpted dark wick-shaped stock detail, identical lit/off.
 return tube('Dark wick-shaped scenic detail',[a,b],[.008,.006],wick,segments=(12,8,6,5)[rank])
def ember_carrier():
 global slot_ob
 N=(96,48,32,16)[rank];rx=.156;ry=.151
 profile=[(.77,.0),(.86,.015),(.94,.048),(.99,.10),(1.00,.177),(1.00,.201),(.94,.238),(.82,.272),(.77,.28)]
 if rank==3:profile=[(.78,.0),(.97,.04),(1,.177),(1,.201),(.85,.26),(.77,.28)]
 v=[];f=[];uv=[];gap_faces=[]
 for k,(rad,z) in enumerate(profile):
  for i in range(N):
   a=math.tau*i/N;rr=rad*(1+.014*math.sin(a*5+k*.12))
   v.append((rx*rr*math.cos(a),ry*rr*math.sin(a),z))
 for k in range(len(profile)-1):
  band=(abs(profile[k][1]-.177)<1e-6 and abs(profile[k+1][1]-.201)<1e-6)
  for i in range(N):
   j=(i+1)%N;face=(k*N+i,k*N+j,(k+1)*N+j,(k+1)*N+i)
   mid=(i+.5)*math.tau/N;target=abs(math.sin(mid*3))
   # Six decorative inset panel shapes, no real combustion simulation.
   hole=band and target<(.38 if rank<=1 else .56)
   if hole:gap_faces.append(face);continue
   f.append(face);uv.append(((i/N,k/(len(profile)-1)),((i+1)/N,k/(len(profile)-1)),((i+1)/N,(k+1)/(len(profile)-1)),(i/N,(k+1)/(len(profile)-1))))
 f.append(tuple(reversed(range(N))));uv.append(tuple((.5+.5*math.cos(math.tau*i/N),.5+.5*math.sin(math.tau*i/N)) for i in reversed(range(N))))
 f.append(tuple((len(profile)-1)*N+i for i in range(N)));uv.append(tuple((.5+.5*math.cos(math.tau*i/N),.5+.5*math.sin(math.tau*i/N)) for i in range(N)))
 objmesh('Terracotta carrier body with decorative recessed panels',v,f,uv,clay,True,False)
 # The identical inset meshes use only a material-state swap, lit/off.
 sv=[];sf=[];su=[]
 for face in gap_faces:
  k=len(sv)
  for idx in face:
   x,y,z=v[idx];sv.append((x*.965,y*.965,z))
  sf.append((k,k+1,k+2,k+3));su.append(((0,0),(1,0),(1,1),(0,1)))
 slot_ob=objmesh('Recessed decorative ember panels',sv,sf,su,slot_off,False,False)
 # Separate dark closed cover with softened domed top and rim.
 lathe_ellipse('Closed dark ceramic lid',(0,0,.271),.128,.124,[(.97,0),(1.04,.008),(1.025,.021),(.90,.037),(.54,.049),(.17,.052)],lid,rough_edge=.009,cap0=True,cap1=True)
 # Handle arches up over the source lid, using anatomically plausible curved wood art.
 pts=[]
 for i in range((25,17,11,7)[rank]):
  t=i/((25,17,11,7)[rank]-1);a=math.pi*t
  pts.append((-.151*math.cos(a),0,.246+.173*math.sin(a)))
 tube('Curved pale timber carry loop',pts,[.013]*len(pts),bark,segments=(12,8,6,5)[rank])
 for x in(-.148,.148):
  lathe_ellipse('Ceramic handle mounting accent',(x,0,.246),.014,.017,[(.9,0),(1.0,.009),(.83,.017)],clay,seg=12,cap0=True,cap1=True)
def stone_lamp():
 bowl('Carved rough oval shallow stone saucer',(0,0,0),.112,.0896,.060,stone,.040)
 wick_shape((.008,0,.029),(.048,0,.075))
def shell_lamp():
 # Natural scallop-like fluted shell, not another lathed stone bowl.
 N=(112,64,32,16)[rank];M=(19,13,8,4)[rank];vs=[];faces=[];uv=[];rx=.1055;ry=.0797
 def point(i,j,outer):
  a=math.tau*i/N;t=(j+.25)/(M+.25)
  # Eccentric fan, asymmetric rim and radial scallop ribs.
  lobe=(16,12,8,5)[rank];flutes=(.023*math.cos(a*lobe)+.007*math.cos(a*2*lobe))*(t**1.15)
  elong=1+.075*math.cos(a)+.027*math.sin(a*3)
  x=rx*t*(1+flutes)*math.cos(a)*elong;y=ry*t*(1+flutes)*math.sin(a)*(1-.045*math.cos(a))
  z=.003+.043*(t**1.9)+ .0028*(t**1.4)*math.cos(a*lobe)+.005*t*t*math.sin(a*3+.6)
  if not outer:z+=.006*(1-.35*t)
  return (x,y,z)
 # Two actual closed surfaces and a rim; nonzero first rings prevent apex degeneracy.
 for outer in(True,False):
  for j in range(M+1):
   for i in range(N):vs.append(point(i,j,outer))
  k=len(vs);vs.append((0,0,.003 if outer else .009))
  base=k-(M+1)*N
  for j in range(M):
   for i in range(N):
    ii=(i+1)%N;f=(base+j*N+i,base+j*N+ii,base+(j+1)*N+ii,base+(j+1)*N+i)
    faces.append(f if outer else f[::-1]);uv.append(((i/N,j/M),((i+1)/N,j/M),((i+1)/N,(j+1)/M),(i/N,(j+1)/M)))
  for i in range(N):
   ii=(i+1)%N;f=(k,base+i,base+ii);faces.append(f[::-1] if outer else f);uv.append(((.5,0),(i/N,0),((i+1)/N,0)))
 B=(M+1)*N+1
 for i in range(N):
  j=(i+1)%N;a=M*N+i;b=M*N+j
  faces.append((a,b,B+b,B+a));uv.append(((i/N,1),((i+1)/N,1),((i+1)/N,.98),(i/N,.98)))
 objmesh('Asymmetric fluted pearl shell lamp',vs,faces,uv,shellmat,True,True)
 wick_shape((.039,0,.023),(.076,0,.049))
def spout(name,x0,x1,z0,z1,w0,w1,material):
 N=(14,9,6,4)[rank];v=[];faces=[];uv=[]
 cross=[(-.72,-.023),(.72,-.023),(.93,-.014),(1,.004),(.86,.017),(.52,.011),(0,-.005),(-.52,.011),(-.86,.017),(-1,.004),(-.93,-.014)]
 if rank==3:cross=[(-.70,-.022),(.70,-.022),(1,.004),(.70,.015),(0,-.005),(-.70,.015),(-1,.004)]
 K=len(cross)
 # Sculpted decorative tapered curved spout, with rounded lateral edges rather than a box.
 for i in range(N):
  t=i/(N-1);x=x0+(x1-x0)*t;w=w0+(w1-w0)*t;zz=z0+(z1-z0)*t
  for yy,dz in cross:v.append((x,w*yy,zz+dz))
 for i in range(N-1):
  for k in range(K):
   j=(k+1)%K;a=i*K+k;b=i*K+j;c=(i+1)*K+j;d=(i+1)*K+k
   faces.append((a,b,c,d));uv.append(((i/(N-1),k/K),(i/(N-1),(k+1)/K),((i+1)/(N-1),(k+1)/K),((i+1)/(N-1),k/K)))
 faces.append(tuple(reversed(range(K))));uv.append(tuple((.5+.5*math.cos(math.tau*i/K),.5+.5*math.sin(math.tau*i/K)) for i in reversed(range(K))))
 faces.append(tuple((N-1)*K+i for i in range(K)));uv.append(tuple((.5+.5*math.cos(math.tau*i/K),.5+.5*math.sin(math.tau*i/K)) for i in range(K)))
 objmesh(name,v,faces,uv,material,True,True)
def clay_lamp():
 bowl('Hand-shaped fired-clay shallow reservoir',(0,0,.0),.085,.085,.063,clay,.018)
 spout('Integrated fired clay spout accent',.063,.136,.028,.052,.031,.023,clay)
 wick_shape((.116,0,.055),(.130,0,.073))
def bronze_lamp():
 bowl('Rounded elongated cast bronze reservoir',(-.005,0,0),.078,.058,.064,bronze,.010)
 spout('Patinated elongated bronze nozzle',.057,.148,.024,.052,.027,.019,patina)
 wick_shape((.132,0,.052),(.145,0,.076))
 # Curved original left-side high carry loop, separate rounded cast art.
 # Both ends of the original carry loop join the vessel. Three smooth
 # scenic cubic sections avoid the disconnected C-loop artifact seen
 # in the first visual check.
 seg=(12,8,5,3)[rank];pts=[]
 curves=[((-.069,0,.042),(-.105,0,.043),(-.139,0,.075),(-.135,0,.101)),
         ((-.135,0,.101),(-.140,0,.128),(-.128,0,.154),(-.103,0,.149)),
         ((-.103,0,.149),(-.074,0,.156),(-.060,0,.106),(-.067,0,.067))]
 for k,curve in enumerate(curves):
  A,B,C,D=[Vector(v) for v in curve]
  for i in range(seg+1):
   if k>0 and i==0:continue
   t=i/seg;u=1-t
   pts.append(tuple(A*u**3+B*(3*u*u*t)+C*(3*u*t*t)+D*t**3))
 tube('Curved antique bronze handle',pts,[.0065]*len(pts),bronze,segments=(12,8,6,5)[rank])
for_id={'LGT-000007':ember_carrier,'LGT-000008':stone_lamp,'LGT-000009':shell_lamp,'LGT-000013':clay_lamp,'LGT-000014':bronze_lamp};for_id[ID]()
# Correct exact original base bounds while preserving source horizontal pivot.
bpy.context.view_layer.update();V=[o.matrix_world@v.co for o in objects for v in o.data.vertices]
lo=Vector(tuple(min(v[i] for v in V) for i in range(3)));hi=Vector(tuple(max(v[i] for v in V) for i in range(3)))
tlo=Vector(S['lo']);thi=Vector(S['hi']);scale=Vector(tuple((thi[i]-tlo[i])/(hi[i]-lo[i]) for i in range(3)))
for ob in objects:
 M=ob.matrix_world.copy()
 for v in ob.data.vertices:
  p=M@v.co;v.co=Vector(tuple((p[i]-lo[i])*scale[i]+tlo[i] for i in range(3)))
 ob.matrix_world=Matrix.Identity(4);ob.data.update()
# Base authoring is shared, so lit/off position can never be independently shifted.
base_objects=list(objects)
def clean_mesh(ob):
 bm=bmesh.new();bm.from_mesh(ob.data);bmesh.ops.triangulate(bm,faces=list(bm.faces))
 invalid=[f for f in bm.faces if f.calc_area()<1e-12]
 if invalid:bmesh.ops.delete(bm,geom=invalid,context='FACES_ONLY')
 loose=[v for v in bm.verts if not v.link_faces]
 if loose:bmesh.ops.delete(bm,geom=loose,context='VERTS')
 bm.to_mesh(ob.data);bm.free();ob.data.update()
if rank:
 bpy.ops.object.select_all(action='DESELECT')
 for ob in base_objects:ob.select_set(True)
 bpy.context.view_layer.objects.active=base_objects[0];bpy.ops.object.join();body=bpy.context.object;body.name=f'{ID}_FP_LIGHT_{TIER}_Body';body['canonical_visual_id']=ID;body['tier']=TIER;body['role']='body'
 clean_mesh(body);base_objects=[body];objects=[body]
def flame_material():
 texpx=(256,128,64,32)[rank];u,v=np.meshgrid(np.linspace(0,1,texpx),np.linspace(0,1,texpx))
 # Decorative warm flame gradient, emission surface only. No dynamic lights.
 stops=np.array([[.00,.90,.19,.025],[.18,1.,.43,.07],[.48,1.,.76,.27],[.75,1.,.92,.63],[1.,1.,.94,.73]])
 col=np.stack([np.interp(v,stops[:,0],stops[:,k]) for k in(1,2,3)],axis=-1)
 col*=1+.027*np.sin(u[:,:,None]*math.tau*3+v[:,:,None]*13)
 img=Image.fromarray(np.clip(np.flipud(col)*255,0,255).astype(np.uint8),'RGB');path=OUT/f'{ID}_{TIER}_FlameGradient.png';img.save(path)
 m=bpy.data.materials.new('Warm decorative emissive flame surface');m.use_nodes=True;nt=m.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.8
 t=nt.nodes.new('ShaderNodeTexImage');t.image=bpy.data.images.load(str(path));t.image.colorspace_settings.name='sRGB';t.image.pack()
 nt.links.new(t.outputs['Color'],bs.inputs['Base Color']);nt.links.new(t.outputs['Color'],bs.inputs['Emission Color']);bs.inputs['Emission Strength'].default_value=1.45
 return m
def make_flame():
 mat=flame_material();N=(32,20,12,8)[rank];levels=(21,13,8,5)[rank];vs=[];fs=[];uv=[]
 # Curved, organic teardrop rather than a cone, with slight twisted asymmetric shape.
 for j in range(levels):
  t=j/(levels-1);rad=.045+.955*math.sin(math.pi*t)**.82*(1-.40*t)
  if j==0 or j==levels-1:rad=.035
  for i in range(N):
   a=math.tau*i/N;cx=.24*t*t+.055*math.sin(t*math.pi*2);cy=.055*math.sin(t*math.pi)
   rr=rad*(1+.075*math.sin(3*a+t*math.tau))
   vs.append((cx+rr*math.cos(a),cy+rr*.73*math.sin(a),t))
 for j in range(levels-1):
  for i in range(N):
   ii=(i+1)%N;fs.append((j*N+i,j*N+ii,(j+1)*N+ii,(j+1)*N+i));uv.append(((i/N,j/(levels-1)),((i+1)/N,j/(levels-1)),((i+1)/N,(j+1)/(levels-1)),(i/N,(j+1)/(levels-1))))
 for k,rev in((0,True),(levels-1,False)):
  ids=list(range(N));ids=ids[::-1] if rev else ids;fs.append(tuple(k*N+i for i in ids));uv.append(tuple((i/N,k/(levels-1)) for i in ids))
 lo=np.min(vs,0);hi=np.max(vs,0);destlo=np.array(S['flame_lo']);desthi=np.array(S['flame_hi'])
 vs=((np.array(vs)-lo)/(hi-lo)*(desthi-destlo)+destlo).tolist()
 ob=objmesh(f'{ID}_FP_LIGHT_{TIER}_DecorativeFlame',vs,fs,uv,mat,True,True);ob['role']='decorative_flame';ob['canonical_visual_id']=ID;ob['tier']=TIER
 if rank:clean_mesh(ob)
 return ob
def save_state(state):
 name=f'{ID}_FP_LIGHT_{TIER}_{state}'
 for ob in objects:ob['state']=state;ob['exterior_only']=True
 tris=0
 for ob in objects:ob.data.calc_loop_triangles();tris+=len(ob.data.loop_triangles)
 rec=dict(id=ID,tier=TIER,state=state,triangles=tris,source_sha256=sha,texture_cap=n,exterior_only=True,body_bounds_m=[S['lo'],S['hi']],dynamic_light_nodes=0,emissive_surface_only=state=='lit',parts=len(objects))
 if rank==0:
  bpy.context.preferences.filepaths.save_version=0;bpy.ops.wm.save_as_mainfile(filepath=str(OUT/(name+'.blend')),compress=True)
 else:
  bpy.ops.object.select_all(action='DESELECT')
  for ob in objects:ob.select_set(True)
  bpy.context.view_layer.objects.active=objects[0]
  bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),export_format='GLB',use_selection=True,export_extras=True,export_yup=True,export_animations=False,export_lights=False)
  rec['bytes']=(OUT/(name+'.glb')).stat().st_size
 (OUT/(name+'.json')).write_text(json.dumps(rec,indent=2)+'\n');print('LIGHTING_BUILD',json.dumps(rec),flush=True)
save_state('off')
if ID=='LGT-000007':
 # Substitute only decorative slot material. The geometry is identical.
 for ob in objects:
  for i,mat in enumerate(ob.data.materials):
   if mat==slot_off:ob.data.materials[i]=slot_lit
else:make_flame()
save_state('lit')
