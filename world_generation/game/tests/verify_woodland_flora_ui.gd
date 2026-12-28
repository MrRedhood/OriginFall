extends "res://game/tests/verify_real_gather_feedback.gd"
const WORLD=preload("res://planet_world.gd")
const SEED=1234567
const SOURCE="PLANT:1234567:43242795:19989449"
func run()->void:
	var scene=load("res://planet_preview.tscn").instantiate()
	scene.set_requested_world(SEED,false);root.add_child(scene)
	ck(await boundary(scene),"Actual new generated menu-scene configured")
	if scene.workshop==null or not scene.workshop.ready:scene.queue_free();quit(1);return
	scene.living.game_speed=0
	ck(scene.world.flora_revision()==WORLD.FLORA_CURRENT and scene.workshop.production.inventory_snapshot().is_empty(),"New actual current revision preserves revision-2 woodland with no fixture inventory")
	var w=scene.world;var row:=43242795;var col:=19989449
	var step:float=16.0/w.RADIUS_M;var center:float=-PI/2+(row+.5)*step;var columns:=maxi(1,roundi(TAU*w.RADIUS_M*cos(center)/16.0))
	var lat:float=-PI/2+(row+.15+.7*w.plant_noise(row,col,0,31))*step;var lon:float=(col+.15+.7*w.plant_noise(row,col,0,32))*TAU/columns-PI
	scene._jump(lat,lon);scene.zoom=70.0;scene._update_camera();await process_frame
	ck(await boundary(scene),"Actual seeded poplar terrain focus")
	scene.living.game_speed=0
	var end:=Time.get_ticks_msec()+120000;var selected:Dictionary={}
	while Time.get_ticks_msec()<end:
		var item:Dictionary=scene._natural_candidate(SOURCE)
		if not item.is_empty() and item.asset=="PLT-000154" and item.get("supplemental",false):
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
	ck(not selected.is_empty(),"Exact actual streamed poplar identity, in reach")
	if selected.is_empty():scene.queue_free();quit(1);return
	if selected.has("screen"):scene._tap_profile(selected.screen)
	else:select_streamed(scene,selected.row)
	var panel=scene.profile_panel
	ck(panel.visible and panel.current.instance_id==SOURCE and panel.body.text.contains("revision 2") and panel.body.text.contains("published revision 1") and panel.body.text.contains("Biological capacity (not player inventory)"),"Actual accurate profile revision/biology text")
	var button:=button_for(panel,"Fell for Poplar log")
	ck(button!=null,"Exact existing felling action exposed")
	if button==null:scene.queue_free();quit(1);return
	button.pressed.emit();ck(await wait_action(scene),"Actual selected felling command resolved")
	ck(scene.workshop.production.available("poplar_log")==240 and scene.workshop.gathering.receipts.size()==1 and scene.workshop.production.audit().valid,"Actual 240 finite log receipt")
	ck(panel.visible and panel.current.instance_id==SOURCE and panel.action_feedback.text.contains("Recovered"),"Actual inline success retained")
	ck(scene.living.ecology.plants.view(SOURCE).stage=="felled","Actual ecology stage transitioned felled")
	button.pressed.emit();ck(await wait_action(scene) and scene.workshop.production.available("poplar_log")==240 and scene.workshop.gathering.receipts.size()==1,"Repeated selected felling gives no duplicate stock")
	print("WOODLAND_FLORA2_UI checks=",checks," failures=",failures," source=",SOURCE," logs=",scene.workshop.production.available("poplar_log")," ray=",selected.has("screen"))
	scene.queue_free();await process_frame;await process_frame;quit(1 if failures else 0)
