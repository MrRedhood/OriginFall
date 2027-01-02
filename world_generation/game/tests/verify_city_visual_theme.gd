extends SceneTree
const Controller=preload("res://game/ui/world_menu_controller.tscn")
const CampStart=preload("res://tests/fixtures/confirm_camp.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const Solid=preload("res://game/scripts/terrain_solid_canopy.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func click(control:Control)->void:
	var p:=Geometry.point(control,control.size*.5)
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=p;e.global_position=p;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down
		root.push_input(e,false)
	for i in 4:await process_frame
func run()->void:
	root.size=Vector2i(960,540)
	var controller=Controller.instantiate();root.add_child(controller);await process_frame
	controller.menu.settings["graphics"]={"schema":1,"profile":"low","fps_cap":35}
	controller.menu.find_child("PlayButton",true,false).pressed.emit()
	var seed:LineEdit=controller.menu.find_child("WorldSeed",true,false)
	seed.text="20261227";seed.text_changed.emit(seed.text)
	controller.menu.find_child("StartNewButton",true,false).pressed.emit()
	var ready:bool=await controller.await_world_instance()
	ck(ready,"Actual menu starts world")
	if not ready:quit(1);return
	var scene=controller.world
	ck(await CampStart.place(self,scene),"Actual player confirmed settlement")
	scene.living.game_speed=0.0
	var deadline:=Time.get_ticks_msec()+120000
	while Time.get_ticks_msec()<deadline and (not scene.pending.is_empty() or not scene.decoration_queue.is_empty() or not scene.pack_requests.is_empty() or scene.chunk_worker!=null):
		await create_timer(.05).timeout
	ck(scene.world.side_length_m==500000 and scene.graphics_preferences.profile=="low" and scene.workshop.living_population()==30,"Real fresh 500km Performance world and 30 people")
	var count:=0;var instances:=0;var triangles:=0;var original_triangles:=0
	var exact_ids:Dictionary={}
	var source_checks:=0
	for cell in scene.chunks:
		var holder:Node3D=scene.chunks[cell]
		for node in holder.get_children():
			if not node is MultiMeshInstance3D or node.multimesh==null or node.multimesh.mesh==null:continue
			var mesh:Mesh=node.multimesh.mesh
			var asset:String=str(node.get_meta("flora_lod_asset",""))
			if asset.is_empty() or scene.vegetation_bindings.get(asset,{}).get("kind")!="tree":continue
			count+=1;instances+=node.multimesh.instance_count
			ck(not mesh.get_meta("originfall_solid_canopy",false),"Original artwork, no generic crown replacement")
			var tier:String=node.get_meta("flora_lod_tier","R1")
			var ring:int=maxi(absi(cell.x-scene._flora_lod_focus.x),absi(cell.y-scene._flora_lod_focus.y))
			if ring<=1:ck(tier=="R1","Actual Performance close tree retains authored R1")
			if tier=="R2":ck(ring>=2 and scene.flora_lod.low_far.has(asset),"Only distant audited original R2")
			var n:=Solid.triangle_count(mesh)
			triangles+=n*node.multimesh.instance_count
			var source:Mesh=scene.meshes.get(asset+"_"+tier)
			if source!=null:
				source_checks+=1
				original_triangles+=Solid.triangle_count(source)*node.multimesh.instance_count
				ck(mesh.get_surface_count()==source.get_surface_count() and mesh.get_aabb()==source.get_aabb() and n==Solid.triangle_count(source),"Exact real imported tree surfaces, bounds and triangles")
				for surface in source.get_surface_count():
					ck(mesh.surface_get_arrays(surface)==source.surface_get_arrays(surface),"All original vertices, indices, normals and UVs unchanged")
					var old:Material=source.surface_get_material(surface)
					var actual:Material=mesh.surface_get_material(surface)
					if old is StandardMaterial3D and actual is ShaderMaterial:
						ck(actual.get_shader_parameter("has_base_texture")== (old.albedo_texture!=null) and actual.get_shader_parameter("base_texture")==old.albedo_texture and actual.get_shader_parameter("base_color")==old.albedo_color,"Exact authored texture and original base color in shared material")
			var rows:Array=node.get_meta("inspect_items",[])
			ck(rows.size()==node.multimesh.instance_count,"Original inspectable flora instances preserved")
			for row in rows:
				ck(not exact_ids.has(row.id),"No duplicated live flora identity")
				exact_ids[row.id]=true
	if scene._v1_package():ck(count>0 and instances>0 and source_checks>0,"Actual original tree batches inspected, no substitute geometry")
	# The default Balanced profile is not a cosmetic reduction. Existing
	# authored R0 is promoted only in the audited central ring; all instance
	# records stay exactly the same while the existing mesh swap runs.
	var before_flora:Dictionary={}
	for cell in scene._flora_lod_groups:
		for ref in scene._flora_lod_groups[cell]:
			var node=ref.get_ref()
			if is_instance_valid(node) and scene.vegetation_bindings.get(str(node.get_meta("flora_lod_asset","")),{}).get("kind")=="tree":
				before_flora[node.get_instance_id()]={"node":ref,"items":node.get_meta("inspect_items",[]).duplicate(true),"count":node.multimesh.instance_count}
	var prefs:Dictionary=scene.graphics_requested.duplicate(true);prefs.profile="balanced"
	scene.set_graphics_preferences(prefs)
	var end:=Time.get_ticks_msec()+120000
	while Time.get_ticks_msec()<end and (not scene._flora_lod_swaps.is_empty() or not scene.pack_requests.is_empty() or not scene.decoration_queue.is_empty()):
		await create_timer(.05).timeout
	var balanced_r0:=0
	for item in before_flora.values():
		var node=item.node.get_ref()
		ck(is_instance_valid(node) and node.multimesh.instance_count==item.count and node.get_meta("inspect_items",[])==item.items,"Balanced preserves exact existing tree instance identity and transform records")
		if not is_instance_valid(node):continue
		var actual_tier:String=node.get_meta("flora_lod_tier","R1")
		if actual_tier=="R0":
			balanced_r0+=1
			var raw:Mesh=scene.meshes.get(str(node.get_meta("flora_lod_asset",""))+"_R0")
			if raw!=null:ck(node.multimesh.mesh.surface_get_arrays(0)==raw.surface_get_arrays(0),"Balanced uses exact audited original R0 vertices and textures")
		ck(not node.multimesh.mesh.get_meta("originfall_solid_canopy",false),"Balanced has no simplified tree override")
	ck(scene._flora_lod_swaps.is_empty() and (not scene._v1_package() or balanced_r0>0),"Actual default Balanced central tree promotes original audited R0")
	var b=scene.virtual_benchmark
	ck(is_instance_valid(b) and b._secondary_only and not b._panel.visible and not b._toggle.visible and not b.is_processing(),"No default diagnostic overlay or sampling")
	var h=scene.hud_layout
	await click(h._city_menu_toggle)
	ck(h._city_menu_panel.visible,"Actual city menu")
	await click(h._city_menu_tiles["City details"])
	ck(h._details.visible,"Actual status dialog")
	var performance:Button=h._details.find_child("WorldHUDVirtualBenchmark",true,false)
	ck(is_instance_valid(performance) and performance.is_visible_in_tree(),"Performance is a secondary action")
	if not is_instance_valid(performance):quit(1);return
	await click(performance)
	ck(not h._details.visible and b._panel.visible and b._toggle.visible and b.is_processing(),"Actual Performance opens existing diagnostics")
	await click(b._toggle)
	ck(not b._panel.visible and not b._toggle.visible and not b.is_processing(),"Closing diagnostics stops sampling")
	scene._refresh_readout_labels(0,true)
	var before:int=scene._readout_updates
	var state:String=JSON.stringify(scene.workshop.production.snapshot()).sha256_text()
	var start:=Time.get_ticks_usec()
	for i in range(1,1001):scene._refresh_readout_labels(i*16)
	var bounded:=Time.get_ticks_usec()-start
	var sampled:int=scene._readout_updates-before
	start=Time.get_ticks_usec()
	for i in range(1,1001):scene._refresh_readout_labels(i*16,true)
	var every:=Time.get_ticks_usec()-start
	ck(sampled==62,"Bounded 62 readout refreshes over 1000 synthetic 16ms render frames")
	ck(scene.life_label.text==scene.living.status_text(),"Exact latest life readout")
	ck(scene.workshop_status.text.contains("%d settlers"%scene.workshop.living_population()),"Exact latest settlement readout")
	ck(JSON.stringify(scene.workshop.production.snapshot()).sha256_text()==state and scene.living.game_speed==0.0,"Visual cadence changes no stocks or game clock")
	scene._refresh_readout_labels(Time.get_ticks_msec(),true)
	scene.menu_button.pressed.emit()
	ck(scene.leave_dialog.visible,"Actual return confirmation")
	scene.leave_dialog.confirmed.emit();await process_frame;await process_frame
	ck(controller.world==null and controller.menu.visible,"Actual return retires world")
	ck(await controller.audio_director.drain_shutdown(),"Menu teardown releases audio")
	controller.free();await process_frame;await process_frame
	print("CITY_VISUAL_THEME_QA checks=",checks," failures=",failures," canopy_batches=",count," canopy_instances=",instances," canopy_triangles=",triangles," original_canopy_triangles=",original_triangles," balanced_R0_batches=",balanced_r0," readout_calls=1000 refreshes=",sampled," bounded_usec=",bounded," unthrottled_usec=",every)
	quit(1 if failures else 0)
