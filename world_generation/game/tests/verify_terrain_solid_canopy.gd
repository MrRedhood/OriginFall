extends SceneTree
const Solid=preload("res://game/scripts/terrain_solid_canopy.gd")
const Motion=preload("res://vegetation_motion.gd")
var checks:=0
var failures:=0
var imported:=0
func ck(ok:bool,caption:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(caption)
func _initialize()->void:call_deferred("run")
func check_source(source:Mesh,binding:Dictionary)->void:
	var before:=source.get_aabb()
	var before_count:=Solid.triangle_count(source)
	var result:=Solid.derive(source,binding)
	ck(before_count>=Solid.MAX_TRIANGLES,"Original has geometry budget for derivative")
	ck(result!=source and result.get_meta("originfall_solid_canopy",false),"Only eligible mature visual replaced")
	ck(result.get_surface_count()==1 and Solid.triangle_count(result)<=48 and Solid.triangle_count(result)<=before_count,"One shared opaque surface within original triangle budget")
	var bounds:=result.get_aabb()
	ck(before.grow(.001).encloses(bounds) and is_equal_approx(before.size.y,bounds.size.y),"Original measured footprint bounds and height retained")
	ck(source.get_aabb()==before and Solid.triangle_count(source)==before_count,"Original art unchanged")
	var colors:PackedColorArray=result.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var leaf:=false;var bark:=false
	for c in colors:leaf=leaf or c.a<.75;bark=bark or c.a>.99
	ck(leaf and bark,"Separate leaf and bark marker on same surface")
	var motion:=Motion.new()
	var shared:=motion.build_mesh(result,binding,"R1")
	var material:ShaderMaterial=shared.surface_get_material(0)
	ck(material.get_shader_parameter("solid_canopy") and not material.get_shader_parameter("cutout"),"Archived opaque derivative keeps existing motion path")
	ck(not material.get_shader_parameter("has_base_texture") and material.get_shader_parameter("base_color")==Color.WHITE and material.get_shader_parameter("vertex_color"),"Untextured archived derivative uses original vertex color with explicit white texture fallback")
	ck(material.get_shader_parameter("seasonal_canopy")== (binding.phenology=="temperate_deciduous"),"Actual deciduous phenology only")
	motion.update_weather(shared,{"season_slot":3},0.0,false)
	ck(not material.get_shader_parameter("moving") and (binding.phenology!="temperate_deciduous" or material.get_shader_parameter("canopy_fraction")==0.0),"Static mobile wind path preserves winter canopy state")
func walk(n:Node,binding:Dictionary)->void:
	if n is MeshInstance3D and n.name in ["PLT-000001_R1","PLT_000001_R1"] and n.mesh!=null:
		imported+=1;check_source(n.mesh,binding)
	for child in n.get_children():walk(child,binding)
func run()->void:
	var source:=BoxMesh.new();source.size=Vector3(4,8,5);source.subdivide_width=4;source.subdivide_height=4;source.subdivide_depth=4
	var deciduous:Dictionary={"kind":"tree","form":"tree_oak","can_fell":true,"phenology":"temperate_deciduous","autumn_palette":"gold"}
	check_source(source,deciduous)
	var conifer:=deciduous.duplicate();conifer.form="scots_pine";conifer.phenology="evergreen"
	check_source(source,conifer)
	var unsupported:=deciduous.duplicate();unsupported.form="orchard_apple"
	ck(Solid.derive(source,unsupported)==source,"Cultivated tree uses original authored art")
	unsupported.form="tree_oak";unsupported.can_fell=false
	ck(Solid.derive(source,unsupported)==source,"Non-fellable visual unchanged")
	var tiny:=BoxMesh.new()
	ck(Solid.derive(tiny,deciduous)==tiny,"No additional triangles for small far source")
	for path in ["res://natural_assets/Wild_Fruits_Flora_001.glb","res://tree/Wild_Fruits_Flora_001.glb"]:
		if ResourceLoader.exists(path):
			var tree:Node=load(path).instantiate()
			var b:=deciduous.duplicate();b.form="tree_wide"
			walk(tree,b);tree.free();break
	if "--require-art" in OS.get_cmdline_user_args():ck(imported==1,"Exact actual imported wild apple R1 source")
	print("TERRAIN_SOLID_CANOPY_QA checks=",checks," failures=",failures," imported=",imported)
	quit(1 if failures else 0)
