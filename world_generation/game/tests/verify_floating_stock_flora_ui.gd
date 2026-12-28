extends "res://game/tests/verify_real_gather_feedback.gd"
## Generated scene, actual floating mat profile command from dry bank.
const SEED=1234567
const SITES=[
 ["PLT-000185",121394857,128799186,"Collect Duckweed biomass","duckweed_biomass",10,.606538434215469,-.329926230908300],
 ["PLT-000186",61300855,17635626,"Collect Azolla biomass","azolla_biomass",10,-.471305902531030,-2.786575158859770]
]
func run()->void:
	var scene=load("res://planet_preview.tscn").instantiate()
	scene.set_requested_world(SEED,false);root.add_child(scene)
	ck(await boundary(scene),"Real new generated world ready")
	if scene.workshop==null or not scene.workshop.ready:scene.queue_free();quit(1);return
	scene.living.game_speed=0
	ck(scene.world.flora_revision()==preload("res://planet_world.gd").FLORA_CURRENT and scene.workshop.production.inventory_snapshot().is_empty(),"Actual revision7 starts with no stock")
	var w=scene.world;var receipt_count:=0;var rays:=0
	for site:Array in SITES:
		var row:int=site[1];var col:int=site[2]
		var source:="PLANT:%s:%d:%d"%[SEED,row,col]
		var step:float=16.0/w.RADIUS_M;var center:float=-PI/2+(row+.5)*step;var columns:=maxi(1,roundi(TAU*w.RADIUS_M*cos(center)/16.0))
		var lat:float=-PI/2+(row+.15+.7*w.plant_noise(row,col,0,31))*step;var lon:float=(col+.15+.7*w.plant_noise(row,col,0,32))*TAU/columns-PI
		scene._jump(site[6],site[7]);scene.zoom=35.0;scene._update_camera();await process_frame
		ck(await boundary(scene),"Actual seeded source focus")
		scene.living.game_speed=0
		var selected:Dictionary={}
		var end:=Time.get_ticks_msec()+120000
		while Time.get_ticks_msec()<end:
			var item:Dictionary=scene._natural_candidate(source)
			if not item.is_empty() and item.asset==site[0] and item.get("supplemental_revision",0)==7 and not item.get("floating_visual_positions",[]).is_empty():
				var context:Dictionary=scene._workshop_context()
				if w.aquatic_shore_access(item.lat,item.lon,context.lat,context.lon,0):
					var actual_meshes:=0
					for candidate in scene._inspect_candidates():
						if candidate.id!=source:continue
						actual_meshes+=1
						var point:Vector3=candidate.transform*candidate.bounds.get_center()
						if scene.camera.is_position_behind(point):continue
						var pos:Vector2=scene.camera.unproject_position(point)
						if root.get_visible_rect().has_point(pos) and scene.inspect_screen(pos).get("instance_id","")==source:selected={"row":item,"screen":pos};break
					if actual_meshes>0:
						if selected.is_empty():selected={"row":item}
						break
			await create_timer(.2).timeout
		ck(not selected.is_empty(),"Actual reachable streamed stock source")
		if selected.is_empty():scene.queue_free();quit(1);return
		if selected.has("screen"):scene._tap_profile(selected.screen);rays+=1
		else:select_streamed(scene,selected.row)
		var panel=scene.profile_panel
		ck(panel.visible and panel.current.instance_id==source and panel.body.text.contains("Revision 7") and panel.body.text.contains("dry bank within 4 m") and panel.body.text.contains("raw game stock"),"Actual clear revised profile")
		var button:=button_for(panel,site[3])
		ck(button!=null,"Actual source-specific action")
		if button==null:scene.queue_free();quit(1);return
		button.pressed.emit();ck(await wait_action(scene),"Actual profile action dispatched")
		receipt_count+=1
		ck(scene.workshop.production.available(site[4])==site[5] and scene.workshop.gathering.receipts.size()==receipt_count and scene.workshop.production.audit().valid,"Finite actual receipt conserved")
		ck(panel.visible and panel.current.instance_id==source and panel.action_feedback.text.contains("Recovered"),"Real inline feedback")
	print("FLOATING7_UI checks=",checks," failures=",failures," mesh_rays=",rays," stock=",scene.workshop.production.inventory_snapshot())
	scene.queue_free();await process_frame;await process_frame;quit(1 if failures else 0)
