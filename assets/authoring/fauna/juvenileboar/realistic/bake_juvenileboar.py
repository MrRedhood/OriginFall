"""Bake original high-resolution juvenileboar sculpt into independent mobile atlases."""
import bpy,sys,math
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
aid=next(o.name.split('_')[0] for o in bpy.data.objects if o.name.endswith('_MASTER'))
title='JuvenileBoar'
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=8;scene.cycles.use_denoising=False
master=bpy.data.objects[aid+'_MASTER'];master.hide_set(False);master.hide_render=False
bake=scene.render.bake;bake.use_selected_to_active=True;bake.cage_extrusion=.022;bake.max_ray_distance=.055;bake.margin=6
for lod,sz in [('HQ',1024),('R0',768),('R1',256)]:
 o=bpy.data.objects[aid+'_'+lod];o.hide_set(False);o.hide_render=False
 bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
 bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(75),island_margin=.018);bpy.ops.object.mode_set(mode='OBJECT')
 mat=bpy.data.materials.new(title+' baked '+lod);mat.use_nodes=True;nodes=mat.node_tree.nodes;p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.86;o.data.materials.clear();o.data.materials.append(mat)
 for kind in ['DIFFUSE','NORMAL']:
  im=bpy.data.images.new('juvenileboar_'+lod+'_'+kind.lower(),width=sz,height=sz,alpha=False)
  if kind=='NORMAL':im.colorspace_settings.name='Non-Color'
  im.generated_color=(.5,.5,1,1) if kind=='NORMAL' else (.22,.15,.09,1)
  tex=nodes.new('ShaderNodeTexImage');tex.image=im;tex.select=True;nodes.active=tex
  bpy.ops.object.select_all(action='DESELECT');master.select_set(True);o.select_set(True);bpy.context.view_layer.objects.active=o
  if kind=='DIFFUSE':bake.use_pass_direct=False;bake.use_pass_indirect=False;bake.use_pass_color=True
  else:bake.normal_space='TANGENT'
  bpy.ops.object.bake(type=kind);im.filepath_raw=str(out/(im.name+'.png'));im.file_format='PNG';im.save();im.pack()
  if kind=='DIFFUSE':mat.node_tree.links.new(tex.outputs['Color'],p.inputs['Base Color'])
  else:
   nm=nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.57 if lod=='R1' else 1;mat.node_tree.links.new(tex.outputs['Color'],nm.inputs['Color']);mat.node_tree.links.new(nm.outputs['Normal'],p.inputs['Normal'])
  print('BAKED',aid,lod,kind,sz,flush=True)
 # Color is already present in the diffuse bake. Avoid double modulation in exported runtime mesh.
 for attr in list(o.data.color_attributes):o.data.color_attributes.remove(attr)
 o.hide_set(True);o.hide_render=True
bpy.ops.object.select_all(action='DESELECT');master.select_set(True);bpy.context.view_layer.objects.active=master
bpy.ops.wm.save_as_mainfile(filepath=str(out/(title+'_baked.blend')),compress=True)
print('BAKING_DONE',flush=True)

