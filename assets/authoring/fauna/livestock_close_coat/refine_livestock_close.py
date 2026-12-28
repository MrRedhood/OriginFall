"""Close-only anatomical refinement of canonical livestock.

Use exact native baseline rig and original UVs. Preserve standard R0/R1 packs.
Species-specific sculpt parameters and local bone weights avoid global rescale.
No added simulation/canon and no new primary animal IDs.
"""
import bpy,json,pathlib,sys,math
from mathutils import Vector
ROOT=pathlib.Path(__file__).resolve().parents[4]
args=sys.argv[sys.argv.index('--')+1:];base=pathlib.Path(args[0]);selected=args[1:] or ['PAN-000026','PAN-000051','PAN-000052']
reg=json.loads((base/'world_generation/game/data/animal_animation_bindings.json').read_text())['animals']
def G(x,c,w):return math.exp(-((x-c)/w)**2)
def ww(v,names,groups):return min(1,sum(g.weight for g in v.groups if groups[g.group] in names))
def sculpt(a,ob):
 groups={i:g.name for i,g in enumerate(ob.vertex_groups)}
 for v in ob.data.vertices:
  x,y,z=v.co;body=ww(v,{'pelvis','spine','chest'},groups);neck=ww(v,{'neckA','neckB','neckC'},groups);head=ww(v,{'head'},groups);ear=ww(v,{'earL','earR'},groups)
  def limb(side):return ww(v,{side+'LUpper',side+'RUpper'},groups)
  if a=='PAN-000026':
   # Draft cattle: pronounced but integrated shoulder, broad rib cage,
   # flanks/rump taper and chest skin fold instead of pendant spherical neck.
   shoulder=G(y,-.47,.36)*G(z,1.42,.39);rib=G(y,.17,.52)*G(z,1.32,.43);flank=G(y,.56,.24)*G(z,1.22,.32)
   v.co.x=x*(1+body*(.062*shoulder+.035*rib-.038*flank)+.027*limb('hind')*G(z,1.06,.25))
   v.co.z=z+body*(.024*G(y,-.48,.31)*G(z,1.74,.20)-.022*G(y,.04,.53)*G(z,.89,.16))
   dew=G(y,-.97,.30)*G(z,.87,.29)*G(x,0,.29)*min(1,neck+body+head*.12)
   v.co.x*=1-.34*dew;v.co.z+=.155*dew;v.co.y=y+.052*dew
   # Compensate the small Catmull-Clark horn-tip contraction only.
   horn_tip=max(0,min(1,(z-1.69)/.49))**1.5*G(y,-1.02,.37)
   if y<-.78:v.co.z+=.096*horn_tip
   cheek=head*G(y,-1.39,.28)*G(z,1.38,.22);muzzle=head*G(y,-1.73,.15)*G(z,1.21,.13)
   v.co.x*=1+.075*cheek+.09*muzzle;v.co.y-=.021*muzzle
   v.co.x*=1+.045*limb('front')*G(z,.98,.26)
  elif a=='PAN-000051':
   # Sheep: compact broad fleece-covered barrel with shoulder break,
   # narrower topline, short slightly convex wedge-shaped face. No giant
   # fluffy spheres, new horns, or alteration of existing hooves.
   barrel=G(y,.04,.48)*G(z,.69,.25);rump=G(y,.51,.20)*G(z,.68,.23);shoulder=G(y,-.30,.20)*G(z,.75,.21)
   v.co.x=x*(1+body*(.037*barrel-.047*rump+.018*shoulder))
   v.co.z=z-body*.017*G(y,-.08,.38)*G(z,.97,.13)-body*.018*G(y,.18,.32)*G(z,.48,.14)
   cheek=head*G(y,-.70,.15)*G(z,.81,.12);snout=head*G(y,-.855,.10)*G(z,.73,.105)
   v.co.x*=1+.16*cheek+.095*snout;v.co.y=y+.026*snout
   v.co.z+=.013*snout+.011*head*G(y,-.71,.13)*G(z,.875,.075)
   v.co.x+=math.copysign(.010*ear*G(z,.85,.07),x) if abs(x)>1e-5 else 0
  else:
   # Domestic goat: leaner wedge torso, wither/shoulder contour, angular
   # hindquarters and fine narrow facial bridge; preserve original beard,
   # horn curve and hoof position rather than make another brown ox.
   belly=G(y,.16,.39)*G(z,.59,.22);shoulder=G(y,-.27,.19)*G(z,.76,.25);rump=G(y,.48,.15)*G(z,.67,.20)
   v.co.x=x*(1-body*.068*belly+body*.046*shoulder-body*.026*rump)
   v.co.z=z+body*.031*G(y,.22,.33)*G(z,.47,.12)+body*.015*G(y,-.27,.19)*G(z,.86,.12)-body*.010*G(y,.47,.16)*G(z,.79,.12)
   v.co.x*=1-.037*neck*G(y,-.44,.14)*G(z,.70,.17)
   v.co.x*=1-.022*head*G(y,-.68,.15)*G(z,.76,.14)+.035*head*G(y,-.60,.11)*G(z,.59,.08)
   v.co.z+=.006*head*G(y,-.67,.11)*G(z,.79,.08)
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
 hoofz=.14 if aid=='PAN-000026' else .074
 for edge in c.data.edges:
  p,q=(c.data.vertices[i].co for i in edge.vertices);mid=(p+q)*.5
  value=.55 if max(p.z,q.z)<hoofz else 0.
  if aid=='PAN-000026' and min(p.z,q.z)>1.69 and mid.y<-.82:value=max(value,.30)
  if aid=='PAN-000052' and min(p.z,q.z)>.87 and mid.y<-.40:value=max(value,.37)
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
 print('LIVESTOCK_REFINED',aid,'initial',initial,'final',tris,'verts',len(c.data.vertices),'bounds',[(min(v.co[i] for v in c.data.vertices),max(v.co[i] for v in c.data.vertices)) for i in range(3)],flush=True)
 for ob in list(bpy.context.scene.objects):
  if ob.type=='MESH' and ob!=c:bpy.data.objects.remove(ob,do_unlink=True)
 bpy.ops.object.select_all(action='DESELECT');c.select_set(True);rig.select_set(True);bpy.context.view_layer.objects.active=c
 bpy.ops.export_scene.gltf(filepath=str(ROOT/'qa'/f'{aid}_candidate.glb'),export_format='GLB',use_selection=True,export_animations=False,export_skins=True,export_all_influences=False,export_apply=False)
 rig.data.pose_position='POSE'
 if old_act is not None:rig.animation_data_create();rig.animation_data.action=old_act
 bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'qa'/f'{aid}_CLOSE_REFINED.blend'))
