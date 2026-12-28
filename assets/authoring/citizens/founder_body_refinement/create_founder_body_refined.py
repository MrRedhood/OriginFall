"""Separate fully clothed founder body refinement; preserve published face source.
No identity, age, biological or simulation changes. R1 and clip bytes are grafted
unchanged by the packaging stage. Original authored head nodes remain untouched.
"""
import bpy,pathlib,sys,json,hashlib,math
from mathutils import Vector
ROOT=pathlib.Path(__file__).resolve().parents[4]
args=sys.argv[sys.argv.index('--')+1:];baseline=pathlib.Path(args[0]);selected=set(args[1:]);sys.path.insert(0,str(pathlib.Path(__file__).resolve().parent))
from body_spec import SPECS
face=json.loads((baseline/'docs/assets/founder_refinement_manifest.json').read_text());reg=json.loads((baseline/'world_generation/game/data/citizen_visual_registry.json').read_text());rows={r['id']:r for r in reg['archetypes']}
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def G(x,c,w):return math.exp(-((x-c)/w)**2)
def ss(a,b,x):
 t=max(0,min(1,(x-a)/(b-a)));return t*t*(3-2*t)
def project(p,a,b):
 d=b-a;t=max(0,min(1,(p-a).dot(d)/max(1e-9,d.length_squared)));return a+d*t,t
def weights(v,names):return {names[g.group]:g.weight for g in v.groups}
def make_maps(name):
 imgs={}
 for k in ('albedo','normal'):
  img=bpy.data.images.load(str(ROOT/'qa/weave'/name/(k+'.png')),check_existing=False);img.name=name+'_body_weave_'+k;img.colorspace_settings.name='Non-Color' if k=='normal' else 'sRGB';img.pack();imgs[k]=img
 return imgs
def clothmat(aid,label,old,imgs,strength,shade=1.):
 m=bpy.data.materials.new(aid+'_body_'+label+'_close');m.use_nodes=True;nd=m.node_tree.nodes;lk=m.node_tree.links
 src=old.node_tree.nodes['Principled BSDF'];rgba0=tuple(src.inputs['Base Color'].default_value);rgba=tuple(v*shade for v in rgba0[:3])+(rgba0[3],);m.diffuse_color=rgba
 bs=nd['Principled BSDF'];bs.inputs['Base Color'].default_value=rgba;bs.inputs['Roughness'].default_value=src.inputs['Roughness'].default_value;bs.inputs['Metallic'].default_value=0
 tex=nd.new('ShaderNodeTexImage');tex.name='Woven albedo';tex.image=imgs['albedo'];tex.extension='REPEAT';tex.location=(-600,110)
 # Multiplication preserves historical palette and runtime dye factor.
 mult=nd.new('ShaderNodeMixRGB');mult.blend_type='MULTIPLY';mult.inputs[0].default_value=1;mult.inputs[1].default_value=rgba;mult.location=(-230,110);lk.new(tex.outputs['Color'],mult.inputs[2]);lk.new(mult.outputs['Color'],bs.inputs['Base Color'])
 n=nd.new('ShaderNodeTexImage');n.name='Woven relief';n.image=imgs['normal'];n.extension='REPEAT';n.location=(-600,-100);nm=nd.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=strength;nm.location=(-230,-100);lk.new(n.outputs['Color'],nm.inputs['Color']);lk.new(nm.outputs['Normal'],bs.inputs['Normal'])
 return m

for rec in face['records']:
 name,aid=rec['founder'],rec['id']
 if selected and name not in selected:continue
 spec=SPECS[name];runtime=baseline/rec['repository_path'];source=baseline/rec['source'];assert sha(runtime)==rec['sha256'] and sha(source)==rec['source_sha256'],name
 bpy.ops.wm.open_mainfile(filepath=str(source));rig=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE');ob=bpy.data.objects[aid+'__R0'];me=ob.data;h=float(rows[aid]['height_m']);assert len(rig.data.bones)==18 and len(me.materials)==12
 if rig.animation_data:rig.animation_data.action=None
 rig.data.pose_position='REST'
 names={v.index:v.name for v in ob.vertex_groups};segments={}
 for side in ('.L','.R'):
  for bn in ('upper_arm','forearm','thigh','shin'):
   b=rig.data.bones[bn+side];segments[bn+side]=(b.head_local.copy(),b.tail_local.copy())
 shoulder=rig.data.bones['chest'].tail_local.z/h;sh=(abs(rig.data.bones['upper_arm.L'].head_local.x)+abs(rig.data.bones['upper_arm.R'].head_local.x))*.5
 # Material membership and exact face boundary from published editable source.
 mats=[set() for _ in me.vertices]
 for p in me.polygons:
  for vi in p.vertices:mats[vi].add(p.material_index)
 head={i for i,mm in enumerate(mats) if 11 in mm};assert all(mats[i]=={11} for i in head)
 before_head={i:tuple(me.vertices[i].co) for i in head};uv=me.uv_layers.active
 head_uvs={li:tuple(uv.data[li].uv) for p in me.polygons if p.material_index==11 for li in p.loop_indices}
 src_normal_head={i:tuple(me.vertices[i].normal) for i in head};oldpos=[v.co.copy() for v in me.vertices]
 W=[weights(v,names) for v in me.vertices]
 def arms(w):return sum(x for k,x in w.items() if k.startswith(('upper_arm','forearm','hand')))
 def torso_w(w):return sum(x for k,x in w.items() if k in ('pelvis','spine','chest','neck') or k.startswith('thigh'))
 hemz=min(oldpos[i].z/h for i,mm in enumerate(mats) if 0 in mm and arms(W[i])<.20)
 print('BODY_BASELINE',name,'height',h,'shoulder',shoulder,'hem',hemz,'head vertices',len(head),flush=True)
 cloth=set(i for i,mm in enumerate(mats) if mm.intersection({0,9}) and oldpos[i].z>.32*h)
 for i,v in enumerate(me.vertices):
  if i in head:continue
  p=oldpos[i];x,y,z=p;zr=z/h;mm=mats[i];w=W[i];aw=arms(w);tw=torso_w(w)
  is_tunic=i in cloth
  is_belt=(2 in mm or 7 in mm) and .43<zr<.67
  torso=ss(.22,.80,tw) if is_tunic else 1. if is_belt else 0.
  # Leave fitted collar and lower neck exactly aligned with original head.
  torso*=1-ss(.805,.825,zr)
  if torso>0:
   # Tailored shapes follow physical shoulder/waist/hip bands and individual
   # fabric drape, not separate anatomy under the tunic.
   sf=spec['shoulder']*G(zr,.78,.050)+spec['chest']*G(zr,.715,.067)+spec['waist']*G(zr,.566,.055)+spec['hip']*G(zr,.486,.052)+spec['hem']*G(zr,hemz,.043)
   df=spec['depth_chest']*G(zr,.722,.069)+spec['depth_waist']*G(zr,.567,.062)+spec['depth_hip']*G(zr,.484,.075)+.012*G(zr,hemz,.038)
   # Broad modest volume of the *outer garment* across clothed adult torso.
   # No separately modeled or visible anatomy beneath clothing.
   front=ss(.007*h,.066*h,-y);drape=h*spec['drape']*G(zr,.716,.076)*G(abs(x)/h,.043,.058)*front
   # Small asymmetric drape in lower cloth; keep material/coverage intact.
   theta=math.atan2(y,x);fold=h*.0023*math.sin(5*theta+spec['seed']*.08+zr*25)*G(zr,.49,.075)
   new=Vector((x*(1+sf*torso),y*(1+df*torso)-drape*torso+fold*front*torso,z))
   if is_tunic:
    hem_factor=(1-ss(hemz+.013,hemz+.052,zr))*torso if name=='ananya' else G(zr,hemz,.021)*torso;new.z+=h*(spec['hem_lift']+spec['asym']*math.sin(theta+spec['seed']*.12))*hem_factor
    new.z+=h*spec['slope']*G(zr,.782,.032)*ss(.035*h,.095*h,abs(x))*torso
   v.co=new
  # Smooth radial sleeve shape around original bone axes. Do not displace
  # shoulder, elbow, wrist pivots or skin, and keep collar/torso warping
  # smoothly blended through the existing connected armholes.
  if is_tunic and aw>.10 and abs(x)>sh*.63 and zr<.807:
   side='.L' if x>0 else '.R';a,b=segments['upper_arm'+side];c,e=segments['forearm'+side];pa,ta=project(p,a,b);pc,tc=project(p,c,e)
   center=pa if (p-pa).length_squared<(p-pc).length_squared else pc
   elbow=b.z/h;elbow_smoothing=.065*G(zr,elbow,.024)-.035*G(zr,elbow-.038,.030)
   radial=spec['arm']*(1-ss(.92,1.0,tc) if center==pc else 1.)+elbow_smoothing
   v.co+=(p-center)*radial*ss(.10,.92,aw)
  # Fully covered trouser leg contours; preserve the original hip/foot
  # pivots and boots. Upper thighs are intentionally not enlarged at the
  # concealed root to maintain clearance below the tunic.
  if 3 in mm and zr<.49:
   side='.L' if x>0 else '.R';a,b=segments['thigh'+side];c,e=segments['shin'+side];pa,ta=project(p,a,b);pc,tc=project(p,c,e)
   if (p-pa).length_squared<(p-pc).length_squared:
    delta=spec['thigh']*math.sin(math.pi*max(0,min(1,ta)))**.8*ss(.03,.22,ta);v.co+=(p-pa)*delta
   else:
    delta=spec['calf']*math.sin(math.pi*max(0,min(1,tc)))**.9;v.co+=(p-pc)*delta
 # Restricted local fairing across genuinely connected garment shoulders and
 # elbow rings. Existing topology and UV chart indices are retained; no
 # separated shoulder balls or articulated joints.
 neighbors=[set() for _ in me.vertices]
 for ed in me.edges:
  a,b=ed.vertices;neighbors[a].add(b);neighbors[b].add(a)
 influence={}
 for i in cloth:
  x,y,z=oldpos[i];zr=z/h;aw=arms(W[i]);side='.L' if x>0 else '.R';elbow=segments['upper_arm'+side][1].z/h
  near_shoulder=G(zr,.758,.046)*G(abs(x)/h,sh/h,.040)
  near_elbow=G(zr,elbow,.032)*ss(.15,.9,aw)
  chest_fair=G(zr,.718,.058)*ss(.012*h,.067*h,-y)*ss(.20,.75,torso_w(W[i]))
  k=(.20*near_shoulder+.24*near_elbow+.09*chest_fair)*(1-ss(.800,.819,zr))
  if k>.014 and len(neighbors[i])>=3:influence[i]=k
 for step in range(3):
  ps=[v.co.copy() for v in me.vertices]
  for i,k in influence.items():
   q=sum((ps[j] for j in neighbors[i]),Vector())/len(neighbors[i]);me.vertices[i].co=ps[i].lerp(q,k)
 # The inherited armpit branches cut into the intact torso below the
 # sleeve opening. Resolve the actual local clearance, rather than hiding
 # self intersections through camera framing. Preserve shoulder pivots,
 # outer sleeve silhouette and all original skin weights.
 torso_cloud=[me.vertices[i].co.copy() for i in cloth if arms(W[i])<.34 and torso_w(W[i])>.50 and .57<me.vertices[i].co.z/h<.785]
 nclear=0;maxclear=0.
 for i in cloth:
  w=W[i];aw=arms(w);v=me.vertices[i];x,y,z=v.co;zr=z/h
  if aw<.53 or not .585<zr<.756 or abs(x)<sh*.53:continue
  near=[p for p in torso_cloud if abs(p.z-z)<.025*h]
  if not near:continue
  rx=max(abs(p.x) for p in near);ry=max(abs(p.y) for p in near)
  if rx<1e-5 or ry<1e-5:continue
  # The low sleeve inner edge must stay outside an elliptical cross
  # section of the actual intact tunic plus movement clearance.
  env=rx*math.sqrt(max(0.,1-min(1.,abs(y)/ry)**2))
  if abs(y)>ry+.007*h:env=0.
  margin=.010*h
  taper=ss(.755,.720,zr)*ss(.53,.88,aw)
  axial=.010*h*G(zr,.693,.054)*taper
  xx=abs(x)+axial
  correction=max(0.,env+margin-xx)*taper
  delta=axial+correction
  if delta>1e-6:
   v.co.x=math.copysign(abs(x)+delta,x);nclear+=1;maxclear=max(maxclear,delta)
 print('BODY_ARMPIT_CLEARANCE',name,nclear,'vertices',maxclear,'max metre correction',flush=True)
 me.update()
 # Distinct restrained construction seams across the original connected
 # fabric. Use material slots, not floating strips or exposed cutouts.
 changed_seams=0;panels={};lower_trim=[]
 # Use original horizontal textile rows, selecting nearest connected
 # column(s) rather than an arbitrary x threshold which can leave
 # disconnected square patches along a tailored seam.
 for poly in me.polygons:
  if poly.material_index!=0:continue
  center=sum((me.vertices[i].co for i in poly.vertices),Vector())/len(poly.vertices);x,y,z=center;zr=z/h
  oldzr=sum(oldpos[i].z/h for i in poly.vertices)/len(poly.vertices);mean_arm=sum(arms(W[i]) for i in poly.vertices)/len(poly.vertices)
  if mean_arm>.38:continue
  if name=='kavya':
   # One continuous low woven trim ring, including front/back/sides.
   if hemz+.006<oldzr<.50:lower_trim.append((poly,oldzr))
   continue
  if y>-.024*h:continue
  if .50<oldzr<.752:
   panels.setdefault(round(oldzr,4),[]).append((poly,x))
 if name=='kavya' and lower_trim:
  lowest=min(z for _,z in lower_trim)
  for poly,z in lower_trim:
   if z<=lowest+.016:poly.material_index=9;changed_seams+=1
 if name!='kavya':
  for zr,items in sorted(panels.items()):
   if name=='om':targets=[-.060*h,.060*h] if zr<.710 else []
   elif name=='mira':targets=[h*(-.045+.090*max(0,min(1,(zr-.50)/.24)))]
   elif name=='ananya':targets=[.025*h]
   else:targets=[h*(.046-.082*max(0,min(1,(zr-.50)/.25)))]
   for t in targets:
    poly,_=min(items,key=lambda item:abs(item[1]-t))
    if poly.material_index!=9:poly.material_index=9;changed_seams+=1
 # Fine woven maps use unchanged canonical cloth material colours and
 # centimetre-scale UV repetition. Keep head atlas loops byte unchanged.
 imgs=make_maps(name)
 for idx,label,strength in [(0,'woven',.52),(3,'trouser',.42),(9,'seam',.39)]:
  oldmat=me.materials[idx];me.materials[idx]=clothmat(aid,label,oldmat,imgs,strength,spec['trim'] if label=='seam' else 1.)
 me.update()
 for p in me.polygons:
  if p.material_index not in (0,3,9) or p.center.z<.10*h:continue
  axis=max(range(3),key=lambda i:abs(p.normal[i]));axes=[i for i in range(3) if i!=axis]
  for li in p.loop_indices:
   co=me.vertices[me.loops[li].vertex_index].co;uv.data[li].uv=(co[axes[0]]*10.,co[axes[1]]*10.)
 assert all(tuple(me.vertices[i].co)==v for i,v in before_head.items()) and all(tuple(uv.data[i].uv)==v for i,v in head_uvs.items()),name
 me.calc_loop_triangles();assert len(me.loop_triangles)<=10000
 # Keep source rest skeleton and native editable NLA clips. Candidate
 # export contains only R0; packaging will retain exact published face and
 # R1 primitives and original native animation arrays.
 bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);rig.select_set(True);bpy.context.view_layer.objects.active=rig
 bpy.ops.export_scene.gltf(filepath=str(ROOT/'qa'/f'{name}_body_candidate.glb'),export_format='GLB',use_selection=True,export_animations=False,export_skins=True,export_all_influences=False,export_yup=True,export_extras=True)
 rig.data.pose_position='POSE';bpy.context.scene.frame_set(1);bpy.ops.file.pack_all()
 bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'assets/blender/citizens/overrides'/f'{aid}_BODY_REFINED.blend'),compress=True)
 print('BODY_REFINED',name,'triangles',len(me.loop_triangles),'garment_faired_vertices',len(influence),'seam_faces_added',changed_seams,flush=True)
