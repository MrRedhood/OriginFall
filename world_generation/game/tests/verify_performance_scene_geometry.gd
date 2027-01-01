extends SceneTree
const Menu=preload("res://game/ui/world_menu_controller.tscn")
const V=preload("res://game/scripts/virtual_world.gd")
const SEED:=20261230
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",label)
func _initialize()->void:call_deferred("run")
func wait_for(condition:Callable,ms:int=90000)->bool:
	var end:=Time.get_ticks_msec()+ms
	while not condition.call() and Time.get_ticks_msec()<end:await create_timer(.03).timeout
	return bool(condition.call())
func surfaces(node:Node)->Dictionary:
	var stack:Array[Node]=[node]
	var by_group:Dictionary={}
	while not stack.is_empty():
		var item:Node=stack.pop_back()
		if item.is_queued_for_deletion():continue
		for c in item.get_children():stack.append(c)
		if not item is GeometryInstance3D or not item.is_visible_in_tree():continue
		var mesh:Mesh
		var count:=1
		if item is MeshInstance3D:mesh=item.mesh
		elif item is MultiMeshInstance3D and item.multimesh!=null:
			mesh=item.multimesh.mesh;count=item.multimesh.instance_count if item.multimesh.visible_instance_count<0 else item.multimesh.visible_instance_count
		if mesh==null or count<=0:continue
		var group:="other"
		if item.name=="TerrainSurface":group="fine terrain"
		elif item.name=="VirtualTerrainSkirt":group="skirts"
		elif item.name=="WaterSurface":group="water"
		elif str(item.name).begins_with("Horizon_"):group="coarse horizon"
		elif item.has_meta("inspect_items"):group="natural vegetation/objects"
		elif node.settler_view.is_ancestor_of(item):group="citizen art and markers"
		elif node.living.is_ancestor_of(item):group="wildlife and living view"
		var stats:Dictionary=by_group.get(group,{"nodes":0,"surfaces":0,"triangles":0,"instances":0})
		stats.nodes+=1;stats.surfaces+=mesh.get_surface_count();stats.instances+=count
		for s in mesh.get_surface_count():
			var n:=0
			if mesh is ArrayMesh:
				n=mesh.surface_get_array_index_len(s)
				if n<=0:n=mesh.surface_get_array_len(s)
			elif mesh is PrimitiveMesh:
				var arrays:Array=mesh.get_mesh_arrays()
				n=arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX]!=null and not arrays[Mesh.ARRAY_INDEX].is_empty() else arrays[Mesh.ARRAY_VERTEX].size()
			stats.triangles+=n/3*count
		by_group[group]=stats
	return by_group
func natural_breakdown(scene)->Array:
	var totals:Dictionary={}
	for holder in scene.chunks.values():
		for item in holder.get_children():
			if not item is MultiMeshInstance3D or not item.has_meta("inspect_items") or item.multimesh==null:continue
			var rows:Array=item.get_meta("inspect_items")
			if rows.is_empty():continue
			var id:String=str(rows[0].asset)
			var tier:String=str(item.get_meta("flora_lod_tier","state/no-switch"))
			var key:=id+"|"+tier
			var mesh:Mesh=item.multimesh.mesh
			var stats:Dictionary=totals.get(key,{"id":id,"tier":tier,"instances":0,"groups":0,"surfaces":0,"triangles":0,"admitted_far":scene.flora_lod.allowed(id,"R2")})
			var count:int=item.multimesh.instance_count
			stats.instances+=count;stats.groups+=1;stats.surfaces+=mesh.get_surface_count()
			for surface in mesh.get_surface_count():
				var n:int=mesh.surface_get_array_index_len(surface)
				if n<=0:n=mesh.surface_get_array_len(surface)
				stats.triangles+=n/3*count
			totals[key]=stats
	var result:Array=totals.values()
	result.sort_custom(func(a,b):return a.triangles>b.triangles)
	return result.slice(0,15)
func run()->void:
	root.size=Vector2i(1600,720)
	var controller:=Menu.instantiate();root.add_child(controller);await process_frame
	controller.menu.show_play();controller.menu.seed_editor.text=str(SEED);controller.menu._start_new()
	await controller.await_world_instance()
	var scene=controller.world
	ck(scene!=null,"actual menu scene")
	if scene==null:quit(1);return
	scene.set_graphics_preferences({"schema":1,"profile":"low","fps_cap":60})
	ck(await wait_for(func():return scene.worker==null and scene.world is V and scene.workshop!=null and scene.workshop.ready),"actual V2 scene owner")
	if scene.workshop==null or not scene.workshop.ready:quit(1);return
	ck(await wait_for(func():return scene.camp_picker!=null and not scene.camp_picker.confirm.disabled and scene.chunks.size()==scene.needed_cells.size() and scene.virtual_horizon.resident.size()==36),"actual legal camp and terrain")
	if scene.camp_picker==null or scene.camp_picker.confirm.disabled:quit(1);return
	scene._place_camp();scene.living.game_speed=0
	scene.zoom=38.0;scene._update_camera();scene._schedule()
	ck(await wait_for(func():return scene.chunks.size()==25 and scene.virtual_horizon.resident.size()==36 and scene.decoration_queue.is_empty() and scene.pack_requests.is_empty() and scene.settler_view.v1_metrics().visible_total==30 and scene.settler_view.v1_metrics().fallback_instances==0),"actual fully settled render source")
	scene.set_process(false);scene.living.set_process(false)
	var authority:String=JSON.stringify(scene.workshop.survival.snapshot()).sha256_text()
	var stock:String=JSON.stringify(scene.workshop.production.snapshot()).sha256_text()
	var ids:Array=[]
	for hit in scene.settler_view.inspection_candidates():ids.append(hit.id)
	ids.sort()
	# Force exact old unconditional visible skirts only; no other profile,
	# LOD, zoom, source, or world state changes between observations.
	for holder in scene.chunks.values():holder.get_node("VirtualTerrainSkirt").show()
	var old:Dictionary=scene._virtual_geometry_metrics();var old_groups:=surfaces(scene)
	scene._refresh_virtual_skirt_visibility()
	var new:Dictionary=scene._virtual_geometry_metrics();var new_groups:=surfaces(scene)
	ck(old.triangles-new.triangles==1152 and old.visible_mesh_nodes-new.visible_mesh_nodes==9,"exact real scene removed 9 interior skirts only")
	ck(old_groups.get("skirts",{}).get("triangles")==3200 and new_groups.get("skirts",{}).get("triangles")==2048,"real skirt surfaces and actual authored geometry")
	for group in old_groups:
		if group!="skirts":ck(old_groups[group]==new_groups[group],"all other actual source geometry unchanged: "+group)
	var new_ids:Array=[]
	for hit in scene.settler_view.inspection_candidates():new_ids.append(hit.id)
	new_ids.sort()
	ck(ids==new_ids and ids.size()==30,"every actual citizen pick identity unchanged")
	ck(authority==JSON.stringify(scene.workshop.survival.snapshot()).sha256_text() and stock==JSON.stringify(scene.workshop.production.snapshot()).sha256_text(),"actual living authority and stock unchanged")
	var top:=natural_breakdown(scene)
	var before_fell:int=scene.living.ecology.wood_harvested
	scene.living.cut_nearest()
	scene.living._apply_cut() # Actual accepted source transaction, frozen game clock.
	ck(scene.living.ecology.wood_harvested>before_fell and not scene.living.fall_ids.is_empty(),"actual finite wood harvest while Performance")
	if not scene.living.fall_ids.is_empty():
		scene.set_process(true)
		ck(await wait_for(func():return not scene.falling_nodes.is_empty(),20000),"actual falling R1 source group, no distant LOD substitution")
		scene.set_process(false)
		if not scene.falling_nodes.is_empty():
			var row:Dictionary=scene.falling_nodes[0]
			var source_id:String=row.item.id
			var source_asset:String=row.item.asset
			var journal_before:Dictionary=scene.living.journal.snapshot()
			scene.living.visual_seconds=float(scene.living.journal.state(source_id).time)+2.0
			var current:Dictionary=scene.living.vegetation_visual(source_id,source_asset)
			var expected:Transform3D=scene.living.journal.apply_visual(row.base,current)
			scene._update_vegetation_motion()
			ck(current.state=="falling" and float(current.fall_angle)>0.0 and expected.basis!=row.base.basis and not row.node.has_meta("flora_lod_asset"),"accepted tree still has nonzero actual journal-driven fall rotation")
			ck(scene.motion._last_enabled==false and scene.living.journal.snapshot()==journal_before,"static decorative wind does not change active fall journal")
			if DisplayServer.get_name()!="headless":ck(row.node.multimesh.get_instance_transform(0).is_equal_approx(expected),"actual renderer instance transform equals accepted fall")
	print("PERFORMANCE_SCENE_GEOMETRY_QA checks=",checks," failures=",failures," seed=",SEED," zoom=",scene.zoom," tier=",ProjectSettings.get_setting("application/config/v1_content_tier","legacy")," old=",JSON.stringify(old)," new=",JSON.stringify(new)," groups_before=",JSON.stringify(old_groups)," groups_after=",JSON.stringify(new_groups)," natural_top=",JSON.stringify(top)," citizens=",JSON.stringify(scene.settler_view.v1_metrics())," renderer=",DisplayServer.get_name()," actual_gpu_draw_submissions=unknown_headless")
	controller.queue_free();await process_frame;quit(int(failures>0))
