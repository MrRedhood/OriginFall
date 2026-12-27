extends SceneTree
var failed:=0
var checks:=0
func ck(v:bool,m:String)->void:
	checks+=1
	if not v:failed+=1;push_error(m)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var scene=load("res://planet_preview.tscn").instantiate();root.add_child(scene)
	var expiry:=Time.get_ticks_msec()+150000
	while Time.get_ticks_msec()<expiry and not scene.living.ready_for_life:await create_timer(.1).timeout
	scene._toggle_map()
	ck(scene.map_open and scene.map.visible and scene.atlas_panel.visible and scene.atlas_panel.catalog.count()==24836,"Actual scene atlas opens")
	var atlas=scene.atlas_panel.catalog
	var query:Dictionary=atlas.begin_query("","forest")
	var result:Dictionary=atlas.page(query,0,24)
	ck(result.get("ok",false) and result.rows.size()==24,"Actual bounded named feature page")
	var key:String=result.rows[0].key
	var loc:Dictionary=atlas.locate(key,atlas.revision())
	ck(not loc.is_empty(),"Actual feature locate")
	if not loc.is_empty():
		var old_lat:float=scene.world.anchor_lat;var old_lon:float=scene.world.anchor_lon
		var lat:float=loc.latitude_radians;var lon:float=loc.longitude_radians
		scene._atlas_locate(key,lat,lon,scene.world.world_seed+1)
		ck(scene.world.anchor_lat==old_lat and scene.world.anchor_lon==old_lon,"Stale world launch rejected")
		scene.atlas_panel.locate_requested.emit(key,lat,lon,scene.world.world_seed)
		ck(not scene.map_open and scene.world.distance_m(scene.world.anchor_lat,scene.world.anchor_lon,lat,lon)<.05,"Actual map jumps to feature coordinates")
	print("ACTUAL ATLAS BRIDGE checks=",checks," failures=",failed)
	scene.queue_free();await process_frame;await process_frame;quit(1 if failed else 0)
