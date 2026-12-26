"""Replace only selected R2 mesh(s), using simpler crossed thin planes for small
box-based detail components; preserve larger silhouettes and original UVs.
Source masters, packed images, unrelated runtime objects not modified."""
import bpy,sys,math,json
from pathlib import Path
args=sys.argv[sys.argv.index('--')+1:];out=Path(args[0]).resolve();out.mkdir(parents=True,exist_ok=True);pack=args[1];names=args[2:]
budget=250
targets=[]
for n in names:
 t=bpy.data.objects[n];src=t.data;src.calc_loop_triangles();before=len(src.loop_triangles);uv=src.uv_layers.active.data
 pc=[];byv={}
 for p in src.polygons:
  ks=[tuple(round(float(a),5) for a in src.vertices[i].co) for i in p.vertices];pc.append(ks)
  for key in ks:byv.setdefault(key,set()).add(p.index)
 seen=set();comps=[]
 for i in range(len(pc)):
  if i in seen:continue
  q=[i];seen.add(i);faces=[]
  while q:
   a=q.pop();faces.append(a)
   for v in pc[a]:
    for b in byv[v]:
     if b not in seen:seen.add(b);q.append(b)
  xyz=[v for p in faces for v in pc[p]];lo=[min(v[i] for v in xyz) for i in range(3)];hi=[max(v[i] for v in xyz) for i in range(3)];dim=[hi[i]-lo[i] for i in range(3)];area=sum(src.polygons[i].area for i in faces);tri=sum(len(pc[i])-2 for i in faces)
  comps.append({'faces':faces,'lo':lo,'hi':hi,'dim':dim,'area':area,'tri':tri})
 # Rank small slender component boxes first; keep actual main shells unaffected.
 # Use crossed planes for genuine slender supports and bars: 12->4 triangles.
 # Compact small props use three crossing planes: 12->6 triangles.
 total=before;changes=[];repl={}
 for c in sorted(comps,key=lambda c:c['area']):
  if total<=budget:break
  if c['tri']!=12 or min(c['dim'])<.01:continue
  xyz=c['dim'];axes=sorted(range(3),key=lambda i:xyz[i],reverse=True);a,b,k=axes;ratio=xyz[a]/max(xyz[b],.001)
  # Only small component boxes, not entire walls/roof/closed primary volume.
  if c['area']>sum(q['area'] for q in comps)*.045:continue
  if ratio>=2.7:planes=[(a,b),(a,k)]
  else:planes=[(a,b),(a,k),(b,k)]
  outpolys=[];aidx=c['faces'][0];bp=max((src.polygons[i] for i in c['faces']),key=lambda p:p.area)
  buv=[tuple(uv[i].uv) for i in bp.loop_indices];u0=min(x[0] for x in buv);u1=max(x[0] for x in buv);v0=min(x[1] for x in buv);v1=max(x[1] for x in buv)
  if u1-u0<.001 or v1-v0<.001:continue
  tex=[(u0,v0),(u1,v0),(u1,v1),(u0,v1)]
  center=[(x+y)/2 for x,y in zip(c['lo'],c['hi'])]
  for p0,p1 in planes:
   points=[]
   for f0,f1 in [(-1,-1),(1,-1),(1,1),(-1,1)]:
    p=center.copy();p[p0]+=f0*xyz[p0]/2;p[p1]+=f1*xyz[p1]/2;points.append(tuple(p))
   outpolys.append((points,tex))
  newtri=len(outpolys)*2;total-=c['tri']-newtri;repl[aidx]=(c,outpolys);changes.append((c['tri'],newtri,round(c['area'],3),c['dim']))
 if total>budget:
  # Remove wholly internal/small nonstructural details only when necessary.
  # Prioritize extremely low area and skip previously simplified/support boxes.
  replaced={i for c,_ in repl.values() for i in c['faces']}
  for c in sorted(comps,key=lambda c:c['area']):
   if total<=budget:break
   if any(i in replaced for i in c['faces']) or c['tri']<6 or c['area']>sum(q['area'] for q in comps)*.008:continue
   if max(c['dim'])>2.0:continue
   total-=c['tri'];repl[c['faces'][0]]=(c,[]);changes.append((c['tri'],0,round(c['area'],3),c['dim']))
 assert total<=budget,(n,before,total,changes)
 skip={i for c,_ in repl.values() for i in c['faces']}
 V=[];F=[];U=[]
 def poly(points,tex):
  start=len(V);V.extend(tuple(p) for p in points);F.append(tuple(range(start,start+len(points))));U.append(tex)
 for p in src.polygons:
  if p.index in skip:continue
  poly([src.vertices[k].co for k in p.vertices],[tuple(uv[j].uv) for j in p.loop_indices])
 for _,polys in repl.values():
  for points,tex in polys:poly(points,tex)
 new=bpy.data.meshes.new(n+'_distance_repair');new.from_pydata(V,[],F);new.update();new.materials.append(src.materials[0]);layer=new.uv_layers.new(name=src.uv_layers.active.name)
 for p,coords in zip(new.polygons,U):
  for j,xy in zip(p.loop_indices,coords):layer.data[j].uv=xy
 t.data=new;t['distance_lod_repair']='selective box component simplification; original larger shells and source atlas retained'
 new.calc_loop_triangles();assert len(new.loop_triangles)<=budget
 print('SELECTIVE',n,before,len(new.loop_triangles),changes,flush=True);targets.append(t)
bpy.ops.wm.save_as_mainfile(filepath=str(out/(pack+'.blend')),compress=True)
for o in bpy.context.selected_objects:o.select_set(False)
for t in targets:t.hide_set(False);t.hide_render=False;t.select_set(True)
bpy.context.view_layer.objects.active=targets[0]
bpy.ops.export_scene.gltf(filepath=str(out/'target.glb'),export_format='GLB',use_selection=True,export_apply=False,export_texcoords=True,export_normals=True,export_materials='EXPORT',export_yup=True,export_cameras=False)
