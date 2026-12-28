extends SceneTree
const Scene=preload("res://native_canonical_preview.tscn")
const FixedScene=preload("res://native_mapped_preview.tscn")
const Binding=preload("res://game/scripts/originai_local_geographic_binding.gd")
const GeneratedScene=preload("res://native_generated_geographic_preview.tscn")
const Weather=preload("res://game/scripts/native_weather_presentation.gd")
var checks:=0
var failures:=0
var states:=[]
var save_root:=ProjectSettings.globalize_path("user://weather_qa")
func ck(ok:bool,reason:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(reason)
func _initialize()->void:call_deferred("run")
func frames(n:int)->void:
	for i in n:await process_frame
func wait_ready(scene:Node,day:int)->bool:
	var deadline:=Time.get_ticks_msec()+120000
	while Time.get_ticks_msec()<deadline:
		if scene.session.last_state.get("day",-1)==day and scene.session.last_state.get("pending_days",1)==0 and scene.current_page.get("day",-2)==day and scene.terrain_stream.pending.is_empty():
			await frames(3);return true
		await process_frame
	return false
func check_scene(scene:Node,seed:String,expect_kind:String)->void:
	var result:Dictionary=scene.start_world(seed)
	ck(result.ok,"native canonical start "+seed)
	if not result.ok:return
	var began:=Time.get_ticks_usec();scene._service_native_weather();var first_service_us:=Time.get_ticks_usec()-began
	var ready:=await wait_ready(scene,0);ck(ready,"completed day local view "+seed)
	if not ready:return
	var hash_before:String=scene.session.last_state.hash
	var weather:Dictionary=scene.native_weather.receipt
	ck(scene.native_weather.query_key.size()==4 and Weather.valid_receipt(weather,scene.session.world_key,0,scene.native_weather.query_key[2]),"actual native completed-day weather "+seed)
	if weather.is_empty():return
	var kind:="storm" if weather.storm else "drought" if weather.drought else "rain" if int(weather.rainfall_mm)>0 else "clear"
	ck(kind==expect_kind,"actual known seeded weather "+seed+" "+kind)
	states.append({"seed":seed,"day":0,"hash":hash_before,"weather":weather.duplicate(),"first_service_us":first_service_us})
	var queries:int=scene.session.weather_queries;var applies:int=scene.native_weather.apply_count
	await frames(120)
	ck(scene.session.weather_queries==queries and scene.native_weather.apply_count==applies,"paused idle no repeated query or optical updates")
	ck(scene.session.refresh_state().hash==hash_before,"weather read does not mutate world hash")
	ck(scene.city_hud._weather_detail.text==scene.native_weather.description and scene.city_hud._weather_detail.text.contains("completed day 0"),"actual details native weather receipt accessible")
	var direct:Dictionary=scene.session.weather_chunk(scene.native_weather.query_key[2])
	ck(direct==weather,"exact repeated native read")
	var local_cell:Vector2i=scene.camera_native_cell()
	scene._camera.size=80;scene.focus_native_cell(local_cell,false);await frames(3)
	if kind in ["rain","storm"]:
		ck(is_instance_valid(scene.native_weather.effects.particles) and scene.native_weather.effects.particles.visible and scene.native_weather.effects.particles.multimesh.visible_instance_count<=210,"actual rain bounded balanced")
	else:ck(not is_instance_valid(scene.native_weather.effects.particles) or not scene.native_weather.effects.particles.visible,"no rain for dry native receipt")
	var now:int=scene.session.weather_queries
	var q:Dictionary=scene.graphics_preferences.duplicate();q.profile="high";scene.set_graphics_preferences(q);await frames(3)
	ck(scene.session.weather_queries==now,"quality change no repeated weather query")
	if kind in ["rain","storm"]:
		var count:int=scene.native_weather.effects.particles.multimesh.visible_instance_count
		ck(count>0 and count<=420 and (kind!="storm" or count==420),"actual Detail rainfall cap")
	q.profile="low";scene.set_graphics_preferences(q);await frames(3)
	ck(not scene.native_weather.environment.fog_enabled and (not is_instance_valid(scene.native_weather.effects.particles) or not scene.native_weather.effects.particles.visible),"actual lower quality no particles/fog")
	q.profile="balanced";scene.set_graphics_preferences(q);await frames(3)
	if scene.open_regional_map():
		await frames(3);ck((not is_instance_valid(scene.native_weather.effects.particles) or not scene.native_weather.effects.particles.visible) and not scene.native_weather.environment.fog_enabled and scene.session.weather_queries==now,"actual map hides weather rendering and no repeated query")
		scene.regional_map.close_map();await frames(3)
	scene._service_native_weather(false)
	ck((not is_instance_valid(scene.native_weather.effects.particles) or not scene.native_weather.effects.particles.visible) and scene.session.weather_queries==now,"source overview suspend hook hides local effect without read")
	scene._service_native_weather()
	scene._graphics_focused=false;scene._service_native_weather()
	ck((not is_instance_valid(scene.native_weather.effects.particles) or not scene.native_weather.effects.particles.visible) and scene.session.weather_queries==now,"focus loss hides actual local effect, no query")
	scene._graphics_focused=true;await frames(3)
	ck(scene.session.refresh_state().hash==hash_before,"camera quality map inspection preserve authoritative hash")
	# Choose a second actual chunk and demand one fresh receipt.
	scene.focus_native_cell(Vector2i(100,100),false);await frames(5)
	ck(scene.native_weather.receipt.get("x")==3 and scene.native_weather.receipt.get("y")==3,"native source follows actual focused chunk")
	ck(scene.session.refresh_state().hash==hash_before,"new region weather does not mutate history")
func _cleanup(directory:String)->void:
	var d:=DirAccess.open(directory)
	if d!=null:
		for f in d.get_files():d.remove(f)
func same_weather(a:Dictionary,b:Dictionary)->bool:
	var aa:=a.duplicate();var bb:=b.duplicate();aa.erase("world_key");bb.erase("world_key");return aa==bb
func persistence(scene:Node)->void:
	# Restore at the actual founder's current chunk, not an arbitrary camera
	# pan. Weather is derived/read-only and does not enter the save schema.
	scene.focus_native_cell(Vector2i.ZERO,false);await frames(5)
	var prior:Dictionary=scene.native_weather.receipt.duplicate()
	var hash_before:String=scene.session.last_state.hash
	var folder:=save_root.path_join("planar");_cleanup(folder)
	var saved:Dictionary=scene.save_world(folder)
	ck(saved.ok and saved.hash==hash_before,"real native checkpoint weather not persisted separately")
	var loaded:Dictionary=scene.load_world(folder)
	ck(loaded.ok and loaded.hash==hash_before,"real native checkpoint restores same hash")
	ck(await wait_ready(scene,0),"restored weather scene ready")
	ck(same_weather(prior,scene.native_weather.receipt),"restored native weather exact for same chunk/day")
	var query_count:int=scene.session.weather_queries
	var partial:Dictionary=scene.advance_day(1)
	ck(partial.get("ok",false) and scene.session.last_state.get("pending_days",0)>0,"real partial native work pending")
	if scene.session.last_state.get("pending_days",0)>0:
		scene._service_native_weather()
		ck(scene.session.weather_queries==query_count and (not is_instance_valid(scene.native_weather.effects.particles) or not scene.native_weather.effects.particles.visible),"no weather query or particles during actual pending day")
	ck(await wait_ready(scene,1),"actual completed next native day")
	ck(scene.native_weather.receipt.get("day")==1 and scene.native_weather.query_key[1]==1,"actual native weather changes only on complete day")
	var state:Dictionary=scene.session.refresh_state()
	ck(state.get("day")==1 and state.get("pending_days")==0,"actual simulation completed day not skipped")
	_cleanup(folder)
func verify_mapped()->void:
	var scene:=GeneratedScene.instantiate();root.add_child(scene);await frames(2)
	ck(scene.start_world("42891").ok,"actual generated mapped source start")
	var ready:=await wait_ready(scene,0);ck(ready,"actual generated mapped scene ready")
	if not ready:scene.queue_free();return
	var hash_before:String=scene.session.last_state.hash
	var receipt:Dictionary=scene.native_weather.receipt
	ck(Weather.valid_receipt(receipt,scene.session.world_key,0,Vector2i.ZERO),"mapped authoritative native weather receipt")
	for y in range(-1,2):
		for x in range(-1,2):
			var r:Dictionary=scene.session.weather_chunk(Vector2i(x,y))
			ck(Weather.valid_receipt(r,scene.session.world_key,0,Vector2i(x,y)),"actual mapped approved source weather "+str(Vector2i(x,y)))
	ck(not scene.session.weather_chunk(Vector2i(2,0)).ok,"unmapped outside source rejected")
	ck(scene.session.refresh_state().hash==hash_before,"mapped weather queries preserve authority")
	states.append({"seed":"42891 mapped","hash":hash_before,"weather":receipt})
	scene.queue_free();await frames(3)
func wait_geo(scene:Node)->bool:
	var deadline:=Time.get_ticks_msec()+180000
	while Time.get_ticks_msec()<deadline:
		await process_frame
		if scene._geo_worker==null:return scene.geo_last_result.get("ok",false)
	return false
func verify_expanded()->void:
	var scene:=FixedScene.instantiate();root.add_child(scene);await frames(2)
	ck(scene.start_world(Binding.NATIVE_SEED).ok,"actual fixed mapped source start")
	var ready:=await wait_geo(scene);ck(ready,"fixed actual source verified")
	if not ready:scene.queue_free();return
	ck(await wait_ready(scene,0),"fixed native weather ready")
	var old_source:String=scene.session.local_terrain_hash
	var old_weather:Dictionary=scene.native_weather.receipt.duplicate()
	var old_key:String=scene.session.world_key
	ck(not scene.session.weather_chunk(Vector2i(2,0)).ok,"outside initial geographic source weather rejected")
	var query_before:int=scene.session.weather_queries
	ck(scene.expand_world().ok,"actual geographic expansion requested")
	ready=await wait_geo(scene);ck(ready and scene.session.local_terrain_schema==2 and scene.session.local_terrain_hash!=old_source and scene.session.world_key==old_key,"expanded source actual same native world")
	if not ready:scene.queue_free();return
	ck(await wait_ready(scene,0),"expanded native weather ready")
	ck(scene.session.weather_queries>query_before and scene.native_weather.query_key.size()==4 and scene.native_weather.query_key[3]==scene.session.local_terrain_hash,"same-day source revision forces fresh weather receipt")
	ck(scene.native_weather.receipt==old_weather,"existing checked chunk weather remains unchanged across expansion")
	var hash_before:String=scene.session.last_state.hash
	ck(scene.focus_native_cell(Vector2i(80,0),false),"actual newly checked outer chunk focus")
	ck(await wait_ready(scene,0),"actual expanded outer weather ready")
	ck(Weather.valid_receipt(scene.native_weather.receipt,scene.session.world_key,0,Vector2i(2,0)),"actual newly expanded chunk native weather")
	ck(not scene.session.weather_chunk(Vector2i(3,0)).ok,"outside expanded source weather still rejected")
	ck(scene.session.refresh_state().hash==hash_before,"expanded weather reading preserves current native hash")
	states.append({"seed":"fixed source expanded","hash":hash_before,"source":scene.session.local_terrain_hash,"weather":scene.native_weather.receipt})
	scene.queue_free();await frames(3)
func run()->void:
	for pair in [["1","rain"],["4","drought"],["9","clear"],["12","storm"]]:
		var scene:=Scene.instantiate();root.add_child(scene);await frames(2)
		await check_scene(scene,pair[0],pair[1])
		if pair[0]=="12" and not scene.native_weather.receipt.is_empty():await persistence(scene)
		scene.queue_free();await frames(3)
	await verify_mapped()
	await verify_expanded()
	print("NATIVE_WEATHER_ACTUAL_SCENE checks=",checks," failures=",failures," states=",JSON.stringify(states));quit(0 if failures==0 else 1)
