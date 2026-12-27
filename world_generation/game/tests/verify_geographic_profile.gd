extends SceneTree
const Geography=preload("res://game/scripts/geography_observed.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func run()->void:
	root.size=Vector2i(960,600);var scene=load("res://planet_preview.tscn").instantiate();root.add_child(scene)
	var expiry:=Time.get_ticks_msec()+150000
	while Time.get_ticks_msec()<expiry and (scene.worker!=null or not scene.living.ready_for_life or scene.workshop==null):await create_timer(.05).timeout
	ck(scene.atlas_panel.catalog.is_bound(),"Actual reference world atlas bound")
	if not scene.atlas_panel.catalog.is_bound():scene.queue_free();quit(1);return
	var cat=scene.atlas_panel.catalog;var seed:int=scene.world.world_seed
	for key in ["DEP-00001","CAV-00001","RCK-00001"]:
		var d:Dictionary=cat.detail(key);ck(not d.is_empty(),"Actual feature "+key)
		var view:Dictionary=Geography.inspect(cat,key,str(d.known.asset_id),seed);ck(view.get("Named geographic feature")==d.name and view.get("Registered feature ID")==key,"Exact stable named observation")
		ck(Geography.inspect(cat,key,"unrelated",seed).is_empty() and Geography.inspect(cat,key,d.known.asset_id,seed+1).is_empty(),"Mismatched asset/seed fails closed")
		ck(not str(view.get("Availability","")).is_empty(),"No invented stock")
		view["Named geographic feature"]="fake";ck(Geography.inspect(cat,key,d.known.asset_id,seed)["Named geographic feature"]==d.name,"Copy-only observation")
	ck(Geography.inspect(cat,"DETAIL:20261227:1:1","PRS-000142",seed).is_empty(),"Decorative marker cannot impersonate deposit")
	var chosen:Dictionary={};var hitpos:=Vector2.ZERO
	var stock_before:String=JSON.stringify(scene.workshop.production.snapshot()).sha256_text()
	# Jump the developer camera to actual named source, never create an extraction actor.
	for i in range(1,4):
		var key:="DEP-%05d"%i;var d:Dictionary=cat.detail(key)
		if d.is_empty():continue
		while scene.living.focus_job!=null:await process_frame
		scene._atlas_locate(key,d.location.latitude_radians,d.location.longitude_radians,seed)
		scene.zoom=70.0;scene._update_camera()
		var stop:=Time.get_ticks_msec()+25000
		while Time.get_ticks_msec()<stop:
			for cand in scene._inspect_candidates():
				if cand.id!=key:continue
				var center:Vector3=cand.transform*cand.bounds.get_center()
				if scene.camera.is_position_behind(center):continue
				var screen:Vector2=scene.camera.unproject_position(center)
				if not root.get_visible_rect().has_point(screen):continue
				var view:Dictionary=scene.inspect_screen(screen)
				if view.get("instance_id")==key:chosen=view;hitpos=screen;break
			if not chosen.is_empty():break
			await create_timer(.05).timeout
		if not chosen.is_empty():break
	ck(not chosen.is_empty(),"Actual rendered named deposit selected via camera bound")
	if not chosen.is_empty():
		ck(chosen.observed.has("Named geographic feature") and chosen.observed.has("Generated atlas estimate"),"Actual tap profile contains atlas observation")
		ck(scene._gather_actions(chosen).is_empty(),"No extraction action from visual observation")
		# Actual profile open retains verified observation; no stock transaction.
		scene._tap_profile(hitpos);ck(scene.profile_panel.visible and scene.profile_panel.current.instance_id==chosen.instance_id and scene.profile_panel.body.text.contains("No verified recoverable stock"),"Real profile displays explicit deposit limitation")
		# Actual profile button uses the exact definition (not the instance ID)
		# and opens the static guide without turning atlas estimates into stock.
		scene.profile_panel.reference_button.emit_signal("pressed")
		ck(not scene.profile_panel.visible and scene.recipe_book.visible and scene.recipe_book.selected_id==chosen.asset_id,"Real profile button opens exact canonical guide entry")
		ck(not scene.recipe_book.detail.text.contains("Instance:") and not scene.recipe_book.detail.text.contains("Generated atlas estimate"),"Definition reference does not pretend to be live observation")
		ck(scene.recipe_book.find_asset_reference("")>=4000,"Whole guide available")
		var last_id:String=scene.recipe_book._filtered[-1].id
		ck(scene.recipe_book.select_reference(last_id) and scene.recipe_book.selected_id==last_id and scene.recipe_book.next.disabled,"Exact ID selection finds actual final page")
		var page_before:String=scene.recipe_book.page_label.text
		ck(not scene.recipe_book.open_asset_reference("DEP-FAKE-BOGUS") and scene.recipe_book.selected_id==last_id and scene.recipe_book.page_label.text==page_before,"Unknown ID preserves valid guide")
	ck(stock_before==JSON.stringify(scene.workshop.production.snapshot()).sha256_text(),"Read-only feature inspection and view jump create no stock")
	print("GEOGRAPHIC_PROFILE checks=",checks," failures=",failures," selected=",chosen.get("instance_id","")," seed=",seed)
	scene.queue_free();await process_frame;await process_frame;quit(1 if failures else 0)
