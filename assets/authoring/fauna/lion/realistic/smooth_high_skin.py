"""Anatomical skin-weight smoothing on vertex adjacency, not across disconnected
components. Preserve actual original rest joints, native clips and geometry;
calibrated motion amplitudes only where independent actual edge tests failed."""
import bpy,sys,json,math
from pathlib import Path
from mathutils import Quaternion,Vector
root=Path(sys.argv[sys.argv.index('--')+1]);scene=bpy.context.scene;amount=float(sys.argv[sys.argv.index('--')+2]) if len(sys.argv)>sys.argv.index('--')+2 else .55
only=sys.argv[sys.argv.index('--')+3] if len(sys.argv)>sys.argv.index('--')+3 else None
for o in bpy.data.objects:
 if only and not o.name.startswith(only+'_'):continue
 if o.type!='MESH' or not o.name.endswith(('_R0','_HQ')):continue
 n=len(o.data.vertices);adj=[[] for _ in range(n)];W=[{g.group:g.weight for g in v.groups} for v in o.data.vertices]
 for e in o.data.edges:
  a,b=e.vertices;adj[a].append(b);adj[b].append(a)
 for _ in range(8 if o.name.endswith('_R0') else 12):
  NW=[]
  for i in range(n):
   if not adj[i]:NW.append(W[i]);continue
   # Average only geodesically adjacent skin vertices, accentuating smooth
   # transitions at the shoulder, elbow, knee and pelvic bend.
   w={k:(1-amount)*v for k,v in W[i].items()}
   for j in adj[i]:
    for k,v in W[j].items():w[k]=w.get(k,0)+amount*v/len(adj[i])
   w=dict(sorted(w.items(),key=lambda x:-x[1])[:4]);total=sum(w.values());NW.append({k:v/total for k,v in w.items() if v>1e-5})
  W=NW
 for v,w in zip(o.data.vertices,W):
  for g in list(v.groups):o.vertex_groups[g.group].remove([v.index])
  total=sum(w.values());assert total
  for k,v0 in w.items():o.vertex_groups[k].add([v.index],v0/total,'REPLACE')
 print('HIGH_ADJACENCY_SKIN_SMOOTHED',o.name,n,amount,flush=True)
# Restore invisible source state and save before testing. No export yet.
bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath,compress=True)
