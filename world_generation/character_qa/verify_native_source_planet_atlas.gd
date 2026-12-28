extends SceneTree
const Fixed=preload("res://native_mapped_preview.tscn")
const Generated=preload("res://native_generated_geographic_preview.tscn")
const Ordinary=preload("res://native_canonical_preview.tscn")
const Binding=preload("res://game/scripts/originai_local_geographic_binding.gd")
const Snapshot=preload("res://game/scripts/native_source_planet_snapshot.gd")
const Map=preload("res://game/scripts/planet_overview_map.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func frames(n:int=6)->void:
	for i in n:await process_frame
func wait_source(scene:Node)->bool:
	var until:=Time.get_ticks_msec()+300000
	while Time.get_ticks_msec()<until:
		await process_frame;OS.delay_msec(4)
		if scene._geo_worker==null:return true
	ck(false,"actual source atlas worker timeout");return false
func mouse(p:Vector2,pressed:bool)->void:
	var e:=InputEventMouseButton.new();e.position=p;e.global_position=p;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=pressed
	root.push_input(e,false)
func click(c:Control)->void:
	var p:=Geometry.point(c,c.size*.5);mouse(p,true);mouse(p,false);await frames()
func touch(index:int,p:Vector2,pressed:bool)->void:
	var e:=InputEventScreenTouch.new();e.index=index;e.position=p;e.pressed=pressed;e.device=0;root.push_input(e,false)
func drag(index:int,p:Vector2,delta:Vector2)->void:
	var e:=InputEventScreenDrag.new();e.index=index;e.position=p;e.relative=delta;e.device=0;root.push_input(e,false)
func within(c:Control)->bool:return Rect2(Vector2.ZERO,root.get_visible_rect().size).grow(2).encloses(c.get_global_rect())
func native_unchanged(scene:Node,hash:String,cell:Vector2i,key:String)->bool:
	return scene.session.last_state.hash==hash and scene.session.world_key==key and scene.camera_native_cell()==cell and not scene.time_controller.is_advancing()
func run()->void:
	Input.use_accumulated_input=false
	root.content_scale_size=Vector2i(960,600)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	root.size=Vector2i(1600,720)
	var scene:=Fixed.instantiate();root.add_child(scene);await frames()
	ck(scene.start_world(Binding.NATIVE_SEED).ok,"fixed actual native source scheduled")
	if not await wait_source(scene) or not scene.geo_last_result.get("ok",false) or scene.source_atlas==null:
		print("ATLAS_SOURCE_FAIL ",scene.geo_last_result," snapshot=",scene.source_atlas," issue=",scene.source_atlas_issue);quit(1);return
	ck(scene.source_atlas.is_bound_for(Binding.SOURCE_DIGEST),"actual atlas bound to exact verified native source")
	var stats:Dictionary=scene.source_atlas.stats()
	ck(stats.feature_count==16942 and stats.pixel_count==500000 and stats.excluded_deposit_locations==7894 and stats.image_bytes==1500000 and stats.code_bytes==500000,"bounded actual geographic counts/image; resource deposits excluded")
	ck(scene.source_atlas.ocean_areas==PackedInt64Array([500000000000,700000000000,1300000000000]) and scene.source_atlas.season_names.size()==6,"actual source ocean sizes and named source seasons")
	ck(scene.source_atlas.metadata.atlas_sha256==scene.geographic_binding.metadata.atlas_sha256 and scene.source_atlas.metadata.environment_sha256==scene.geographic_binding.metadata.environment_sha256,"actual atlas/environment identities match bound chart")
	ck(stats.image_sha=="28500e01a007a41b10392e646e3397d29a18e266132baf63ca90b3d074626e7d" and stats.catalogue_sha=="8102965aa2c0594b08dd6b67e3acbbf2dc5904d9ff408f85f63afc4ef30b386b","exact independently checked actual fixed atlas image and locator digest")
	print("SOURCE_ATLAS_FIXED ",stats)
	var hash:String=scene.session.last_state.hash;var key:String=scene.session.world_key;var cell:Vector2i=scene.camera_native_cell()
	var texture_rid:RID=scene.source_atlas.texture.get_rid()
	scene.management_panel.show_page(2);scene.management_panel.open_drawer();await frames(10)
	ck(scene._source_atlas_button.is_visible_in_tree() and not scene._source_atlas_button.disabled,"source atlas launcher reachable")
	await click(scene._source_atlas_button)
	var view:Node=scene.source_atlas_overview;var map:Node=view.map
	ck(view.visible and root.disable_3d and not scene._terrain_root.visible and not scene.city_hud.get_parent().visible,"actual opaque source atlas hides local 3D and underlying controls")
	if not view.visible:quit(1);return
	var a:Array=scene.source_atlas.anchor()
	ck(map.camera_uv.distance_to(Map.uv_for(a[0],a[1]))<.000001,"gold marker at exact source chart anchor")
	ck(native_unchanged(scene,hash,cell,key),"opening source atlas does not advance or move native world")
	for size in [Vector2i(640,320),Vector2i(960,600),Vector2i(1600,720),Vector2i(2400,1080)]:
		root.size=size;await frames(12)
		print("ATLAS_LAYOUT ",size," root=",root.get_visible_rect()," panel=",view._panel.get_global_rect()," map=",map.get_global_rect()," list=",view.locations.get_global_rect()," touch=",view._touch," compact=",view.compact_mode)
		ck(within(view._panel) and within(map) and within(view.close_button),"bounded mobile landscape map layout "+str(size))
		ck(map.size.x/map.size.y>1.95 and map.size.x/map.size.y<2.05,"actual equal-area overview aspect")
		ck(map.texture.get_rid()==texture_rid,"same actual atlas texture on resize")
		if view.compact_mode:
			ck(view.view_toggle.visible and not view._feature_column.visible,"narrow landscape shows map with Features toggle")
			await click(view.view_toggle)
			ck(view._feature_column.visible and not view._map_column.visible and within(view.locations),"narrow landscape actual Features toggle keeps list bounded")
		else:ck(within(view.locations),"wide landscape list inside panel")
		for button in [view.close_button,view.previous,view.next]:
			var scale:=Geometry.screen_from_local(button)
			ck(button.size.x*scale.x.length()>=47.5 and button.size.y*scale.y.length()>=47.5,"physical touch target "+str(size))
		if view.compact_mode:
			await click(view.view_toggle)
			ck(view._map_column.visible and not view._feature_column.visible,"narrow landscape actual Map return")
	root.size=Vector2i(1600,720);await frames(10)
	var taps:int=map.accepted_points
	var point:=Geometry.point(map,map.size*Vector2(.82,.42))
	touch(0,point,true);await frames(2);touch(0,point,false);await frames(4)
	ck(map.accepted_points==taps+1 and view.detail.text.contains("Geography preview only"),"actual source map touch inspects coarse geographic cell")
	ck(native_unchanged(scene,hash,cell,key),"source map tap no teleport or native state mutation")
	var before_zoom:float=map.overview_zoom;var c:=Geometry.point(map,map.size*.5)
	var a0:=Geometry.point(map,map.size*Vector2(.38,.50));var b0:=Geometry.point(map,map.size*Vector2(.62,.50));var b1:=Geometry.point(map,map.size*Vector2(.79,.50))
	touch(0,a0,true);touch(1,b0,true);await frames(2);drag(1,b1,b1-b0);await frames(2);touch(1,b1,false);touch(0,a0,false);await frames(4)
	ck(map.overview_zoom>before_zoom and map.accepted_points==taps+1,"actual two-finger pinch zoom without source tap")
	var old_center:Vector2=map.center_uv
	touch(2,c,true);await frames(1);drag(2,c+Vector2(80,0),Vector2(80,0));touch(2,c+Vector2(80,0),false);await frames(4)
	ck(map.center_uv.distance_to(old_center)>.001 and map.accepted_points==taps+1,"actual drag pans source geography only")
	var known:Dictionary=scene.source_atlas.feature(1000)
	view.search.text=known.name;view.search.text_changed.emit(known.name)
	while view._searching:
		await process_frame
		ck(view.last_examined<=Snapshot.MAX_SCAN_PER_FRAME,"bounded actual source search slice")
	ck(view.locations.item_count>0 and view.locations.item_count<=Snapshot.PAGE_SIZE,"actual named geographic search produces bounded page")
	var found:=-1
	for i in view._page_indices.size():
		if view.snapshot.feature(view._page_indices[i]).key==known.key:found=i;break
	ck(found>=0,"specific real source locator found")
	if found>=0:view.locations.item_selected.emit(found)
	ck(view.detail.text.contains(known.name) and map.camera_uv.distance_to(Map.uv_for(a[0],a[1]))<.000001,"named locator navigation leaves active chart marker fixed")
	ck(native_unchanged(scene,hash,cell,key),"search/feature navigation does not move native residents or camera")
	view.search.text="";view.search.text_changed.emit("")
	view.category.select(1);view.category.item_selected.emit(1)
	ck(view.locations.item_count==3,"three actual named ocean records")
	scene.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);await frames()
	ck(not view.visible and not scene._leave_dialog.visible and not root.disable_3d and scene._terrain_root.visible and scene.city_hud.get_parent().visible and native_unchanged(scene,hash,cell,key),"actual Back restores exact local view and time")
	root.disable_3d=true
	ck(scene.open_source_planet_atlas(),"reopen same actual source map")
	ck(view.map.texture.get_rid()==texture_rid,"no duplicate source texture on reopen")
	await frames(8)
	var close_point:=Geometry.point(view.close_button,view.close_button.size*.5)
	mouse(close_point,true);await frames(2);mouse(close_point,false);await frames(6)
	ck(not view.visible and not scene._leave_dialog.visible and root.disable_3d,"actual Return button preserves preexisting 3D-disabled state")
	if view.visible:view.close_atlas()
	root.disable_3d=false
	var prior_path:=ProjectSettings.globalize_path("user://source_atlas_v1_qa")
	ck(scene.save_world(prior_path).ok,"save exact mapped v1 state")
	ck(scene.load_world(prior_path).ok,"restore actual mapped v1 state and source atlas")
	if not await wait_source(scene):quit(1);return
	ck(scene.geo_last_result.get("ok",false) and scene.session.last_state.hash==hash and scene.session.world_key!=key and scene.source_atlas.stats().image_sha==stats.image_sha and scene.source_atlas.stats().catalogue_sha==stats.catalogue_sha,"v1 save/restore exact state and same real atlas digest")
	ck(scene.expand_world().ok,"actual guarded wider mapped chart")
	if not await wait_source(scene):quit(1);return
	ck(scene.geo_last_result.get("ok",false) and scene.session.local_terrain_schema==2 and scene.source_atlas.is_bound_for(scene.session.local_terrain_hash) and scene.source_atlas.stats().image_sha==stats.image_sha and scene.source_atlas.stats().catalogue_sha==stats.catalogue_sha,"expanded local source uses same actual full atlas, distinct source identity")
	var expanded_hash:String=scene.session.last_state.hash
	ck(scene.open_source_planet_atlas() and view.caption.text.contains("16 × 16 km"),"actual active expanded chart label and globe")
	await click(view.close_button)
	ck(scene.session.last_state.hash==expanded_hash,"expanded atlas view read-only")
	var expanded_path:=ProjectSettings.globalize_path("user://source_atlas_v2_qa")
	ck(scene.save_world(expanded_path).ok and scene.load_expanded_world(expanded_path).ok,"save/restore expanded native chart")
	if not await wait_source(scene):quit(1);return
	ck(scene.geo_last_result.get("ok",false) and scene.session.last_state.hash==expanded_hash and scene.source_atlas.stats().image_sha==stats.image_sha,"expanded save/restore exact state and regenerated actual atlas")
	scene.queue_free();await frames()
	ck(not root.disable_3d,"mapped scene teardown restores viewport")
	var generated:=Generated.instantiate();root.add_child(generated);await frames()
	ck(generated.start_world("-72931").ok,"distinct actual generated negative sphere")
	if not await wait_source(generated):quit(1);return
	ck(generated.geo_last_result.get("ok",false) and generated.source_atlas!=null and generated.source_atlas.stats().image_sha!=stats.image_sha and generated.source_atlas.stats().catalogue_sha!=stats.catalogue_sha and generated.source_atlas.stats().image_sha=="1f44e8efef2e126b34da0350d1357fe410b444e1547409411537e7b1c7ca5b25" and generated.source_atlas.stats().catalogue_sha=="83bf4835fb943f6463e7cdf185c7ff0cfe4f13ba2a51396d9b9f20d5f3dfc1e8","distinct seed produces actual different map/geography")
	if generated.source_atlas!=null:
		var distinct_hash:String=generated.session.last_state.hash
		ck(generated.open_source_planet_atlas() and generated.source_atlas_overview.caption.text.contains("-72931"),"distinct generated source visible")
		generated.source_atlas_overview.close_atlas()
		ck(generated.session.last_state.hash==distinct_hash,"distinct source atlas read-only")
		print("SOURCE_ATLAS_GENERATED ",generated.source_atlas.stats())
	generated.queue_free();await frames()
	var ordinary:=Ordinary.instantiate();root.add_child(ordinary);await frames()
	ck(not ordinary.has_method("open_source_planet_atlas"),"ordinary native planar mode has no invented source atlas")
	ordinary.queue_free();await frames()
	print("NATIVE_SOURCE_PLANET_ATLAS checks=",checks," failures=",failures);quit(1 if failures else 0)
