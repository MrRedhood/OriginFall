"""Pack actual authored coat maps in the isolated editable close Blender source."""
import bpy,pathlib,sys
ROOT=pathlib.Path(__file__).resolve().parents[4]
IDS={'PAN-000023':'Horse','FAU-000001':'African_Elephant','FAU-000004':'Bengal_Tiger'}
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else list(IDS)
for aid in args or IDS:
 sp=IDS[aid];bpy.ops.wm.open_mainfile(filepath=str(ROOT/'qa'/f'{aid}_CLOSE_REFINED.blend'))
 mesh=bpy.data.objects[aid+'_R0C'];assert len(mesh.data.materials)==1
 mat=mesh.data.materials[0];mat.name=sp+' close coat PBR';mat.use_nodes=True
 nd=mat.node_tree.nodes;lk=mat.node_tree.links;nd.clear()
 out=nd.new('ShaderNodeOutputMaterial');out.location=(540,0);bs=nd.new('ShaderNodeBsdfPrincipled');bs.location=(250,0);bs.inputs['Metallic'].default_value=0;lk.new(bs.outputs['BSDF'],out.inputs['Surface'])
 uv=nd.new('ShaderNodeUVMap');uv.uv_map=mesh.data.uv_layers.active.name;uv.location=(-720,50)
 def image(name,filename,noncol,y):
  img=bpy.data.images.load(str(ROOT/'qa/coat'/aid/filename),check_existing=False);img.name=sp+'_'+filename.removesuffix('.png');img.colorspace_settings.name='Non-Color' if noncol else 'sRGB';img.pack()
  node=nd.new('ShaderNodeTexImage');node.label=name;node.name=name;node.image=img;node.interpolation='Linear';node.extension='EXTEND';node.location=(-500,y);lk.new(uv.outputs['UV'],node.inputs['Vector']);return node
 c=image('Anatomical pigment','close_albedo.png',False,220);lk.new(c.outputs['Color'],bs.inputs['Base Color'])
 n=image('Anatomical skin and coat tangent detail','close_normal.png',True,-70);nm=nd.new('ShaderNodeNormalMap');nm.space='TANGENT';nm.inputs['Strength'].default_value=1.;nm.location=(-60,-100);lk.new(n.outputs['Color'],nm.inputs['Color']);lk.new(nm.outputs['Normal'],bs.inputs['Normal'])
 r=image('Regional roughness (G)','close_roughness.png',True,-380);sep=nd.new('ShaderNodeSeparateColor');sep.mode='RGB';sep.location=(-110,-330);lk.new(r.outputs['Color'],sep.inputs['Color']);lk.new(sep.outputs['Green'],bs.inputs['Roughness'])
 mat.diffuse_color=(.27,.26,.24,1) if sp=='African_Elephant' else (.34,.22,.15,1)
 for i in list(bpy.data.images):
  if i.users==0 and i.type not in ('RENDER_RESULT','COMPOSITING'):bpy.data.images.remove(i)
 bpy.ops.file.pack_all();rig=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE');rig.data.pose_position='REST';bpy.context.scene.frame_set(1)
 bpy.ops.object.select_all(action='DESELECT');mesh.select_set(True);bpy.context.view_layer.objects.active=mesh
 bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'assets/blender/fauna/overrides'/f'{aid}_CLOSE_COAT.blend'),compress=True);print('LARGE_ANIMAL_CLOSE_SOURCE_SAVED',aid,flush=True)
