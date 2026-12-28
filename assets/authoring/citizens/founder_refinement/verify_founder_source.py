"""Run inside Blender, reopen exact editable founder source and inspect actual geometry."""
import bpy,collections,math,hashlib
checks=0
def ck(x,msg):
 global checks
 assert x,msg;checks+=1
obs=[o for o in bpy.context.scene.objects if o.type=='MESH' and o.name.endswith('__R0')]
ck(len(obs)==1,'one exact R0')
ob=obs[0];me=ob.data;rig=ob.parent;ck(rig.type=='ARMATURE' and len(rig.data.bones)==18,'actual complete rig')
ck(len(me.materials)==12,'original material slots + atlas')
m=me.materials[11];ck(m.name.endswith('_refined_face_hair_atlas'),'exact atlas material')
ims=[n.image for n in m.node_tree.nodes if n.type=='TEX_IMAGE']
ck(len(ims)==3 and all(im.packed_file and tuple(im.size)==(512,512) for im in ims),'all three atlas maps packed and bounded')
ck(len({hashlib.sha256(im.packed_file.data[:]).hexdigest() for im in ims})==3,'all texture channels distinct')
ck({im.colorspace_settings.name for im in ims}=={'sRGB','Non-Color'},'color spaces')
eligible=[p.index for p in me.polygons if p.material_index==11]
adj=collections.defaultdict(list)
for idx in eligible:
 for v in me.polygons[idx].vertices:adj[v].append(idx)
seen=set();comps=[]
for idx in eligible:
 if idx in seen:continue
 s=[idx];seen.add(idx);comp=[]
 while s:
  i=s.pop();comp.append(i)
  for v in me.polygons[i].vertices:
   for j in adj[v]:
    if j not in seen:seen.add(j);s.append(j)
 comps.append(comp)
body=max(comps,key=len)
ck(len(body)>1300,'continuous sculpted neck/head shell')
verts={v for i in body for v in me.polygons[i].vertices}
weights={ob.vertex_groups[g.group].name for v in verts for g in me.vertices[v].groups if g.weight>.1}
ck({'chest','neck','head'}<=weights,'blended neck to head skin bones')
edges=collections.Counter(tuple(sorted((p.vertices[i],p.vertices[(i+1)%len(p.vertices)]))) for j in body for p in [me.polygons[j]] for i in range(len(p.vertices)))
ck(max(edges.values())<=2,'no nonmanifold head shell edges')
ck(sum(n==1 for n in edges.values())==40,'only embedded collar boundary, no split chin-neck joint')
uv=me.uv_layers.active
ck(all(0<=uv.data[i].uv.x<=1 and 0<=uv.data[i].uv.y<=1 for j in eligible for i in me.polygons[j].loop_indices),'head atlas UV bounded')
me.calc_loop_triangles()
ck(len(me.loop_triangles)<=10000,'mobile R0 cap')
tracks={t.name for t in rig.animation_data.nla_tracks}
ck({'idle','walk'}<=tracks,'editable native actions')
# Each scene is rest-authored; inspect deformed neck across walking poses.
for tr in rig.animation_data.nla_tracks:tr.mute=tr.name!='walk'
for frame in (1,7,13,19,25):
 bpy.context.scene.frame_set(frame);bpy.context.view_layer.update();dep=bpy.context.evaluated_depsgraph_get()
 ev=ob.evaluated_get(dep);mesh=ev.to_mesh()
 ck(all(math.isfinite(x) for v in mesh.vertices for x in v.co),'finite evaluated skin pose')
 ln=[(mesh.vertices[a].co-mesh.vertices[b].co).length for a,b in edges]
 ck(max(ln)<.10,'bounded continuous head edge at pose')
 ev.to_mesh_clear()
print('FOUNDER_SOURCE_QA',ob.name,len(comps),'head/hair/eye components',len(body),'continuous head faces',checks,'checks')
