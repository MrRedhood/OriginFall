"""Install authored original close-only PBR texture maps in editable Blender source."""
import bpy, pathlib, json, sys
root=pathlib.Path(__file__).resolve().parents[4];ids=['FAU-000029','FAU-000030','FAU-000031'];species=['WildBoar','Deer','Rabbit']
for aid,animal in zip(ids,species):
 bpy.ops.wm.open_mainfile(filepath=str(root/'qa'/f'{aid}_CLOSE_REFINED.blend'))
 mesh=bpy.data.objects[aid+'_R0C'];assert len(mesh.data.materials)==1
 mat=mesh.data.materials[0];mat.name=animal+' close coat PBR';mat.use_nodes=True
 nd=mat.node_tree.nodes;lk=mat.node_tree.links;nd.clear()
 out=nd.new('ShaderNodeOutputMaterial');out.location=(540,0);bs=nd.new('ShaderNodeBsdfPrincipled');bs.location=(250,0);bs.inputs['Metallic'].default_value=0;bs.inputs['Roughness'].default_value=.79
 lk.new(bs.outputs['BSDF'],out.inputs['Surface'])
 uv=nd.new('ShaderNodeUVMap');uv.uv_map=mesh.data.uv_layers.active.name;uv.location=(-720,50)
 def image(name,filename,noncol,y):
  img=bpy.data.images.load(str(root/'qa/coat'/aid/filename),check_existing=False)
  img.name=animal+'_'+filename.removesuffix('.png')
  img.colorspace_settings.name='Non-Color' if noncol else 'sRGB';img.pack()
  node=nd.new('ShaderNodeTexImage');node.label=name;node.name=name;node.image=img;node.interpolation='Linear';node.extension='EXTEND';node.location=(-500,y)
  lk.new(uv.outputs['UV'],node.inputs['Vector']);return node
 color=image('Anatomical coat pigment','close_albedo.png',False,220);lk.new(color.outputs['Color'],bs.inputs['Base Color'])
 normal=image('Fur micro-relief tangent map','close_normal.png',True,-70);nm=nd.new('ShaderNodeNormalMap');nm.space='TANGENT';nm.inputs['Strength'].default_value=1.;nm.location=(-60,-100);lk.new(normal.outputs['Color'],nm.inputs['Color']);lk.new(nm.outputs['Normal'],bs.inputs['Normal'])
 rough=image('Regional roughness (G)','close_roughness.png',True,-380);sep=nd.new('ShaderNodeSeparateColor');sep.mode='RGB';sep.location=(-110,-330);lk.new(rough.outputs['Color'],sep.inputs['Color']);lk.new(sep.outputs['Green'],bs.inputs['Roughness'])
 mat.diffuse_color=(.30,.22,.16,1)
 for i in list(bpy.data.images):
  if i.users==0 and i.type not in ('RENDER_RESULT','COMPOSITING'):bpy.data.images.remove(i)
 bpy.ops.file.pack_all()
 # Make the edited inspection mesh visible in rest position when reopened,
 # retain native rig and original animation NLA tracks.
 rig=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE');rig.data.pose_position='REST'
 bpy.context.scene.frame_set(1)
 bpy.ops.object.select_all(action='DESELECT');mesh.select_set(True);bpy.context.view_layer.objects.active=mesh
 bpy.ops.wm.save_as_mainfile(filepath=str(root/'assets/blender/fauna/overrides'/f'{aid}_CLOSE_COAT.blend'),compress=True)
 print('CLOSE_COAT_SOURCE_SAVED',aid,flush=True)
