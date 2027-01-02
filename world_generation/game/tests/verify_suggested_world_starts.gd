extends "res://game/tests/verify_virtual_game_entry.gd"
const Presets=preload("res://game/scripts/virtual_start_presets.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
func run()->void:
	for climate in ["mild","temperate","harsh"]:
		var w:=V.new()
		check(w.configure_virtual(Presets.seed_for(climate),C.PLAY_SIDE_M,7,preload("res://planet_world.gd").FLORA_INDUSTRIAL_FIELDS,climate),"Actual selected seeded climate "+climate)
		var p:=Presets.point(w)
		check(p.size()==2,"Exact proposed legal point exists "+climate)
		if p.is_empty():continue
		var m:Array=w.global_meters(p[0],p[1]);var sample:Dictionary=w.sample(p[0],p[1],0)
		check(absf(m[0]-Presets.PLAY_ROWS[climate].x)<.001 and absf(m[1]-Presets.PLAY_ROWS[climate].z)<.001,"Exact metric coordinates")
		check(Camp.site(w,p[0],p[1]).is_empty() and sample.water=="none" and sample.freshwater_distance_m>40 and sample.freshwater_distance_m<80,"Actual dry legal riverbank, freshwater distance under 80m")
		check(w.sample(p[0],p[1],0).height==w.render_snapshot().sample(p[0],p[1],0).height,"Real site geography remains exact in render owner")
	var mismatch:=V.new();check(mismatch.configure_virtual(Presets.seed_for("mild"),C.SIDE_M,0,9,"harsh") and Presets.point(mismatch).is_empty(),"No suggested site for different seed-climate pair")
	var legacy:=V.new();check(legacy.configure_virtual(Presets.seed_for("temperate"),C.LEGACY_SIDE_M,0,preload("res://planet_world.gd").FLORA_SEED_STOCK) and Presets.point(legacy).is_empty(),"No new legacy-world scenario")
	root.size=Vector2i(640,320)
	var controller:=Menu.instantiate();root.add_child(controller);await process_frame
	controller.menu.show_play();await process_frame;await process_frame
	var climate:OptionButton=controller.menu.find_child("WorldClimate",true,false)
	var suggested:Button=controller.menu.find_child("SuggestedStartSeed",true,false)
	check(climate!=null and suggested!=null,"Actual compact suggestion control")
	if climate==null or suggested==null:controller.queue_free();await process_frame;quit(1);return
	controller.menu.scroll.ensure_control_visible(suggested);await process_frame;await process_frame
	check(Geometry.screen_from_local(suggested).x.length()*suggested.size.x>=43.9 and Geometry.screen_from_local(suggested).y.length()*suggested.size.y>=43.9,"Physical touch floor")
	climate.select(2);climate.item_selected.emit(2)
	suggested.pressed.emit()
	check(controller.menu.seed_editor.text==str(Presets.seed_for("harsh")) and controller.menu.requested_climate()=="harsh","Suggested button sets exact seed, not arbitrary terrain")
	if controller.storage.save_exists(Presets.seed_for("harsh")):check(false,"QA seed already used");controller.queue_free();await process_frame;quit(1);return
	controller.menu.start_button.pressed.emit()
	await controller.await_world_instance()
	var scene=controller.world
	check(scene!=null,"Live world requested by player")
	if scene==null:controller.queue_free();await process_frame;quit(1);return
	check(await wait_for(func():return scene.worker==null and scene.workshop!=null and scene.workshop.ready and scene.camp_picker!=null and not scene.camp_picker.confirm.disabled,90000),"Actual proposed settlement prepared")
	if scene.camp_picker==null or scene.camp_picker.confirm.disabled:controller.queue_free();await process_frame;quit(1);return
	var expected:Array=Presets.point(scene.world)
	check(not expected.is_empty() and scene._suggested_camp==expected,"Actual scene starts at verified riverbank suggestion")
	check(scene.workshop.camp==null,"Suggestion never creates settlers or any free stock before confirmation")
	scene._place_camp()
	check(scene.workshop.camp!=null and scene.workshop.camp.residents.size()==30 and scene.workshop.production.available("oak_branch")==54,"Actual normal starting survivors and ordinary stock, no seed reward")
	controller.queue_free();await process_frame
	print("SUGGESTED_WORLD_STARTS_QA checks=",checks," failures=",failures)
	quit(1 if failures else 0)
