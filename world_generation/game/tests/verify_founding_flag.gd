extends SceneTree
const View=preload("res://game/scripts/settler_view.gd")
var checks:=0
var failures:=0
func ck(ok:bool,reason:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(reason)
func _initialize()->void:call_deferred("run")
func run()->void:
	var view:=View.new();root.add_child(view)
	var at:=Vector3(18.2,4.6,-26.0)
	view.preview_fire(at,true,38)
	await process_frame
	var first=node_report(view)
	ck(first.fire and first.flag_meshes==1 and first.flag_triangles==36 and not first.firelight,"Exactly one visible 36-triangle original founding mesh and no lights")
	var mesh:=view.fire.get_node("SettlementFlag") as MeshInstance3D
	ck(mesh!=null and mesh.mesh.get_surface_count()==1 and view.fire.get_child_count()==1,"One surface, mesh and child")
	var aabb:=mesh.mesh.get_aabb()
	ck(absf(aabb.position.y)<.0002 and aabb.size.y>3 and aabb.size.y<3.1 and aabb.size.x>1.9 and aabb.size.x<2.1,"Broad grounded standard")
	ck(mesh.mesh.surface_get_material(0).vertex_color_use_as_albedo and not mesh.mesh.surface_get_material(0).emission_enabled and mesh.mesh.surface_get_material(0).cull_mode==BaseMaterial3D.CULL_DISABLED,"Double-sided colored flag, no emissive light")
	ck(mesh.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and view.firelight==null and view.flames==null,"No flame, OmniLight or extra shadow draw")
	ck(view.fire.position.is_equal_approx(at),"Exact proposed terrain anchor")
	view.preview_fire(Vector3(0,0,25),false,38)
	await process_frame
	ck(not node_report(view).fire and not node_report(view).firelight,"Rejected or wet site never shows flag or light")
	ck(view.fire.get_node("SettlementFlag")==mesh,"Preview reuses geometry")
	view.preview_fire(at,true,1500)
	await process_frame
	ck(view.fire.position.is_equal_approx(at) and node_report(view)==first,"Preview restoring valid dry land does not change mesh or create source")
	view.reset();await process_frame
	ck(not node_report(view).fire and not node_report(view).firelight,"Reset hides founding marker")
	view.preview_fire(at,true,38);view._process(1.0)
	ck(mesh.scale.is_equal_approx(Vector3.ONE) and mesh.rotation.is_equal_approx(Vector3.ZERO),"No fire animation, scale or phase allocation")
	view.queue_free();await process_frame
	print("FOUNDING_FLAG_QA checks=",checks," failures=",failures," triangles=",first.flag_triangles)
	quit(1 if failures else 0)
func node_report(view)->Dictionary:return view.founding_flag_report()
