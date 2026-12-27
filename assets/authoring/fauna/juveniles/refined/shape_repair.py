"""Rest-surface refinement for existing juvenile horns/neck and pig dorsal artifacts."""
import bpy, numpy as np, math
from pathlib import Path
def repair_morphed_surface(mesh,kind,base,adult_dir):
 # Compare actual juvenile rest edge shape to exact authoring parent topology.
 # Original adult horse/cattle/boar etc. remain untouched. Only known high-distortion local regions are relaxed.
 key={'cattle':('cattle','Cattle','PAN-000026'),'buffalo':('waterbuffalo','WaterBuffalo','PAN-000027'),'goat':('domesticgoat','DomesticGoat','PAN-000052'),'pig':('pig','Pig','PAN-000053')}.get(kind)
 if not key:return {'changed':0}
 folder,stem,adult=key;tier=mesh.name.split('_')[-1];src=Path(adult_dir)/folder/'rigged'/(stem+'_rigged.blend')
 existing_objects=set(bpy.data.objects);existing_actions=set(bpy.data.actions)
 def clean_import():
  for ob in list(bpy.data.objects):
   if ob not in existing_objects:bpy.data.objects.remove(ob,do_unlink=True)
  for action in list(bpy.data.actions):
   if action not in existing_actions:bpy.data.actions.remove(action)
 with bpy.data.libraries.load(str(src),link=False) as (a,b):
  names=[x for x in a.objects if x==adult+'_'+tier];b.objects=names
 if not b.objects:return {'changed':0,'reason':'no adult mesh'}
 original=b.objects[0];old=original.data
 if len(old.vertices)!=len(mesh.data.vertices):
  clean_import();return {'changed':0,'reason':'topology mismatch'}
 n=len(mesh.data.vertices);ad=np.array([v.co[:] for v in old.vertices],dtype=np.float32);q=np.array([v.co[:] for v in mesh.data.vertices],dtype=np.float32);adj=[set() for i in range(n)]
 sh=base['frontLUpper'][0].z;head=base['head'][0];neck=base.get('neckA',base.get('neck'))[0]
 edges=[tuple(e.vertices) for e in mesh.data.edges];rat=[]
 for a,b in edges:
  adj[a].add(b);adj[b].add(a);l=np.linalg.norm(ad[a]-ad[b]);r=np.linalg.norm(q[a]-q[b])
  if l>1e-6:rat.append(r/l)
 med=float(np.median(rat));seed=set()
 for a,b in edges:
  l=float(np.linalg.norm(ad[a]-ad[b]));r=float(np.linalg.norm(q[a]-q[b]))
  pos=(q[a]+q[b])*.5
  # Horn warp and beard compression only impact the young head-neck cap;
  # pig top dorsal seam is a separate issue. Don't smooth legs, eyes, or hooves.
  zone=(pos[1]<neck.y+sh*.24 and pos[2]>sh*.86) if kind!='pig' else (abs(pos[0])<sh*.42 and pos[2]>sh*1.25)
  if zone and l>1e-6 and r/l>med*2.25 and r>sh*.018:seed.update((a,b))
 if not seed:
  clean_import();return {'changed':0,'median_scale':med}
 # Restrict to connected body, exclude eye, nostril, etc. components.
 seen=set();parts=[]
 for a in range(n):
  if a in seen:continue
  stack=[a];part=[];seen.add(a)
  while stack:
   j=stack.pop();part.append(j)
   for k in adj[j]-seen:seen.add(k);stack.append(k)
  parts.append(part)
 main=set(max(parts,key=len));seed&=main;zone=set(seed)
 for _ in range(2):zone.update(j for i in tuple(zone) for j in adj[i] if j in main and (q[j,2]>sh*.72 if kind!='pig' else q[j,2]>sh*1.15))
 # Taubin-style local relaxation reduces needle-like triangles while preserving surrounding head and overall surface.
 for it in range(9):
  nxt=q.copy()
  for i in zone:
   if not adj[i]:continue
   avg=q[list(adj[i])].mean(axis=0);f=.55 if i in seed else .30
   nxt[i]=q[i]*(1-f)+avg*f
  q=nxt
 for i in zone:mesh.data.vertices[i].co=q[i]
 mesh.data.update();clean_import()
 return {'changed':len(zone),'high_distortion_seed':len(seed),'median_scale':med}
