"""Detailed original-shape geology stocks. Four canonical IDs. Independent
Blender masters, three runtime LODs and deterministic original mineral PBR maps.
No new resource, harvesting or gameplay behavior."""
import bpy,bmesh,sys,math,json,hashlib
from pathlib import Path
from mathutils import Vector,Matrix,noise
import numpy as np
from PIL import Image
ROOT=Path(__file__).resolve().parent;OUT=ROOT/'candidates';OUT.mkdir(exist_ok=True)
SOURCES={
 'PRS-000122':dict(name='Limestone rubble',dims=(1.05208188,1.01188758,.41864401),components=7,kind='limestone'),
 'PRS-000129':dict(name='Granite boulder stock',dims=(1.13639861,1.00538647,.39999999),components=5,kind='granite'),
 'PRS-000130':dict(name='Basalt column fragments',dims=(.83796322,.76567611,.42252787),components=5,kind='basalt'),
 'PRS-000131':dict(name='Obsidian glass fragments',dims=(.98946965,.63114464,.21658599),components=6,kind='obsidian')}
ID,TIER=sys.argv[sys.argv.index('--')+1:sys.argv.index('--')+3];S=SOURCES[ID];kind=S['kind'];rank={'MASTER':0,'R0':1,'R1':2,'R2':3}[TIER]
src=ROOT/'source_original'/'Legacy_Rocks_010.glb';expected_sha='c9092aae3f8c7f906c3bd6eb4a0d8ba74a70f503b75e757b61820a2b72168314';assert hashlib.sha256(src.read_bytes()).hexdigest()==expected_sha
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(src));original=bpy.data.objects[ID+'_R0'];M=original.matrix_world.copy()
bm=bmesh.new();bm.from_mesh(original.data);bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.00001);bm.verts.ensure_lookup_table();bm.verts.index_update();bm.faces.ensure_lookup_table()
seen=set();components=[]
for v in bm.verts:
 if v in seen:continue
 q=[v];seen.add(v)
 for cur in q:
  for e in cur.link_edges:
   w=e.other_vert(cur)
   if w not in seen:seen.add(w);q.append(w)
 vs=list(q);lookup={v:i for i,v in enumerate(vs)};faces=[]
 for face in bm.faces:
  if all(w in lookup for w in face.verts):faces.append(tuple(lookup[w] for w in face.verts))
 components.append(([tuple(M@v.co) for v in vs],faces))
bm.free();assert len(components)==S['components'],(ID,len(components))
for o in list(bpy.data.objects):bpy.data.objects.remove(o,do_unlink=True)
# Explicit deterministic textures with material-specific mineral characteristics.
n=(1024,512,256,128)[rank];r=np.random.default_rng(int(ID[-6:])+20261230);y,x=np.indices((n,n),dtype=np.float32);u=x/n;v=y/n
def rg(rows,cols=None):
 cols=cols or rows;a=r.normal(0,1,(rows,cols)).astype(np.float32);a=np.asarray(Image.fromarray(a,'F').resize((n,n),Image.Resampling.BICUBIC),dtype=np.float32);return a/max(.01,a.std())
micro=rg(220);fine=rg(95);mid=rg(34);broad=rg(11);speck=r.normal(0,1,(n,n)).astype(np.float32)
if kind=='limestone':
 # Warm chalky calcite, irregular pores and faint sedimentation bands.
 band=np.sin((v+.018*np.sin(u*math.tau*2)+mid*.003)*math.tau*13)
 pores=np.clip(-micro-1.30,0,3)
 field=broad*.8+mid*1.2+fine*.7+micro*.35-pores*2+band*.40
 delta=broad*9+mid*7+fine*4-pores*16+band*2
 color=np.array((174,169,151))[None,None,:]+delta[:,:,None];rough=.86+field*.025;normal_strength=.23
elif kind=='granite':
 # Distinct feldspar, quartz and mica grain phases. Finer mineral flecks extend across coarse clusters.
 minerals=rg(138);min2=rg(176);microdots=np.clip(-micro-.8,0,2.5)
 q=np.clip((minerals-.22)*2.3,0,1);feld=np.clip((min2-.45)*1.9,0,1);mica=np.clip((-minerals-.72)*2.5,0,1)
 base=np.zeros((n,n,3),np.float32)+np.array((122,121,118))
 color=base+q[:,:,None]*np.array((70,68,64))+feld[:,:,None]*np.array((40,20,12))-mica[:,:,None]*np.array((73,74,75))+broad[:,:,None]*7-microdots[:,:,None]*6
 # Grain color dominates; mineral hardness is not represented as fluffy surface height.
 field=minerals*.28+min2*.19+micro*.10+mid*.72;rough=.77+field*.042;normal_strength=.085
elif kind=='basalt':
 # Dense dark gray-blue volcanic stone; subtle oxidation, vertical mineral streaking and micropores.
 streak=rg(15,110);pores=np.clip(-micro-1.1,0,3);field=mid*.65+fine*.7+micro*.45+streak*.25-pores*1.4
 oxid=np.clip(broad+.45,0,2.5)
 delta=mid*7+fine*4+streak*3-pores*11
 color=np.array((73,79,82))[None,None,:]+delta[:,:,None]+oxid[:,:,None]*np.array((9,4,-2));rough=.82+field*.035;normal_strength=.18
else:
 # Obsidian is nonmetallic volcanic glass. Subtle conchoidal arcs, nearly black glass, rougher weathered chips.
 arc=np.zeros((n,n),np.float32)
 for a,b in ((.17,.20),(.83,.65)):
  dist=np.sqrt(((u-a)*.88)**2+((v-b)*1.12)**2)
  arc+=np.sin(dist*math.tau*26+mid*.18)*np.exp(-dist*2.1)
 field=arc*.76+fine*.14+micro*.05;delta=broad*2+mid*1.4+fine*.6+arc*1.2
 color=np.array((23,28,30))[None,None,:]+delta[:,:,None];rough=.15+np.clip(mid*.035+arc*.022,-.04,.09);normal_strength=.065
color=np.clip(color,0,255).astype(np.uint8);dy,dx=np.gradient(field);normal=np.stack((-dx*normal_strength,-dy*normal_strength,np.ones_like(field)),axis=-1);normal/=np.linalg.norm(normal,axis=2,keepdims=True)
paths=[]
for suffix,data,ext in [('albedo',color,'jpg'),('normal',np.clip(normal*127.5+127.5,0,255).astype(np.uint8),'png'),('roughness',np.clip(rough*255,0,255).astype(np.uint8),'jpg')]:
 p=OUT/f'{ID}_{TIER}_{suffix}.{ext}';im=Image.fromarray(data);im.save(p,quality=94,subsampling=0) if ext=='jpg' else im.save(p,optimize=True);paths.append(p)
mat=bpy.data.materials.new(kind.title()+' mineral PBR');mat.use_nodes=True;nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Metallic'].default_value=0.;bs.inputs['IOR'].default_value=1.48 if kind=='obsidian' else 1.52
for p,role,space in zip(paths,('Base Color','Normal','Roughness'),('sRGB','Non-Color','Non-Color')):
 t=nt.nodes.new('ShaderNodeTexImage');t.image=bpy.data.images.load(str(p));t.image.colorspace_settings.name=space;t.image.pack()
 if role=='Normal':
  nm=nt.nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.75 if kind!='obsidian' else .48;nt.links.new(t.outputs['Color'],nm.inputs['Color']);nt.links.new(nm.outputs['Normal'],bs.inputs['Normal'])
 else:nt.links.new(t.outputs['Color'],bs.inputs[role])
objects=[]
def apply(obj,modifier):
 bpy.context.view_layer.objects.active=obj;bpy.ops.object.modifier_apply(modifier=modifier.name)
for k,(vertices,faces) in enumerate(components):
 m=bpy.data.meshes.new(f'{kind} source piece {k+1}');m.from_pydata(vertices,[],faces);m.update();o=bpy.data.objects.new(m.name,m);bpy.context.collection.objects.link(o);m.materials.append(mat)
 old=np.array(vertices,float);oldlo=old.min(0);oldhi=old.max(0);center=Vector((oldlo+oldhi)/2);extent=np.asarray(oldhi-oldlo);size=float(max(extent));amp=float(min(extent))
 bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
 if kind=='granite':
  sub=o.modifiers.new('Rounded naturally weathered boulder','SUBSURF');sub.subdivision_type='CATMULL_CLARK';sub.levels=(3,2,1,0)[rank];sub.render_levels=sub.levels
  if sub.levels:apply(o,sub)
  else:o.modifiers.remove(sub)
 else:
  # Preserve angular fracture/column planes; bevel only real edges. Coplanar source triangulation is left intact.
  if rank<3:
   bevel=o.modifiers.new('Natural fractured edge rounding','BEVEL');bevel.width=size*({'limestone':.035,'basalt':.020,'obsidian':.010}[kind]);bevel.segments=(3,2,1)[rank];bevel.limit_method='ANGLE';bevel.angle_limit=.16;apply(o,bevel)
  levels=(3,2,1,0)[rank] if kind in ('limestone','basalt') else (2,1,0,0)[rank]
  if levels:
   sub=o.modifiers.new('Surface relief topology','SUBSURF');sub.subdivision_type='SIMPLE';sub.levels=levels;sub.render_levels=levels;apply(o,sub)
 m=o.data;m.update();freq={'limestone':8,'granite':5,'basalt':7,'obsidian':8}[kind]
 if rank<3:
  for vi in m.vertices:
   p=vi.co-center;normalized=p/max(size,.01);q=normalized*freq+Vector((k*7.1,2.6,5.9))
   a=noise.noise_vector(q,noise_basis='PERLIN_ORIGINAL').x
   finev=noise.noise_vector(q*3.1,noise_basis='PERLIN_ORIGINAL').y
   # Lower amplitude for dense basalt and sharp glass; stronger for weathered granite and limestone.
   strength={'limestone':.043,'granite':.028,'basalt':.019,'obsidian':.010}[kind]
   vi.co+=vi.normal*(amp*strength*(a+.28*finev))
 # Reduce the dense relief topology before UV mapping; never erase a canonical stock piece.
 m.calc_loop_triangles()
 budget={'R0':1200,'R1':420,'R2':180}.get(TIER)
 if budget and len(m.loop_triangles)>budget:
  dec=o.modifiers.new('Bounded runtime mineral topology','DECIMATE');dec.ratio=budget*.96/len(m.loop_triangles);apply(o,dec);m=o.data;m.update()
 # Match each source component bounds exactly: shape and pile arrangement remain distinct.
 now=np.array([tuple(v.co) for v in m.vertices]);lo=now.min(0);hi=now.max(0);now=(now-lo)/np.maximum(hi-lo,1e-8)*extent+oldlo
 for v,p in zip(m.vertices,now):v.co=Vector(p)
 m.update()
 # Flat fracture planes, smooth rounded granite. Preserve edge shading for dense glass.
 if kind=='granite':
  for p in m.polygons:p.use_smooth=True
 else:
  for p in m.polygons:p.use_smooth=False
 # Assign actual UVs using angular mapping for rounded granite and per-face planar metric mapping for fractures.
 uv=m.uv_layers.new(name='Mineral UV')
 for poly in m.polygons:
  norm=poly.normal
  # Metric planar projection, including rounded boulders: avoids spherical-pole grain stretching.
  na=max(range(3),key=lambda i:abs(norm[i]));columns=[i for i in range(3) if i!=na];a,b=columns
  for li in poly.loop_indices:
   p=m.vertices[m.loops[li].vertex_index].co
   uv.data[li].uv=(p[a]*2.8+k*.193,p[b]*2.8+k*.127)
 o['canonical_visual_id']=ID;o['source_piece']=k+1;objects.append(o)
# Original source pile centered and grounded; per-component size preserves all four separate species/material stock silhouettes.
V=np.array([tuple(v.co) for o in objects for v in o.data.vertices]);lo=V.min(0);hi=V.max(0);target=np.array(S['dims'])
offset=(lo+hi)/2;offset[2]=lo[2];scale=target/(hi-lo)
for o in objects:
 for vi in o.data.vertices:vi.co=Vector((np.array(vi.co)-offset)*scale)
 o.data.update()
if rank:
 bpy.ops.object.select_all(action='DESELECT')
 for o in objects:o.select_set(True)
 bpy.context.view_layer.objects.active=objects[0];bpy.ops.object.join();o=bpy.context.object;o.name=f'{ID}_FP_GEO_{TIER}';o['canonical_visual_id']=ID;o['source_component_count']=len(components);o['tier']=TIER;objects=[o]
 # Clean degenerate loose geometry from modifier evaluation only; never remove valid stock pieces.
 bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.triangulate(bm,faces=list(bm.faces))
 invalid=[f for f in bm.faces if f.calc_area()<1e-11]
 if invalid:bmesh.ops.delete(bm,geom=invalid,context='FACES_ONLY')
 loose=[v for v in bm.verts if not v.link_faces]
 if loose:bmesh.ops.delete(bm,geom=loose,context='VERTS')
 bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free();o.data.update()
tris=0
for o in objects:o.data.calc_loop_triangles();tris+=len(o.data.loop_triangles)
name=f'{ID}_FP_GEO_{TIER}';meta=dict(id=ID,tier=TIER,triangles=tris,source_components=len(components),dimensions_blender_m=list(S['dims']),source_sha256=expected_sha,texture_cap=n,kind=kind,parts=len(objects))
if rank==0:bpy.ops.wm.save_as_mainfile(filepath=str(OUT/(name+'.blend')))
else:
 bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),export_format='GLB',export_extras=True,export_yup=True,export_animations=False);meta['bytes']=(OUT/(name+'.glb')).stat().st_size
(OUT/(name+'.json')).write_text(json.dumps(meta,indent=2)+'\n');print('GEO_BUILD',json.dumps(meta),flush=True)
