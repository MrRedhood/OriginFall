"""Geodesic joint-weight correction on actual optional HQ source meshes after
full-edge engine audit. All mobile file bytes, canonical bones, geometry,
texture, clip timing and animation tracks remain unchanged."""
import bpy,sys,json,math
from pathlib import Path
args=sys.argv[sys.argv.index('--')+1:];root=Path(args[0]);ids=set(json.loads(args[1]));iterations=int(args[2]);hqname=args[3]
scene=bpy.context.scene
for o in bpy.data.objects:
 if o.type!='MESH' or not o.name.endswith('_HQ') or o.name.rsplit('_',1)[0] not in ids:continue
 n=len(o.data.vertices);adj=[set() for _ in range(n)];W=[{g.group:g.weight for g in v.groups} for v in o.data.vertices]
 for e in o.data.edges:
  a,b=e.vertices;adj[a].add(b);adj[b].add(a)
 alpha=.55
 for _ in range(iterations):
  NW=[]
  for i in range(n):
   if not adj[i]:NW.append(W[i]);continue
   w={k:(1-alpha)*v for k,v in W[i].items()}
   for j in sorted(adj[i]):
    for k,v in W[j].items():w[k]=w.get(k,0)+alpha*v/len(adj[i])
   w=dict(sorted(w.items(),key=lambda a:(-a[1],a[0]))[:4]);total=sum(w.values());NW.append({k:v/total for k,v in w.items() if v>1e-6})
  W=NW
 for v,w in zip(o.data.vertices,W):
  for g in list(v.groups):o.vertex_groups[g.group].remove([v.index])
  total=sum(w.values());assert total
  for k,v0 in w.items():o.vertex_groups[k].add([v.index],v0/total,'REPLACE')
 print('HQ_ONLY_GEODESIC_SKIN_REPAIRED',o.name,n,iterations,flush=True)
# Save exact revised source; mobile unchanged on disk and not re-exported.
bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath,compress=True)
bpy.ops.object.select_all(action='DESELECT')
for o in bpy.data.objects:
 if o.type=='MESH' and o.name.endswith('_HQ'):o.hide_set(False);o.select_set(True)
 if o.type=='ARMATURE':
  o.hide_set(False);o.select_set(True)
  for tr in o.animation_data.nla_tracks:tr.mute=False
bpy.ops.export_scene.gltf(filepath=str(root/hqname),export_format='GLB',use_selection=True,export_extras=True,export_vertex_color='ACTIVE',export_animation_mode='NLA_TRACKS',export_animations=True)
print('HQ_ONLY_ACTUAL_EXPORT_COMPLETE',flush=True)
