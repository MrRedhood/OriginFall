"""Close-only anatomical refinement of canonical livestock.

Use exact native baseline rig and original UVs. Preserve standard R0/R1 packs.
Species-specific sculpt parameters and local bone weights avoid global rescale.
No added simulation/canon and no new primary animal IDs.
"""
import bpy,json,pathlib,sys,math
from mathutils import Vector
ROOT=pathlib.Path(__file__).resolve().parents[4]
args=sys.argv[sys.argv.index('--')+1:];base=pathlib.Path(args[0]);selected=args[1:] or ['PAN-000023','FAU-000001','FAU-000004']
reg=json.loads((base/'world_generation/game/data/animal_animation_bindings.json').read_text())['animals']
def G(x,c,w):return math.exp(-((x-c)/w)**2)
def ww(v,names,groups):return min(1,sum(g.weight for g in v.groups if groups[g.group] in names))
def sculpt(a,ob):
 groups={i:g.name for i,g in enumerate(ob.vertex_groups)}
 for v in ob.data.vertices:
  x,y,z=v.co;body=ww(v,{'pelvis','spine','chest'},groups);neck=ww(v,{'neck','neckA','neckB','neckC'},groups);head=ww(v,{'head'},groups);ear=ww(v,{'earL','earR'},groups)
  def limb(side):return ww(v,{side+'LUpper',side+'RUpper'},groups)
  if a=='PAN-000023':
   # Fit the native chestnut horse: defined withers, broad shoulder and
   # hindquarters, tucked flank, less cylindrical neck and compact muzzle.
   shoulder=G(y,-.57,.34)*G(z,1.46,.38);rib=G(y,.09,.46)*G(z,1.27,.36)
   hind=G(y,.65,.32)*G(z,1.38,.34);flank=G(y,.40,.26)*G(z,1.15,.23)
   v.co.x=x*(1+body*(.095*shoulder+.038*rib+.078*hind-.060*flank))
   v.co.z=z+body*(.048*G(y,-.64,.29)*G(z,1.76,.23)-.038*G(y,.37,.31)*G(z,.91,.15))
   v.co.x*=1+limb('hind')*.05*G(z,1.33,.29)+limb('front')*.055*G(z,1.37,.29)
   v.co.x*=1-neck*.055*G(y,-.81,.34)*G(z,1.68,.45)
   cheek=head*G(y,-1.29,.23)*G(z,1.90,.23);nose=head*G(y,-1.59,.15)*G(z,1.58,.18)
   v.co.x*=1+.08*cheek+.065*nose;v.co.y-=.027*nose;v.co.z+=.016*head*G(y,-1.45,.18)*G(z,1.87,.17)
  elif a=='FAU-000001':
   # Elephant: heavy shoulders and girth, tapered flank, gently vaulted
   # forehead. Keep legacy tusks, thin ears, trunk and weight-bearing feet.
   shoulder=G(y,-.88,.65)*G(z,2.49,.78);rib=G(y,.20,.95)*G(z,2.12,.70);flank=G(y,1.10,.57)*G(z,1.88,.48)
   v.co.x=x*(1+body*(.070*shoulder+.050*rib-.030*flank))
   v.co.z=z+body*(.057*G(y,-.65,.65)*G(z,3.25,.31)-.052*G(y,.42,.92)*G(z,1.16,.23))
   forehead=head*G(y,-1.88,.58)*G(z,3.10,.43);v.co.x*=1+.052*forehead;v.co.z+=.043*forehead
   v.co.x*=1+.050*(limb('front')+limb('hind'))*G(z,.55,.32)
   # Maintain original forward tusk length under subdivision. This is
   # conservative local directional compensation, no extra anatomy.
   if y<-3.30 and z>1.45:v.co.y-=.080*G(z,1.91,.38)*max(0,min(1,(-y-3.30)/.7))
  else:
   # Tiger: feline shoulder blade, tucked waist, haunches and broad paw
   # profile. Stripes remain from the original atlas.
   shoulder=G(y,-.48,.26)*G(z,.92,.29);rib=G(y,-.03,.36)*G(z,.80,.25);flank=G(y,.45,.26)*G(z,.70,.22);hind=G(y,.71,.28)*G(z,.86,.27)
   v.co.x=x*(1+body*(.095*shoulder+.025*rib-.067*flank+.08*hind))
   v.co.z=z+body*(.032*G(y,-.51,.26)*G(z,1.13,.15)-.031*G(y,-.14,.40)*G(z,.55,.20)+.036*G(y,.46,.23)*G(z,.56,.13))
   v.co.x*=1+.060*limb('front')*G(z,.83,.22)+.055*limb('hind')*G(z,.77,.22)
   jowl=head*G(y,-1.02,.23)*G(z,.95,.17);nose=head*G(y,-1.35,.12)*G(z,.89,.14)
   v.co.x*=1+.080*jowl+.05*nose;v.co.y-=.014*nose
for aid in selected:
 r=reg[aid];bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False);bpy.data.orphans_purge(do_local_ids=True,do_linked_ids=True,do_recursive=True)
 bpy.ops.import_scene.gltf(filepath=str(base/r['repository_path']));o=bpy.data.objects[r['mesh']];rig=next(x for x in bpy.context.scene.objects if x.type=='ARMATURE')
 old_act=rig.animation_data.action if rig.animation_data else None
 if rig.animation_data:rig.animation_data.action=None
 rig.data.pose_position='REST';c=o.copy();c.data=o.data.copy();bpy.context.collection.objects.link(c);c.name=aid+'_R0C';c.data.name=c.name
 bpy.ops.object.select_all(action='DESELECT');c.select_set(True);bpy.context.view_layer.objects.active=c
 bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.remove_doubles(threshold=.000002);bpy.ops.object.mode_set(mode='OBJECT')
 # Preserve sharp cloven hoof and horn-form edges; pelt/body stays smooth.
 crease=c.data.attributes.get('crease_edge') or c.data.attributes.new(name='crease_edge',type='FLOAT',domain='EDGE')
 hoofz={'PAN-000023':.15,'FAU-000001':.15,'FAU-000004':.055}[aid]
 for edge in c.data.edges:
  p,q=(c.data.vertices[i].co for i in edge.vertices);mid=(p+q)*.5
  value=.55 if max(p.z,q.z)<hoofz else 0.
  if aid=='FAU-000001' and mid.y<-2.85 and 1.35<mid.z<2.40:value=max(value,.44)
  if aid=='PAN-000023' and mid.z>2.17 and mid.y<-1.10:value=max(value,.25)
  crease.data[edge.index].value=value
 mod=c.modifiers.new('Anatomical subdivision','SUBSURF');mod.subdivision_type='CATMULL_CLARK';mod.levels=1;mod.render_levels=1;mod.uv_smooth='PRESERVE_BOUNDARIES'
 while list(c.modifiers).index(mod)>0:bpy.ops.object.modifier_move_up(modifier=mod.name)
 bpy.ops.object.modifier_apply(modifier=mod.name);sculpt(aid,c)
 for p in c.data.polygons:p.use_smooth=True
 c.data.update();c.data.calc_loop_triangles();initial=len(c.data.loop_triangles)
 # Existing selected-close cap is strict 8,500 triangles. Modest
 # simplification only on the broad body, with head/hooves protected.
 if initial>8420:
  groups={i:g.name for i,g in enumerate(c.vertex_groups)}
  zone=c.vertex_groups.new(name='Close broad surfaces simplification')
  for v in c.data.vertices:
   body=ww(v,{'pelvis','spine','chest'},groups) if v.groups else 0
   if body>.05:zone.add([v.index],body,'REPLACE')
  dec=c.modifiers.new('Bounded pelt surface simplification','DECIMATE');dec.decimate_type='COLLAPSE';dec.ratio=8360./initial;dec.use_collapse_triangulate=True;dec.vertex_group=zone.name;dec.vertex_group_factor=30.
  while list(c.modifiers).index(dec)>0:bpy.ops.object.modifier_move_up(modifier=dec.name)
  bpy.ops.object.modifier_apply(modifier=dec.name);c.vertex_groups.remove(c.vertex_groups[zone.name])
 c.data.update();c.data.calc_loop_triangles();tris=len(c.data.loop_triangles)
 assert 4500<tris<=8500,(aid,tris)
 print('LARGE_ANIMAL_REFINED',aid,'initial',initial,'final',tris,'verts',len(c.data.vertices),'bounds',[(min(v.co[i] for v in c.data.vertices),max(v.co[i] for v in c.data.vertices)) for i in range(3)],flush=True)
 for ob in list(bpy.context.scene.objects):
  if ob.type=='MESH' and ob!=c:bpy.data.objects.remove(ob,do_unlink=True)
 bpy.ops.object.select_all(action='DESELECT');c.select_set(True);rig.select_set(True);bpy.context.view_layer.objects.active=c
 bpy.ops.export_scene.gltf(filepath=str(ROOT/'qa'/f'{aid}_candidate.glb'),export_format='GLB',use_selection=True,export_animations=False,export_skins=True,export_all_influences=False,export_apply=False)
 rig.data.pose_position='POSE'
 if old_act is not None:rig.animation_data_create();rig.animation_data.action=old_act
 bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'qa'/f'{aid}_CLOSE_REFINED.blend'))
