extends SceneTree
const Stream=preload("res://game/scripts/native_chunk_stream.gd")
const Session=preload("res://game/scripts/originai_canonical_session.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func settle(scene:Node)->bool:
 var deadline:=Time.get_ticks_msec()+15000
 while Time.get_ticks_msec()<deadline:
  await process_frame
  if not scene._camera_view_dirty and scene.terrain_stream.pending.is_empty():return true
 return false
func phase_for(c:Vector2i)->Vector2:
 # Exact metre position at tile centre modulo shared phase period.
 return Vector2(posmod(c.x*3200+1600,720),posmod(c.y*3200+1600,720))
func validate(scene:Node,level:int)->void:
 var shared:Texture2D=null
 var mesh:PlaneMesh=null
 for c in scene.terrain_nodes:
  var tile:MeshInstance3D=scene.terrain_nodes[c]
  var m:=tile.material_override as ShaderMaterial
  var packed:Vector4=m.get_shader_parameter("chunk_phase")
  var texture:=m.get_shader_parameter("detail_texture") as Texture2D
  if shared==null:shared=texture
  if mesh==null:mesh=tile.mesh
  ck(Vector2(packed.x,packed.y)==phase_for(c) and int(packed.z)==int(tile.get_meta("native_terrain")) and int(packed.w)==level,"Actual exact phase, authoritative class and effective quality")
  ck(texture==shared and texture.get_image().has_mipmaps(),"One shared actual mipmapped texture")
  ck(tile.mesh==mesh and mesh.size==Vector2(3200,3200) and is_equal_approx(tile.position.y,-.1),"No additional mesh density or fabricated elevation")
  ck(tile.get_meta("native_travel_cost")==Stream.COSTS[int(packed.z)-1],"Authoritative native passability retained")
 ck(scene.terrain_nodes.size()<=Stream.MAX_NODES and scene.terrain_stream.max_resident<=Stream.MAX_NODES,"Existing bounded native tiles")
func run()->void:
 ck(Session.available(),"Actual canonical native ABI")
 if failures:quit(1);return
 var scene:Node=load("res://native_canonical_preview.tscn").instantiate()
 root.add_child(scene);await process_frame
 ck(scene.start_world("20261227",false).ok,"Actual native founding seed")
 ck(await settle(scene),"Initial native terrain")
 var hash_before:String=scene.session.refresh_state().hash
 var uniforms:Array=Stream.Surface.get_shader_uniform_list()
 var names:Array=[]
 for uniform in uniforms:names.append(str(uniform.name))
 names.sort()
 ck(names==["chunk_phase","detail_texture"],"Only one packed vec4 and original sampler shader uniforms")
 validate(scene,1)
 var originals:Dictionary={}
 for c in scene.terrain_nodes:
  var tile:MeshInstance3D=scene.terrain_nodes[c]
  originals[c]=[tile.get_instance_id(),tile.material_override.get_instance_id(),tile.mesh.get_instance_id(),tile.material_override.get_shader_parameter("detail_texture").get_instance_id()]
 var queries:int=scene.session.chunk_queries
 for profile in ["low","high","balanced"]:
  scene.set_graphics_preferences({"schema":1,"profile":profile,"fps_cap":60})
  await process_frame
  validate(scene,int(Stream.DETAIL_LEVELS[profile]))
  for c in originals:
   var tile:MeshInstance3D=scene.terrain_nodes[c]
   ck(originals[c]==[tile.get_instance_id(),tile.material_override.get_instance_id(),tile.mesh.get_instance_id(),tile.material_override.get_shader_parameter("detail_texture").get_instance_id()],"Quality changes exact existing material without allocating a new node/mesh/texture")
  ck(scene.session.chunk_queries==queries,"Quality changes no authoritative chunk queries")
 ck(not scene.terrain_stream.set_quality("invalid"),"Unsupported quality refused")
 validate(scene,1)
 # Exact phases for all authored terrain styles, both extremes and ordinary
 # negative cells. This pure material fixture is not fabricated native data.
 for terrain in range(1,10):
  for c in [Vector2i(-625000,-625000),Vector2i(-1,-2),Vector2i.ZERO,Vector2i(1,2),Vector2i(624999,624999)]:
   var m:ShaderMaterial=scene.terrain_stream._material(terrain,c)
   var phase:Vector4=m.get_shader_parameter("chunk_phase")
   ck(phase.is_finite() and Vector2(phase.x,phase.y)==phase_for(c) and int(phase.z)==terrain,"Exact valid bounded class/phase parameter")
   if c.x<624999:
    var next:Vector4=scene.terrain_stream._material(terrain,c+Vector2i(1,0)).get_shader_parameter("chunk_phase")
    var a:=float(phase.x)+1600.0
    var b:=float(next.x)-1600.0
    # All exact texture repeats including direction-scaled fine periods.
    for period in [240.0,24.0,8.0,16.0,4.0]:
     ck(is_zero_approx(fposmod(a-b,period)),"Continuous texture period at exact native edge")
    ck(is_zero_approx(fposmod((a-b)*1.5,8.0)),"Directional desert optical period continuous")
 ck(scene.focus_native_cell(Vector2i(63,0)) and await settle(scene),"Actual focus near native rebase edge")
 var before:Dictionary={}
 for c in scene.terrain_nodes:before[c]=scene.terrain_nodes[c].material_override.get_shader_parameter("chunk_phase")
 ck(scene.focus_native_cell(Vector2i(65,0)) and await settle(scene),"Actual exact chunk rebase")
 var retained:=0
 for c in before:
  if scene.terrain_nodes.has(c):
   retained+=1
   ck(scene.terrain_nodes[c].material_override.get_shader_parameter("chunk_phase")==before[c],"Exact packed phase and class preserved after rebase")
 ck(retained>0,"Actual retained native overlap")
 validate(scene,1)
 ck(scene.session.refresh_state().hash==hash_before,"Native terrain visual quality and camera leave authoritative hash unchanged")
 print("NATIVE_SURFACE_MATERIAL checks=",checks," failures=",failures," uniforms=",names," retained=",retained)
 scene.queue_free();await process_frame;await process_frame;quit(1 if failures else 0)
