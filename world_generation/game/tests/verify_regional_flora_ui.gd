extends "res://game/tests/verify_real_gather_feedback.gd"
## Real new generated scene, streamed new tree and existing profile action dispatcher.
const SEED=1234567
const SOURCE="PLANT:1234567:65965827:305023667"
func run()->void:
	var scene=load("res://planet_preview.tscn").instantiate()
	scene.set_requested_world(SEED,false);root.add_child(scene)
	ck(await boundary(scene),"New independently generated world ready")
	if scene.workshop==null or not scene.workshop.ready:scene.queue_free();quit(1);return
	scene.living.game_speed=0
	ck(scene.world.flora_revision()==preload("res://planet_world.gd").FLORA_CURRENT and scene.workshop.production.inventory_snapshot().is_empty(),"Actual newest revision preserves rev3 source with no stock")
	var w=scene.world
	var row:=65965827;var col:=305023667
	var step:float=16.0/w.RADIUS_M;var center:float=-PI/2+(row+.5)*step;var columns:=maxi(1,roundi(TAU*w.RADIUS_M*cos(center)/16.0))
	var lat:float=-PI/2+(row+.15+.7*w.plant_noise(row,col,0,31))*step;var lon:float=(col+.15+.7*w.plant_noise(row,col,0,32))*TAU/columns-PI
	scene._jump(lat,lon);scene.zoom=70.0;scene._update_camera();await process_frame
	ck(await boundary(scene),"Real seeded Jackfruit focus")
	scene.living.game_speed=0
	var selected:Dictionary={}
	var end:=Time.get_ticks_msec()+120000
	while Time.get_ticks_msec()<end:
		var item:Dictionary=scene._natural_candidate(SOURCE)
		if not item.is_empty() and item.asset=="PLT-000022" and item.get("supplemental_revision",0)==3:
			var context:Dictionary=scene._workshop_context()
			if w.distance_m(item.lat,item.lon,context.lat,context.lon)<=160:
				for candidate in scene._inspect_candidates():
					if candidate.id!=SOURCE:continue
					var point:Vector3=candidate.transform*candidate.bounds.get_center()
					if scene.camera.is_position_behind(point):continue
					var screen:Vector2=scene.camera.unproject_position(point)
					if root.get_visible_rect().has_point(screen) and scene.inspect_screen(screen).get("instance_id","")==SOURCE:selected={"row":item,"screen":screen};break
				if selected.is_empty():selected={"row":item}
				break
		await create_timer(.2).timeout
	ck(not selected.is_empty(),"Actual reachable streamed Jackfruit")
	if selected.is_empty():scene.queue_free();quit(1);return
	if selected.has("screen"):scene._tap_profile(selected.screen)
	else:select_streamed(scene,selected.row)
	var panel=scene.profile_panel
	ck(panel.visible and panel.current.instance_id==SOURCE and panel.body.text.contains("revision 3") and panel.body.text.contains("Published revisions 0, 1 and 2") and panel.body.text.contains("Biological capacity (not player inventory)"),"Actual useful profile and old-world distinction")
	var collect:=button_for(panel,"Collect Jackfruit")
	ck(collect!=null,"Exact food action exposed")
	if collect==null:scene.queue_free();quit(1);return
	collect.pressed.emit();ck(await wait_action(scene),"Actual selected fruit command")
	ck(scene.workshop.production.available("jackfruit")==10 and scene.workshop.gathering.receipts.size()==1 and panel.action_feedback.text.contains("Recovered"),"Real finite source fruit and inline result")
	var fell:=button_for(panel,"Fell for Jackfruit tree log")
	ck(fell!=null,"Exact timber action exposed")
	if fell==null:scene.queue_free();quit(1);return
	fell.pressed.emit();ck(await wait_action(scene),"Actual selected felling command")
	ck(scene.workshop.production.available("jackfruit_tree_log")==240 and scene.workshop.gathering.receipts.size()==2 and scene.workshop.production.audit().valid,"Real finite timber and conservation")
	ck(panel.visible and panel.current.instance_id==SOURCE and panel.action_feedback.text.contains("Recovered") and scene.living.ecology.plants.view(SOURCE).stage=="felled","Actual lifecycle and selected profile update")
	print("REGIONAL_FLORA3_UI checks=",checks," failures=",failures," source=",SOURCE," fruit=",scene.workshop.production.available("jackfruit")," timber=",scene.workshop.production.available("jackfruit_tree_log")," mesh_ray=",selected.has("screen"))
	scene.queue_free();await process_frame;await process_frame;quit(1 if failures else 0)
