import bpy,numpy as np
o=bpy.data.objects['FAU-000019_MASTER'];r=bpy.data.objects['FAU-000019_RIG'];m=o.data
P=np.array([tuple(v.co) for v in m.vertices],np.float32);G=[[] for _ in P]
for e in m.edges:
 a,b=e.vertices;G[a].append(b);G[b].append(a)
seen=set();cs=[]
for i in range(len(P)):
 if i in seen:continue
 q=[i];seen.add(i)
 for j in q:
  for k in G[j]:
   if k not in seen:seen.add(k);q.append(k)
 cs.append(q)
print('COMPONENTS',len(cs),len(P),'bounds',P.min(0),P.max(0))
for c in sorted(cs,key=len,reverse=True)[:50]:
 p=P[c];print('COMP',len(c),np.round(p.min(0),4),np.round(p.max(0),4),np.round(p.mean(0),4))
print('BONES',[(b.name,tuple(round(v,3) for v in b.head_local),tuple(round(v,3) for v in b.tail_local)) for b in r.data.bones])
print('MATERIALS',[(n.name,n.type,getattr(n,'image',None)) for mat in m.materials for n in mat.node_tree.nodes])
w=np.array([sum(g.weight for g in v.groups) for v in m.vertices]);print('WEIGHT',np.min(w),np.max(w), max(len(v.groups) for v in m.vertices))
