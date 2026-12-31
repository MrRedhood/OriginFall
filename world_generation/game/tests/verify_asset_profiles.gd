extends SceneTree
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Catalog=preload("res://production_catalog.gd")
const Pick=preload("res://game/scripts/asset_pick.gd")
var checked:=0
var failed:=0
func check(v:bool,label:String)->void:
	checked+=1
	if not v:failed+=1;push_error(label)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	Input.use_accumulated_input=false
	root.size=Vector2i(960,600);await process_frame
	var p=Profiles.new(Catalog.new())
	var counts:Dictionary=p.counts()
	check(counts.primary_count>=3946 and counts.age_variant_count>=20,"Primary/age counts")
	var total:=0
	for group in counts.counts:
		var data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/asset_profiles/"+group+".json"))
		check(data.records.size()==int(counts.counts[group]),"Group counts "+group)
		for id in data.records:
			var r:Dictionary=p.definition(id)
			check(not r.is_empty() and not str(r.name).is_empty() and not str(r.description).is_empty() and not str(r.use).is_empty() and not str(r.find).is_empty() and not str(r.acquire).is_empty(),"Profile fields "+id)
			total+=1
	check(total==int(counts.primary_count)+int(counts.age_variant_count) and p.cache_count()<=3,"All profiles available at bounded cache")
	var cache_before:int=p.cache_count()
	var rows:Array=p.reference_rows()
	check(rows.size()==total and p.cache_count()==cache_before,"Compact asset reference includes all IDs without loading shards")
	var seen:Dictionary={}
	for row in rows:
		var d:Dictionary=p.definition(row[0]);seen[row[0]]=true
		check(d.get("name")==row[1] and d.get("category")==row[2],"Reference matches exact asset "+row[0])
	check(seen.size()==total and p.cache_count()<=3,"Reference unique and rich cache bounded")
	rows[0][1]="forged"
	check(p.reference_rows()[0][1]!="forged","Reference returns isolated copy")
	check(p.definition("../../secret").is_empty(),"Invalid ID rejection")
	check(p.definition("BLD-000001").find.contains("slope"),"Specific original site, not generic")
	check(p.definition("FAU-000001").lifecycle.development_days==669,"Elephant calendar")
	check(p.definition("JUV-PAN-000026").adult_id=="PAN-000026","Age variant relation")
	check(p.definition("PLT-000001").plant.growth_days==2920,"Apple maturity")
	check(not p.recipe_lines("flatbread").is_empty(),"Actual recipe linked")
	var changed:Dictionary=p.definition("FAU-000001");changed.name="bad"
	check(p.definition("FAU-000001").name!="bad","Copy isolation")
	var box:=AABB(Vector3(-1,-1,-1),Vector3(2,2,2))
	var hit:Dictionary=Pick.nearest(Vector3(0,0,10),Vector3(0,0,-1),[{"id":"far","bounds":box,"transform":Transform3D(Basis.IDENTITY,Vector3(0,0,3))},{"id":"near","bounds":box,"transform":Transform3D(Basis.IDENTITY,Vector3(0,0,7))}])
	check(hit.get("id")=="near","Nearest visible bounds hit")
	check(is_inf(Pick.distance(Vector3(8,0,10),Vector3(0,0,-1),box,Transform3D.IDENTITY)),"Ray miss")
	var scene=load("res://planet_preview.tscn").instantiate();root.add_child(scene)
	var deadline:=Time.get_ticks_msec()+150000
	while Time.get_ticks_msec()<deadline and (scene.chunks.size()<25 or not scene.living.ready_for_life or scene._inspect_candidates().size()<50):await create_timer(.1).timeout
	var candidates:Array=scene._inspect_candidates()
	check(candidates.size()>=50,"Actual visible candidate count")
	var found:Dictionary={}
	var screen:=Vector2.ZERO
	for item in candidates:
		var center:Vector3=item.transform*item.bounds.get_center()
		if scene.camera.is_position_behind(center):continue
		var projected:Vector2=scene.camera.unproject_position(center)
		# Pick an uncovered world location, not a menu/status/control hit.
		if not root.get_visible_rect().has_point(projected) or projected.x<180 or projected.x>750 or projected.y<235 or projected.y>550:continue
		var picked:Dictionary=scene.inspect_screen(projected)
		if not picked.is_empty():found=picked;screen=projected;break
	check(not found.is_empty(),"Actual scene projection selects real asset")
	if not found.is_empty():
		var e:=InputEventMouseButton.new();e.position=screen;e.global_position=screen;e.device=0;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;Input.parse_input_event(e.xformed_by(root.get_final_transform()))
		e=InputEventMouseButton.new();e.position=screen;e.global_position=screen;e.device=0;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;Input.parse_input_event(e.xformed_by(root.get_final_transform()))
		check(scene.profile_panel.visible and scene.profile_panel.current.asset_id==found.asset_id,"Actual click opens same profile")
		check(scene.profile_panel.body.text.contains("Where to find") and scene.profile_panel.body.text.contains("How to obtain"),"Profile content shown")
		print("PROFILE_UI ",found.asset_id," ",found.name," visible_candidates=",candidates.size())
		scene.profile_panel.close_profile()
		check(not scene.profile_panel.visible,"Close profile")
	var guide=scene.recipe_book
	var felt:Dictionary=scene.profile_catalog.production_catalog.recipe("felt")
	var felt_text:String=" ".join(scene.profile_catalog.recipe_lines("felt_sheet"))
	if scene.workshop!=null and scene.workshop.ready:
		check(guide._recipe_details(felt).contains("Conditional local water service") and felt_text.contains("Conditional local water service"),"Profile/guide agree on actual finite conditional felt service")
		check(felt_text.contains("entitlement required"),"Reference does not invent Bronze entitlement")
		var blocked:=false;var offworld:=false
		for recipe in scene.profile_catalog.production_catalog.list_recipes():
			var d:Dictionary=scene.workshop.construction.definition(recipe.workstation)
			if not offworld and d.is_empty():
				check(guide._recipe_details(recipe).contains("Station unavailable") and " ".join(scene.profile_catalog.recipe_lines(str(recipe.outputs.keys()[0]))).contains("Station unavailable"),"Profile and guide agree on unsupported offworld station")
				offworld=true
			elif not blocked and recipe.id!="felt" and not d.is_empty() and not d.get("operation_blockers",[]).is_empty():
				check(guide._recipe_details(recipe).contains("Operation service blockers") and " ".join(scene.profile_catalog.recipe_lines(str(recipe.outputs.keys()[0]))).contains("Operation service blockers"),"Profile and guide preserve genuine service blockers")
				blocked=true
		check(offworld and blocked,"Actual examples of unavailable/service-blocked recipe found")
	var digest_before:String=JSON.stringify(scene.workshop.production.snapshot()).sha256_text() if scene.workshop!=null and scene.workshop.ready else ""
	check(guide.find_asset_reference("BLD-000001")==1,"Exact asset ID search")
	check(guide.select_reference("BLD-000001") and guide.detail.text.contains("Where to find") and guide.detail.text.contains("slope") and not guide.detail.text.contains("Instance:"),"Actual guide uses same reference profile")
	check(guide.find_asset_reference("")==total and guide.list.item_count==guide.PAGE_SIZE,"All assets bounded first page")
	guide.next.emit_signal("pressed")
	check(guide.list.item_count==guide.PAGE_SIZE and guide.page_label.text.begins_with("2 /"),"Asset paging")
	check(guide.find_asset_reference("NONEXISTENT-ABC-XYZ")==0 and guide.list.item_count==0,"Missing reference empty")
	check(guide.find_reference("flatbread",false)>0,"Resource mode preserved")
	check(guide.find_reference("flatbread",true)>0,"Recipe mode preserved")
	check(digest_before.is_empty() or digest_before==JSON.stringify(scene.workshop.production.snapshot()).sha256_text(),"Asset reference does not mutate production")
	scene.queue_free()
	await process_frame
	await process_frame
	print("PROFILE_CHECKS ",checked," failures=",failed," total=",total," cache_namespaces=",p.cache_count())
	quit(1 if failed else 0)
