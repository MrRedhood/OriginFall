"""Refine actual existing close models with fitted skinned overgarments.
Original rig, source low mesh, names, and non-garment content retained.
Run Blender -b -t 2 -P ... -- <historical baseline checkout> [archetype suffix ...].
"""
import bpy, pathlib,sys,json,hashlib,math,collections
from mathutils import Vector
from mathutils.bvhtree import BVHTree
args=sys.argv[sys.argv.index('--')+1:];base=pathlib.Path(args[0]);selected=set(args[1:]);sys.path.insert(0,str(pathlib.Path(__file__).resolve().parent))
from garment_specs import SPECS,OUT,QA
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
reg_files=['docs/assets/citizen_hominins_registry.json','docs/assets/citizen_human_elders_registry.json']
R={r['id']:r for f in reg_files for r in json.loads((base/f).read_text())['records']}
def G(x,c,w):return math.exp(-((x-c)/w)**2)
def ss(a,b,x):
 t=max(0,min(1,(x-a)/(b-a)));return t*t*(3-2*t)
def project(p,a,b):
 d=b-a;t=max(0,min(1,(p-a).dot(d)/max(1e-9,d.length_squared)));return a+d*t,t
def weights(v,names):return {names[g.group]:g.weight for g in v.groups}
def aw(w):return sum(x for k,x in w.items() if k.startswith(('upper_arm','forearm','hand')))
def tw(w):return sum(x for k,x in w.items() if k in ('pelvis','spine','chest','neck') or k.startswith('thigh'))
def new_map_images(name):
 out={}
 for kind in ('albedo','normal'):
  im=bpy.data.images.load(str(QA/'weave'/name/(kind+'.png')),check_existing=False)
  im.name=name+'_practical_weave_'+kind;im.colorspace_settings.name='Non-Color' if kind=='normal' else 'sRGB';im.pack();out[kind]=im
 return out
def mat(aid,label,color,imgs,strength):
 m=bpy.data.materials.new(aid+'_practical_'+label+'_close');m.use_nodes=True;nd=m.node_tree.nodes;lk=m.node_tree.links
 rgba=tuple(color)+(1.,);m.diffuse_color=rgba;bs=nd['Principled BSDF'];bs.inputs['Base Color'].default_value=rgba;bs.inputs['Roughness'].default_value=.91;bs.inputs['Metallic'].default_value=0
 tex=nd.new('ShaderNodeTexImage');tex.name='Woven albedo';tex.image=imgs['albedo'];tex.extension='REPEAT';tex.location=(-620,130)
 mix=nd.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.inputs[0].default_value=1;mix.inputs[1].default_value=rgba;mix.location=(-270,130);lk.new(tex.outputs['Color'],mix.inputs[2]);lk.new(mix.outputs['Color'],bs.inputs['Base Color'])
 n=nd.new('ShaderNodeTexImage');n.name='Woven relief';n.image=imgs['normal'];n.extension='REPEAT';n.location=(-620,-100)
 nm=nd.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=strength;nm.location=(-270,-100);lk.new(n.outputs['Color'],nm.inputs['Color']);lk.new(nm.outputs['Normal'],bs.inputs['Normal'])
 return m
def component(me):
 valid=[p.index for p in me.polygons if p.material_index in (0,9)];refs=collections.defaultdict(list)
 for i in valid:
  for v in me.polygons[i].vertices:refs[v].append(i)
 comps=[];seen=set()
 for i in valid:
  if i in seen:continue
  st=[i];seen.add(i);c=[]
  while st:
   k=st.pop();c.append(k)
   for v in me.polygons[k].vertices:
    for q in refs[v]:
     if q not in seen:seen.add(q);st.append(q)
  comps.append(c)
 return set(max(comps,key=len))
def garment_clearance(ob,rig,h):
 me=ob.data;names={g.index:g.name for g in ob.vertex_groups};W=[weights(v,names) for v in me.vertices]
 old=[v.co.copy() for v in me.vertices];comp=component(me);vertices=set(v for i in comp for v in me.polygons[i].vertices)
 # Preserve all rest poses/skin influences and non-garment objects.
 neighbors=[set() for _ in me.vertices]
 for ed in me.edges:
  a,b=ed.vertices;neighbors[a].add(b);neighbors[b].add(a)
 arms={side:tuple((rig.data.bones[bn+side].head_local.copy(),rig.data.bones[bn+side].tail_local.copy()) for bn in ('upper_arm','forearm')) for side in ('.L','.R')}
 shoulder=(abs(rig.data.bones['upper_arm.L'].head_local.x)+abs(rig.data.bones['upper_arm.R'].head_local.x))*.5
 influence={}
 for i in vertices:
  x,y,z=old[i];zr=z/h;w=W[i]
  side='.L' if x>0 else '.R';(u,e),(f,q)=arms[side]
  if aw(w)>.10 and abs(x)>shoulder*.63 and zr<.807:
   pa,ta=project(old[i],u,e);pc,tc=project(old[i],f,q)
   center=pa if (old[i]-pa).length_squared<(old[i]-pc).length_squared else pc
   radial=.05*G(zr,e.z/h,.024)-.028*G(zr,e.z/h-.037,.030)
   me.vertices[i].co+=(old[i]-center)*radial*ss(.10,.92,aw(w))
  k=(.22*G(zr,.758,.046)*G(abs(x)/h,shoulder/h,.040)+.25*G(zr,e.z/h,.032)*ss(.15,.9,aw(w)))*(1-ss(.80,.819,zr))
  if k>.014 and len(neighbors[i])>=3:influence[i]=k
 for step in range(3):
  ps=[v.co.copy() for v in me.vertices]
  for i,k in influence.items():
   q=sum((ps[j] for j in neighbors[i]),Vector())/len(neighbors[i]);me.vertices[i].co=ps[i].lerp(q,k)
 torso=[me.vertices[i].co.copy() for i in vertices if aw(W[i])<.34 and tw(W[i])>.50 and .57<me.vertices[i].co.z/h<.785]
 count=0
 for i in vertices:
  w=W[i];v=me.vertices[i];x,y,z=v.co;zr=z/h
  if aw(w)<.53 or not .582<zr<.756 or abs(x)<shoulder*.53:continue
  near=[p for p in torso if abs(p.z-z)<.025*h]
  if not near:continue
  yc=(max(p.y for p in near)+min(p.y for p in near))*.5
  rx=max(abs(p.x) for p in near);ry=max(abs(p.y-yc) for p in near)
  if rx<1e-5 or ry<1e-5:continue
  env=rx*math.sqrt(max(0.,1-min(1.,abs(y-yc)/ry)**2))
  if abs(y-yc)>ry+.007*h:env=0.
  taper=ss(.755,.720,zr)*ss(.53,.88,aw(w));axial=.012*h*G(zr,.693,.054)*taper
  delta=axial+max(0.,env+.021*h-abs(x)-axial)*taper
  if delta>1e-6:v.co.x=math.copysign(abs(x)+delta,x);count+=1
 me.update();print('PRACTICAL_BASE_CLOTH',ob.name,len(influence),'fair vertices',count,'clearance vertices',flush=True)
 return comp,W
def barycentric(p,a,b,c):
 v0=b-a;v1=c-a;v2=p-a;d00=v0.dot(v0);d01=v0.dot(v1);d11=v1.dot(v1);d20=v2.dot(v0);d21=v2.dot(v1)
 denom=d00*d11-d01*d01
 if denom<1e-14:return (1.,0.,0.)
 v=(d11*d20-d01*d21)/denom;w=(d00*d21-d01*d20)/denom
 vals=[max(0.,min(1.,x)) for x in (1.-v-w,v,w)];s=sum(vals)
 return tuple(x/s for x in vals)
def build_fitted_layer(suffix,spec,ob,rig,h,comp,W,materials):
 # Fitted woven layers use the actual shaped torso/shoulder surface.
 # Integral shoulder straps, collar, armholes and draped hem are geometric.
 # No silhouette is a recolor or a floating decorative panel.
 me=ob.data
 selected=[];style=spec['design'];lean=rig.data.bones['chest'].head_local.y
 for i in comp:
  p=me.polygons[i];x,y,z=p.center;zr=z/h;yc=lean*max(0,min(1,(zr-.43)/(.74-.43)));yy=y-yc
  theta=math.atan2(yy,x);side=abs(math.cos(theta));front=max(0,-math.sin(theta));back=max(0,math.sin(theta))
  influence=[aw(W[k]) for k in p.vertices];mx=max(influence);mean=sum(influence)/len(influence)
  if style=='mantle':
   # Upper-body capelet with a real continuous shoulder/back yoke. Short
   # rounded side hem follows upper sleeves, front/back drape is deeper.
   low=.674+.060*side**1.3+.010*front-.015*back
   if not low<zr<.831 or mx>(.88 if zr>.740 else .36) or mean>(.70 if zr>.740 else .23):continue
   gap=h*(.006+.024*ss(.745,.83,zr))
   if yy<-.016*h and abs(x)<gap:continue
  elif style=='wrap':
   low=.577+.064*(.5+.5*math.cos(theta+.65))
   if not low<zr<.835 or mx>.36 or mean>.21:continue
   if .600<zr<.785 and abs(yy)<h*(.018+.044*G(zr,.676,.066)) and abs(x)>.055*h:continue
   # Clearly diagonal front opening and asymmetric hem. Real shoulder
   # continuity is retained; this is layered clothing, not a painted sash.
   center=h*(.025-.060*ss(.745,.83,zr));gap=h*(.013+.028*ss(.74,.83,zr))
   if zr>.745 and yy<-.016*h and abs(x-center)<gap:continue
  else:
   if not .575<zr<.835:continue
   if mx>.36 or mean>.21:continue
   if .600<zr<.785 and abs(y)<h*(.018+.044*G(zr,.676,.066)) and abs(x)>.055*h:continue
   gap=h*(.013+.039*ss(.66,.82,zr))
   if y<-.016*h and abs(x)<gap:continue
  selected.append(i)
 refs=collections.defaultdict(list)
 for i in selected:
  for vi in me.polygons[i].vertices:refs[vi].append(i)
 visited=set();parts=[]
 for i in selected:
  if i in visited:continue
  q=[i];visited.add(i);part=[]
  while q:
   j=q.pop();part.append(j)
   for v in me.polygons[j].vertices:
    for k in refs[v]:
     if k not in visited:visited.add(k);q.append(k)
  parts.append(part)
 assert len(parts)==1,('vest panels must connect around real shoulders/back',list(map(len,parts)))
 selected=sorted(parts[0]);inds=sorted({v for i in selected for v in me.polygons[i].vertices})
 local={v:j for j,v in enumerate(inds)};V=[];WS=[];UV=[];D=[];F=[];M=[]
 edge_refs=collections.defaultdict(list)
 for i in selected:
  p=me.polygons[i];f=tuple(local[v] for v in p.vertices);F.append(f);M.append(0)
  for k,a in enumerate(f):
   b=f[(k+1)%len(f)];edge_refs[tuple(sorted((a,b)))].append((a,b))
 boundary=[e[0] for e in edge_refs.values() if len(e)==1]
 neighbors=collections.defaultdict(set)
 for a,b in boundary:neighbors[a].add(b);neighbors[b].add(a)
 # Smooth the actual open collar/armhole boundary, projecting each adjusted
 # point back onto the original garment's skinned triangle and recomputing
 # its interpolated weights. This removes block-step seams without deleting
 # the physically modeled shoulder straps.
 all_pos=[v.co.copy() for v in me.vertices]
 me.calc_loop_triangles();surface=[tuple(t.vertices) for t in me.loop_triangles if t.polygon_index in comp and sum(aw(W[i]) for i in t.vertices)/3<(.78 if style=='mantle' else .38) and all(all_pos[i].z>.54*h for i in t.vertices)]
 tree=BVHTree.FromPolygons(all_pos,surface,all_triangles=True)
 basepos=[all_pos[i].copy() for i in inds]
 original_pos=[x.copy() for x in basepos]
 for step in range(3):
  prior=[x.copy() for x in basepos]
  for j,nn in neighbors.items():
   if len(nn)!=2:continue
   p=prior[j].lerp(sum((prior[k] for k in nn),Vector())/len(nn),.42)
   delta=p-original_pos[j]
   if delta.length>.017*h:p=original_pos[j]+delta.normalized()*.017*h
   q,n,ix,d=tree.find_nearest(p)
   if q is not None and d<.02*h:basepos[j]=q
 for j,ix in enumerate(inds):
  v=me.vertices[ix];p=basepos[j];x,y,z=p;theta=math.atan2(y,x);rad=Vector((math.cos(theta),math.sin(theta),0))
  normal=v.normal.normalized();weight=W[ix]
  if j in neighbors:
   q,n,k,d=tree.find_nearest(p)
   ids=surface[k];factor=barycentric(q,*[all_pos[i] for i in ids])
   normal=sum((me.vertices[i].normal*fac for i,fac in zip(ids,factor)),Vector()).normalized()
   weight={}
   for i,fac in zip(ids,factor):
    for bone,bw in W[i].items():weight[bone]=weight.get(bone,0)+bw*fac
   weight=dict(sorted(weight.items(),key=lambda x:x[1],reverse=True)[:4]);total=sum(weight.values());weight={k:x/total for k,x in weight.items() if x>1.e-6}
   p=q
  if normal.dot(rad)<-.1 and abs(normal.z)<.4:normal=-normal
  gap=h*(.0068+.007*abs(math.sin(theta)))+.0004*h*math.sin(6*theta+z/h*21)
  if style=='wrap' and y<-.025*h:
   seam=h*(-.066+.127*ss(.58,.82,z/h));gap+=h*.0026*G(x,seam,.017*h)*ss(.025*h,.060*h,-y)
  q=p+normal*gap
  V.append(tuple(q));WS.append(weight);UV.append((theta*1.48,z*9.));D.append(tuple(normal))
 inner={}
 for a,b in boundary:
  for ix in (a,b):
   if ix not in inner:
    inner[ix]=len(V);V.append(tuple(Vector(V[ix])-Vector(D[ix])*.0020*h));WS.append(WS[ix]);UV.append(UV[ix]);D.append(D[ix])
  F.append((b,a,inner[a],inner[b]));M.append(1)
 # Join onto the active original skinned R0 with identical bone assignments.
 return join_layer(suffix,ob,rig,materials,V,WS,UV,F,M,len(boundary))

def join_layer(suffix,ob,rig,materials,V,WS,UV,F,M,boundary_count):
 me=bpy.data.meshes.new(ob.name+' fitted exterior weave mesh');me.from_pydata(V,[],F);me.update()
 overlay=bpy.data.objects.new(ob.name+' garment layer',me);bpy.context.collection.objects.link(overlay);overlay.matrix_world=ob.matrix_world.copy()
 for material in materials:me.materials.append(material)
 uv=me.uv_layers.new(name=ob.data.uv_layers.active.name)
 for p,mi in zip(me.polygons,M):
  p.material_index=mi;p.use_smooth=True
  for li in p.loop_indices:uv.data[li].uv=UV[me.loops[li].vertex_index]
 for bone in rig.data.bones:overlay.vertex_groups.new(name=bone.name)
 for i,w in enumerate(WS):
  for bone_name,weight in w.items():overlay.vertex_groups[bone_name].add([i],weight,'REPLACE')
 bpy.ops.object.select_all(action='DESELECT');overlay.select_set(True);ob.select_set(True);bpy.context.view_layer.objects.active=ob;bpy.ops.object.join()
 assert len(ob.modifiers)==1 and ob.modifiers[0].object==rig
 print('PRACTICAL_LAYER',suffix,'verts',len(V),'faces',len(F),'edge_binding',boundary_count,flush=True)
 return len(V),len(F)

for suffix,spec in SPECS.items():
 if selected and suffix not in selected:continue
 aid='CIT-SPC-000001-'+suffix;r=R[aid];src=base/r['source'];runtime=base/r['runtime'];assert sha(runtime)==r['sha256']==spec['baseline_runtime_sha256'] and sha(src)==spec['baseline_source_sha256']
 bpy.ops.wm.open_mainfile(filepath=str(src));ob=bpy.data.objects[aid+'__R0'];rig=ob.parent;r1=bpy.data.objects[aid+'__R1'];assert rig.type=='ARMATURE' and len(rig.data.bones)==18 and len(ob.data.materials)==11
 for o in list(bpy.context.scene.objects):
  if o not in (ob,rig,r1):bpy.data.objects.remove(o,do_unlink=True)
 rig.location=(0,0,0);rig.data.pose_position='REST';bpy.context.scene.frame_set(1);bpy.context.view_layer.update()
 if rig.animation_data:rig.animation_data.action=None
 h=float(r['height_m']);comp,W=garment_clearance(ob,rig,h)
 imgs=new_map_images(suffix)
 oldcolor=tuple(ob.data.materials[0].node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value)[:3]
 ob.data.materials[0]=mat(aid,'base',oldcolor,imgs,.44)
 outer=mat(aid,'outer',spec['outer_color'],imgs,.58);binding=mat(aid,'bound_edge',spec['binding_color'],imgs,.42)
 verts,faces=build_fitted_layer(suffix,spec,ob,rig,h,comp,W,[outer,binding])
 ob.data.calc_loop_triangles();tri=len(ob.data.loop_triangles)
 assert tri<=10000,(aid,tri)
 bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);rig.select_set(True);bpy.context.view_layer.objects.active=rig
 path=QA/f'{suffix}_candidate.glb'
 bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',use_selection=True,export_animations=False,export_skins=True,export_all_influences=False,export_yup=True,export_extras=True)
 rig.data.pose_position='POSE';bpy.context.scene.frame_set(1);r1.hide_render=True;r1.hide_viewport=True;bpy.ops.file.pack_all()
 bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'assets/blender/citizens/overrides'/f'{aid}_PRACTICAL_WOVEN.blend'),compress=True)
 print('PRACTICAL_SOURCE_OK',aid,'triangles',tri,'overlay_source_verts',verts,'overlay_faces',faces,flush=True)
