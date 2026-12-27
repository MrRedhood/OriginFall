import bpy, math, os, sys, json, hashlib, collections, bmesh, numpy as np
from mathutils import Vector
from pathlib import Path
SCRIPT=Path(__file__).resolve().parent
# Set these for clean, repeatable Blender builds outside this authoring workspace.
ROOT=Path(os.environ.get('ORIGINFALL_JUV_OUTPUT_DIR',str(SCRIPT))).resolve()
_default=SCRIPT.parent/'life_animals/project/animal_assets'
if not _default.exists() and len(SCRIPT.parents)>=4:_default=SCRIPT.parents[3]/'assets/runtime/fauna'
SOURCE=Path(os.environ.get('ORIGINFALL_ADULT_FAUNA_DIR',str(_default))).resolve()
specs=[
 ('African_Elephant','FAU-000001','African elephant calf','elephant',.43, .88,.90,.83,1.16),
 ('Asian_Elephant','FAU-000002','Asian elephant calf','elephant',.44,.89,.90,.84,1.17),
 ('African_Lion','FAU-000003','African lion cub','lion',.45,.82,.86,.80,1.23),
 ('Bengal_Tiger','FAU-000004','Bengal tiger cub','cat',.44,.84,.87,.80,1.22),
 ('Grey_Wolf','FAU-000006','Grey wolf pup','dog',.45,.84,.87,.79,1.25),
 ('Red_Fox','FAU-000007','Red fox kit','dog',.43,.82,.87,.77,1.24),
 ('Brown_Bear','FAU-000008','Brown bear cub','bear',.43,.83,.92,.79,1.25),
 ('Giraffe','FAU-000014','Giraffe calf','giraffe',.53,.82,.82,.96,1.15),
 ('Zebra','FAU-000015','Zebra foal','foal',.56,.83,.78,1.02,1.13),
 ('Reindeer','FAU-000028','Reindeer calf','deer',.48,.83,.78,1.02,1.17),
 ('Deer','FAU-000030','Red deer fawn','deer',.47,.83,.78,1.02,1.17),
]
def smooth(a,b,x):
 t=max(0,min(1,(x-a)/(b-a)));return t*t*(3-2*t)
def sha(p):
 return hashlib.sha256(p.read_bytes()).hexdigest()
def setup_render(mesh,adult=False):
 scene=bpy.context.scene;scene.world=scene.world or bpy.data.worlds.new('QA world')
 scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='TEXTURE';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.cavity_type='BOTH';scene.display.shading.background_type='WORLD';scene.world.color=(.13,.13,.13)
 scene.render.image_settings.file_format='PNG';scene.render.film_transparent=True;scene.render.resolution_percentage=100;scene.render.resolution_x=480;scene.render.resolution_y=480
 bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
 coords=[v.co for v in mesh.data.vertices]; mins=Vector([min(v[i] for v in coords) for i in range(3)]); maxs=Vector([max(v[i] for v in coords) for i in range(3)]);center=(mins+maxs)/2;size=max(maxs-mins)
 cam.location=center+Vector((1,-.60,.31))*size*3.0;cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=size*1.25
 return cam
def render(mesh,others,path,cam=None):
 for o in others:o.hide_render=o!=mesh
 if cam is None:cam=setup_render(mesh)
 bpy.context.scene.render.filepath=str(path)
 bpy.ops.render.render(write_still=True)
 bpy.data.objects.remove(cam,do_unlink=True)
 for o in others:o.hide_render=False
def islands(o):
 v=o.data.vertices;seams=collections.defaultdict(list);edges=collections.defaultdict(set)
 for a in v:seams[tuple(round(x,4) for x in a.co)].append(a.index)
 for e in o.data.edges:
  a,b=e.vertices;edges[a].add(b);edges[b].add(a)
 for group in seams.values():
  for a in group[1:]:edges[group[0]].add(a);edges[a].add(group[0])
 seen=set();parts=[]
 for a in v:
  if a.index in seen:continue
  stack=[a.index];seen.add(a.index);part=[]
  while stack:
   k=stack.pop();part.append(k)
   for j in edges[k]-seen:seen.add(j);stack.append(j)
  coords=[v[k].co for k in part]
  parts.append((part,[min(c[i] for c in coords) for i in range(3)],[max(c[i] for c in coords) for i in range(3)]))
 return sorted(parts,key=lambda a:len(a[0]),reverse=True)
def strip_mature_features(o,kind,head,sh):
 parts=islands(o);delete=set();removed=[]
 for ids,lo,hi in parts[1:]:
  if kind=='deer' and lo[2]>head.z+.035 and hi[2]-lo[2]>.25 and len(ids)>30:remove=True
  elif kind=='lion' and len(ids)>100 and lo[1]>head.y*1.35 and hi[1]<head.y*.20 and hi[2]-lo[2]>.50:remove=True
  elif kind=='elephant' and len(ids)>15 and hi[1]<-abs(head.y)*2.0 and hi[2]<head.z*1.02 and lo[2]>sh*.72 and (hi[0]<-.05 or lo[0]>.05) and hi[1]-lo[1]>.40:remove=True
  else:remove=False
  if remove:delete.update(ids);removed.append({'vertices':len(ids),'min':lo,'max':hi})
 if delete:
  bm=bmesh.new();bm.from_mesh(o.data);bm.verts.ensure_lookup_table();bmesh.ops.delete(bm,geom=[bm.verts[i] for i in delete],context='VERTS');bm.to_mesh(o.data);bm.free();o.data.update()
 return removed
def coat_variant(o,kind,adult,sh,head):
 # Repaint actual UV texels using interpolated rest positions; no new procedural shader.
 if adult not in ('FAU-000003','FAU-000030','FAU-000002','FAU-000001','FAU-000007','FAU-000028'):return
 mat=o.data.materials[0];node=next(n for n in mat.node_tree.nodes if n.type=='TEX_IMAGE' and n.image.colorspace_settings.name!='Non-Color')
 im=node.image;w,h=im.size[:];pixels=np.empty(w*h*4,dtype=np.float32);im.pixels.foreach_get(pixels);pixels=pixels.reshape((h,w,4));uv=o.data.uv_layers.active.data
 o.data.calc_loop_triangles()
 for tri in o.data.loop_triangles:
  tx=np.array([[uv[i].uv.x*(w-1),uv[i].uv.y*(h-1)] for i in tri.loops]);points=np.array([o.data.vertices[i].co[:] for i in tri.vertices]);lo=np.maximum(0,np.floor(tx.min(axis=0)).astype(int));hi=np.minimum([w-1,h-1],np.ceil(tx.max(axis=0)).astype(int))
  if (hi<lo).any():continue
  xx,yy=np.meshgrid(np.arange(lo[0],hi[0]+1),np.arange(lo[1],hi[1]+1));p=tx[0];u=tx[1]-p;v=tx[2]-p;den=u[0]*v[1]-u[1]*v[0]
  if abs(den)<1e-6:continue
  t=((xx-p[0])*v[1]-(yy-p[1])*v[0])/den;r=(u[0]*(yy-p[1])-u[1]*(xx-p[0]))/den;mask=(t>=-.01)&(r>=-.01)&(t+r<=1.01)
  if not mask.any():continue
  xyz=points[0]+t[mask,None]*(points[1]-points[0])+r[mask,None]*(points[2]-points[0]);x,y,z=xyz.T;rr=yy[mask];cc=xx[mask];clr=pixels[rr,cc,:3]
  if adult=='FAU-000030':
   def ss(a,b,t):
    k=np.clip((t-a)/(b-a),0,1);return k*k*(3-2*k)
   blend=ss(sh*.40,sh*.67,z)*(1-ss(sh*1.15,sh*1.43,z))*ss(-.57,-.28,y)*(1-ss(.58,.81,y))*ss(.035,.13,abs(x))
   torso=blend>.55;tint=np.clip(clr*[1.13,.99,.78]+[.040,.018,.008],0,1);clr=clr*(1-blend[:,None])+tint*blend[:,None]
   # Pale discrete spot clusters in lateral body coat, not full-body whitewash.
   dot=np.zeros(len(x),dtype=bool)
   for row,zz in enumerate((sh*.83,sh*.99,sh*1.12)):
    for j,cy in enumerate((-.29,-.13,.04,.21,.38,.55)):
     cy+=.027*(row%2)+.018*math.sin(row*11+j*19);zz1=zz+.025*math.cos(row*7+j*17);radius=.025+.010*((j+row)%3)
     dot|=((y-cy)/radius)**2+((z-zz1)/(radius*.76))**2<1
   dot&=torso;clr[dot]=clr[dot]*.30+np.array([.65,.55,.39])*.70
  elif adult=='FAU-000003':
   torso=(z>sh*.49)&(y>-.86)&(y<.75)
   clr[torso]=np.clip(clr[torso]*[1.1,1.08,1.1]+[.052,.035,.018],0,1)
   dot=(np.sin(y*52+z*11)*np.cos(z*52-y*16)>.77)&torso
   clr[dot]*=.73
  elif kind=='elephant':
   skin=(clr.mean(axis=1)<.22);clr[skin]=np.clip(clr[skin]*1.30+[.038,.027,.017],0,1)
   # Remove residual ivory tusk-root stain baked into adult main-body atlas.
   stain=(y < head.y*1.9)&(z>sh*.82)&(z<sh*1.31)&(abs(x)>sh*.08)&(abs(x)<sh*.35)&(clr[:,0]>.22)&(clr[:,1]>.18)
   clr[stain]=clr[stain]*.20+[.065,.050,.037]
  elif adult in ('FAU-000007','FAU-000028'):
   body=(z>sh*.30)&(y>head.y*.95)
   clr[body]=np.clip(clr[body]*([.82,.86,.93] if adult=='FAU-000007' else [1.05,.92,.79])+[.02,.01,.005],0,1)
  pixels[rr,cc,:3]=clr
 im.pixels.foreach_set(pixels.reshape(-1));im.update();im.pack()
 node.select=True;mat.node_tree.nodes.active=node

def process(i,spec):
 base,adult,name,kind,s,bs,ys,zs,hs=spec;id=f'JUV-{adult}';p=ROOT/id;p.mkdir(exist_ok=True)
 src=SOURCE/(base+'_mobile.glb')
 bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(src))
 arm=next(o for o in bpy.data.objects if o.type=='ARMATURE')
 meshes=[o for o in bpy.data.objects if o.type=='MESH' and o.parent==arm and o.name.startswith(adult)]
 for o in list(bpy.data.objects):
  if o.type=='MESH' and o not in meshes:bpy.data.objects.remove(o,do_unlink=True)
 assert len(meshes)==2
 r0=next(o for o in meshes if o.name.endswith('_R0'));r1=next(o for o in meshes if o.name.endswith('_R1'))
 old={b.name:(b.head_local.copy(),b.tail_local.copy(),b.matrix_local.to_3x3().copy()) for b in arm.data.bones}
 head=old['head'][0];pelv=old['pelvis'][0];chest=old.get('chest',old['spine'])[0];extents=[min(v.co.z for v in r0.data.vertices),max(v.co.z for v in r0.data.vertices)]
 sh=old['frontLUpper'][0].z;abshead=abs(head.y);top=extents[1]
 # Reset rest pose for the before/after meshes. Use same adult baked texture UV atlas.
 action=arm.animation_data.action;arm.animation_data.action=None
 for t in arm.animation_data.nla_tracks:t.mute=True
 for b in arm.pose.bones:b.matrix_basis.identity()
 bpy.context.view_layer.update()
 render(r0,meshes,p/'adult.png')
 removed={o.name:strip_mature_features(o,kind,head,sh) for o in meshes}
 for o in meshes:coat_variant(o,kind,adult,sh,head)
 def warp(co,mesh=False):
  x,y,z=co
  # shorter trunk and barrel in y, broad juvenile cranium/head; separate leg/torso proportions.
  # Masks are smooth to avoid discontinuities at neck and upper limbs.
  front=smooth(abshead*.57,abshead*.99,-y)
  high=smooth(sh*.68,sh*.99,z)
  headmask=front*high
  foot=1-smooth(sh*.08,sh*.34,z)
  # Long-legged foals and fawns keep more standing leg height relative to smaller thorax.
  if kind in ('foal','deer','giraffe'):
   nz=z*zs if z<=sh else sh*zs+(z-sh)*(.72 if kind=='giraffe' else .82)
   nx=x*(bs+headmask*(hs-bs)+foot*.06)
  else:
   nz=z*zs
   nx=x*(bs+headmask*(hs-bs)+foot*.12)
  ny=y*ys
  if kind in ('lion','cat','dog','bear'):
   nx*=1+headmask*.12
   nz+=sh*.09*headmask
   ny-=max(0,y-pelv.y)*.12
  # Shorter muzzle; rounded skull gets height relative to head center.
  ny+=max(0,-(y-head.y))*(.19 if kind in ('cat','lion','dog','bear','deer','foal') else .08)*headmask
  nz+=(z-head.z)*headmask*(hs-1)*.64
  if kind=='elephant':
   # Juvenile trunk shortens, head relatively broad; truncate long adult tusk silhouette with a smooth regional blend.
   hh=smooth(abshead*1.30,abshead*2.0,-y)
   ny+=max(0,-(y-head.y))*.13*hh
   trunk=hh*(1-smooth(sh*.25,sh*.92,z))*max(0,1-abs(x)/(sh*.55))
   nz+=sh*.13*trunk
   if False and mesh:
    tusk=smooth(sh*.11,sh*.24,abs(x))*(1-smooth(sh*.28,sh*.43,abs(x)))*smooth(abshead*1.75,abshead*2.65,-y)*(1-smooth(sh*.85,sh*1.25,z))
    ny+=max(0,-(y-head.y))*.55*tusk
  if False and kind=='lion' and mesh:
   # Compress bulky adult mane around neck away from face. 
   mane=(1-smooth(abshead*.74,abshead*.99,-y))*smooth(abshead*.27,abshead*.54,-y)*smooth(sh*.58,sh*.93,z)
   nx*=1-.32*mane
   nz-=sh*.09*mane
  if False and kind=='deer' and mesh:
   # Newborn fawns have no branching adult antler silhouette: smoothly shrink the high skull growth toward the brow.
   ant=smooth(head.z+.08,head.z+.35,z)*smooth(abshead*.43,abshead*.87,-y)
   nx*=1-.70*ant
   nz-=max(0,z-(head.z+.11))*.79*ant
   ny+=(head.y*ys-ny)*.24*ant
  if kind=='giraffe' and mesh:
   tip=smooth(head.z+.16,head.z+.36,z);nz-=max(0,z-head.z-.14)*.5*tip
  return Vector((nx*s,ny*s,nz*s))
 original_coords={o.name:[v.co.copy() for v in o.data.vertices] for o in meshes}
 warped={o.name:[warp(v,True) for v in original_coords[o.name]] for o in meshes}
 ground=min(v.z for v in warped[r0.name]);ground=min(ground,min(v.z for v in warped[r1.name]))
 offset=Vector((0,0,-ground))
 for mesh in meshes:
  for v,co in zip(mesh.data.vertices,warped[mesh.name]):v.co=co+offset
  mesh.data.update()
 # Retarget existing bone rest geometry to match spatial juvenile shape. Preserve local orientation roll.
 bpy.context.view_layer.objects.active=arm;arm.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
 for b in arm.data.edit_bones:b.use_connect=False
 for b in arm.data.edit_bones:
  a,c,M=old[b.name];b.head=warp(a)+offset;b.tail=warp(c)+offset
  if (b.tail-b.head).length<1e-6:b.tail=b.head+Vector((0,.01,0))
  b.align_roll(M@Vector((0,0,1)))
 bpy.ops.object.mode_set(mode='OBJECT')
 # Keep age-appropriate real adult-derived motion. Exclude reproductive/display, adult threat+death clips.
 allowed_terms=('idle','walk','trot','run','feed','graze','drink','rest','rise','groom','social','flee','bolt','alert','freeze','play','sniff','browse','paddle','forage')
 keep=[]
 for track in list(arm.animation_data.nla_tracks):
  ac=track.strips[0].action if len(track.strips) else None
  nm=track.name.lower()
  if ac and any(t in nm for t in allowed_terms) and not any(w in nm for w in ('court','rut','guard','threat','defen','attack','death','hurt','fight','roar','pounce','display','antler')):
   keep.append((track.name,ac));track.mute=True
  else:arm.animation_data.nla_tracks.remove(track)
 # Translate animation deltas into the juvenile unit scale, rotational channels use inherited local rest orientation.
 for nm,ac in keep:
  ac.name=nm
  for f in ac.fcurves:
   if f.data_path.endswith('.location'):
    for k in f.keyframe_points:k.co.y*=s;k.handle_left.y*=s;k.handle_right.y*=s
  ac.use_fake_user=True
 for ac in list(bpy.data.actions):
  if ac not in [a for _,a in keep]:bpy.data.actions.remove(ac)
 arm.name=id+'_RIG';arm.data.name=id+'_Armature'
 for o in meshes:
  tier='R0' if o==r0 else 'R1';o.name=id+'_'+tier;o.data.name=id+'_'+tier+'_Mesh';o['species_id']=adult;o['life_stage']='juvenile';o['variant_id']=id
  o['source_adult_sha256']=sha(src)
 # source keeps only those clips and authored juvenile proportions, packed actual atlas.
 arm.animation_data.action=None
 for b in arm.pose.bones:b.matrix_basis.identity()
 bpy.context.view_layer.update()
 # Render the R0 juvenile; visual texture is from authorized adult baked UV with age adjustments geometry.
 render(r0,meshes,p/'juvenile.png')
 # Export real selected animated nodes with compressed PNG atlases. Avoid Icosphere helper.
 bpy.ops.object.select_all(action='DESELECT')
 for o in [arm]+meshes:o.hide_set(False);o.select_set(True)
 bpy.context.view_layer.objects.active=arm
 bpy.ops.file.pack_all()
 bpy.ops.wm.save_as_mainfile(filepath=str(p/(base+'_juvenile.blend')),compress=True)
 bpy.ops.export_scene.gltf(filepath=str(p/(base+'_juvenile.glb')),export_format='GLB',use_selection=True,export_extras=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_force_sampling=True)
 triangles={}
 for o in meshes:o.data.calc_loop_triangles();triangles[o.name.split('_')[-1]]=len(o.data.loop_triangles)
 result={'id':id,'name':name,'adult_id':adult,'adult_path':f'assets/runtime/fauna/{base}_mobile.glb','adult_sha256':sha(src),'source_blend':base+'_juvenile.blend','runtime_glb':base+'_juvenile.glb','bones':len(arm.data.bones),'clips':[a for a,b in keep],'triangle_counts':triangles,'nominal_scale':s,'adult_height':extents[1]-extents[0],'juvenile_height':max(v.co.z for v in r0.data.vertices)-min(v.co.z for v in r0.data.vertices),'mature_features_removed':removed,'rest_shape_warp':{'body_width':bs,'longitudinal':ys,'leg_height':zs,'head_relative':hs,'kind':kind},'limitations':'Representative juvenile mobile art; adult UV textures adapted for selected juvenile coat and retained for others, no HQ master, no independent biological age thresholds or juvenile-exclusive animation authoring.'}
 assert len(keep)>=5
 (p/'manifest.json').write_text(json.dumps(result,indent=2))
 print('FINISHED',id,name,len(keep),triangles,flush=True)
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
for i,a in enumerate(specs,1):
 if args and str(i) not in args:continue
 process(i,a)
