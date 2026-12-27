"""Retopologize a physically missing African elephant calf flank strip identified by raycast."""
import bpy,bmesh,sys,json,numpy as np
from pathlib import Path
from mathutils import Vector
sys.path.insert(0,str(Path(__file__).resolve().parent))
from repair_domestic import render,duplicate_lod
for p0 in sys.argv[sys.argv.index('--')+1:]:
 p=Path(p0);bpy.ops.wm.open_mainfile(filepath=str(p));d=json.loads(p.with_name('manifest.json').read_text());rig=bpy.data.objects[d['id']+'_RIG'];hq=next(o for o in bpy.data.objects if o.type=='MESH' and o.name.endswith('_HQ'));r0=next(o for o in bpy.data.objects if o.type=='MESH' and o.name.endswith('_R0'));r1=next(o for o in bpy.data.objects if o.type=='MESH' and o.name.endswith('_R1'));hq.hide_set(False)
 bm=bmesh.new();bm.from_mesh(hq.data);oldv=len(bm.verts);bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=1e-5);seen=set();parts=[]
 for v in bm.verts:
  if v in seen or not any(e.is_boundary for e in v.link_edges):continue
  q=[v];seen.add(v);part=[];es=set()
  while q:
   a=q.pop();part.append(a)
   for e in a.link_edges:
    if not e.is_boundary:continue
    es.add(e);b=e.other_vert(a)
    if b not in seen:seen.add(b);q.append(b)
  parts.append((part,es))
 part,edges=max((x for x in parts if min(v.co.x for v in x[0])>.10 and max(v.co.y for v in x[0])-min(v.co.y for v in x[0])>.7),key=lambda x:len(x[0]))
 oldfaces=set(bm.faces);uv=bm.loops.layers.uv.active
 # Preserve neighboring UV on border first; UV discontinuities are normal around packed texture islands.
 adjacent={}
 for v in part:
  ls=[l for f in v.link_faces for l in f.loops if l.vert==v];adjacent[v]=[l[uv].uv.copy() for l in ls]
 result=bmesh.ops.holes_fill(bm,edges=list(edges),sides=0);faces=list(result['faces']);print('HOLE_FILL',len(part),len(edges),len(faces),flush=True)
 if not faces:raise RuntimeError('flank closure failed')
 # Use a contiguous patch of actual grey hide atlas, mapped longitudinally. This avoids distorted atlas island jumps.
 # Locate a valid adjacent textured triangle on the flank and use the center as the small texel anchor.
 ref=next(f for f in oldfaces if len(f.verts)==3 and all(v.co.x>.28 and .75<v.co.z<1.0 and -.08<v.co.y<.25 for v in f.verts))
 center=sum((l[uv].uv.copy() for l in ref.loops),Vector((0,0)))/len(ref.loops)
 for f in faces:
  f.smooth=True;f.material_index=ref.material_index
  for l in f.loops:l[uv].uv=center+Vector((l.vert.co.y*.018,(l.vert.co.z-1.05)*.025))
 # Retain original rig weights, fill only the existing opening and triangulate new surface.
 bmesh.ops.triangulate(bm,faces=faces,quad_method='BEAUTY',ngon_method='BEAUTY')
 bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));newv=len(bm.verts);newpoly=len(bm.faces)
 bm.to_mesh(hq.data);bm.free();hq.data.update();hq.data.validate(verbose=False,clean_customdata=False)
 # Recompute mobile R0 from the corrected welded surface; retain the existing district mesh.
 bpy.data.objects.remove(r0,do_unlink=True);r0=duplicate_lod(hq,rig,d['id'],'R0',3000)
 mat=hq.data.materials[0].copy();mat.name=d['id']+'_R0_retopo';r0.data.materials.clear();r0.data.materials.append(mat)
 for n in mat.node_tree.nodes:
  if n.type=='TEX_IMAGE':
   im=n.image.copy();im.name=d['id']+'_R0_REPAIR_'+n.name;im.scale(768,768);im.pack();n.image=im
 for o in [r0,hq,r1]:
  o.hide_set(False);o.hide_render=False
  # Ensure skin weights are finite and normalized after weld and simplification. Existing vertex groups only.
  for v in o.data.vertices:
   weights=sorted(((g.group,g.weight) for g in v.groups if g.weight>0),key=lambda x:x[1],reverse=True)[:4];total=sum(w for i,w in weights)
   if total<1e-8:raise ValueError((o.name,v.index,'unweighted'))
   for g in list(v.groups):o.vertex_groups[g.group].remove([v.index])
   for i,w in weights:o.vertex_groups[i].add([v.index],w/total,'REPLACE')
  o.data.validate(verbose=False,clean_customdata=False);o.data.update();o.data.calc_loop_triangles();d['triangle_counts'][o.name.split('_')[-1]]=len(o.data.loop_triangles)
 for t in rig.animation_data.nla_tracks:t.mute=True
 rig.animation_data.action=None
 for b in rig.pose.bones:b.matrix_basis.identity()
 bpy.context.scene.frame_set(1)
 render(hq,[r0,hq,r1],p.with_name('topology_HQ.png'));render(r0,[r0,hq,r1],p.with_name('topology_R0.png'));render(r0,[r0,hq,r1],p.with_name('topology_front.png'),(1,-1.8,.40))
 for o in [r0,hq,r1]:o.hide_set(o!=r0);o.hide_render=o!=r0
 bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(p),compress=True)
 d['flank_topology_repair']={'boundary_vertices':len(part),'boundary_edges':len(edges),'filled_polygons':len(faces),'original_vertices':oldv,'welded_vertices':newv,'after_polygons':newpoly};d.pop('skin_repair',None);p.with_name('manifest.json').write_text(json.dumps(d,indent=2));print('RETOPO_OK',d['triangle_counts'],flush=True)
