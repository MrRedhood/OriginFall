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
		if not root.get_visible_rect().has_point(projected):continue
		var picked:Dictionary=scene.inspect_screen(projected)
		if not picked.is_empty():found=picked;screen=projected;break
	check(not found.is_empty(),"Actual scene projection selects real asset")
	if not found.is_empty():
		var e:=InputEventMouseButton.new();e.position=screen;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;scene._unhandled_input(e)
		e=InputEventMouseButton.new();e.position=screen;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;scene._unhandled_input(e)
		check(scene.profile_panel.visible and scene.profile_panel.current.asset_id==found.asset_id,"Actual click opens same profile")
		check(scene.profile_panel.body.text.contains("Where to find") and scene.profile_panel.body.text.contains("How to obtain"),"Profile content shown")
		print("PROFILE_UI ",found.asset_id," ",found.name," visible_candidates=",candidates.size())
		scene.profile_panel.close_profile()
		check(not scene.profile_panel.visible,"Close profile")
	scene.queue_free()
	await process_frame
	await process_frame
	print("PROFILE_CHECKS ",checked," failures=",failed," total=",total," cache_namespaces=",p.cache_count())
	quit(1 if failed else 0)
