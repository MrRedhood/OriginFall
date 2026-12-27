extends SceneTree
const Solar=preload("res://game/scripts/solar_presentation.gd")
const World=preload("res://planet_world.gd")
var checks:=0
var failures:=0
var report:Array=[]
func ck(ok:bool,message:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(message)
func _initialize()->void:call_deferred("run")
func previous(latitude:float,longitude:float,tick:int,climate:Dictionary)->Dictionary:
	# Exact prior light/environment equation preserved for clear weather.
	var day:=180+tick/Solar.DAY_TICKS
	var time:=fposmod(float(tick%Solar.DAY_TICKS)/Solar.DAY_TICKS+.5+longitude/TAU,1.0)
	var angle:=TAU*(time-.5)
	var decl:=.4091*sin(TAU*(posmod(day,365)-80)/365.0)
	var up:=sin(latitude)*sin(decl)+cos(latitude)*cos(decl)*cos(angle)
	var daylight:=smoothstep(-.14,.18,up)
	var solar:=maxf(0.0,up)
	var storm:=.55 if bool(climate.get("storm",false)) else 1.0
	var haze:=clampf(float(climate.get("humidity",.4)),0,1)
	return {"sky":Color("#132239").lerp(Color("#a1c3d1"),daylight),"sun_energy":pow(solar,.42)*1.35*storm,"ambient_energy":lerpf(.24,.75,daylight)*lerpf(1.0,.86,haze),"sun_color":Color("#ffad78").lerp(Color("#fff4db"),smoothstep(0.0,.35,solar))}
func noon_tick(lon:float)->int:return posmod(roundi(-lon/TAU*Solar.DAY_TICKS),Solar.DAY_TICKS)
func luminance(c:Color)->float:return c.r*.2126+c.g*.7152+c.b*.0722
func pure_checks()->void:
	var clear={"humidity":.4,"temperature_c":20.0,"precipitation_mm_day":0.0,"wind_m_s":4.0}
	for tick in [0,3600,10800,15500,21600]:
		for pos in [Vector2(0,0),Vector2(.7,-1.2),Vector2(-1.1,2.6)]:
			var old:=previous(pos.x,pos.y,tick,clear)
			var new:=Solar.state(pos.x,pos.y,tick,clear)
			for k in old:ck(new[k]==old[k],"exact clear baseline "+k)
			ck(new.ambient_color==Color("#bfc8c1"),"exact clear ambient color")
	var slightly_humid_clear={"humidity":.75,"temperature_c":20.0}
	var humid_clear:=Solar.state(0,0,0,slightly_humid_clear)
	ck(humid_clear.weather.kind=="clear" and humid_clear.sky==previous(0,0,0,slightly_humid_clear).sky and humid_clear.sun_energy==previous(0,0,0,slightly_humid_clear).sun_energy,"any declared clear sky retains prior appearance")
	var night:=Solar.state(0,0,Solar.DAY_TICKS/2,clear)
	var snow:=Solar.state(0,0,0,{"humidity":.86,"temperature_c":-6.0,"precipitation_mm_day":12.0,"wind_m_s":7.0,"snow_cover_m":.7})
	var rain:=Solar.state(0,0,0,{"humidity":.86,"temperature_c":16.0,"precipitation_mm_day":12.0,"wind_m_s":7.0})
	var storm:=Solar.state(0,0,0,{"humidity":.90,"temperature_c":24.0,"precipitation_mm_day":25.0,"storm":true,"wind_m_s":13.0})
	var storm_night:=Solar.state(0,0,Solar.DAY_TICKS/2,{"humidity":.90,"precipitation_mm_day":25.0,"storm":true})
	var base:=Solar.state(0,0,0,clear)
	ck(rain.weather.kind=="rain" and rain.weather.caption.contains("12.0 mm/day") and rain.weather.caption.contains("wind 7 m/s"),"actual rates labelled daily")
	ck(snow.weather.kind=="snow" and snow.sky!=rain.sky and snow.weather.caption.contains("snow cover 0.7 m"),"distinct snowy day sky")
	ck(storm.weather.kind=="storm" and storm.sun_energy<base.sun_energy and storm.ambient_energy<base.ambient_energy and luminance(storm.sky)<luminance(base.sky),"storm sky and light readably darkened")
	ck(rain.sun_energy<base.sun_energy and rain.sky!=base.sky,"rainy sky/cloud dims light")
	ck(storm_night.sun_energy==0 and night.sun_energy==0 and luminance(storm_night.sky)<.2 and luminance(storm_night.sky)<luminance(storm.sky),"night remains dark without false night sun")
	ck(Solar.weather({"temperature_c":-8,"snow_cover_m":1.3,"humidity":.5,"precipitation_mm_day":0}).kind=="snow_cover","standing snow is not falling precipitation")
	ck(Solar.weather({"temperature_c":-3,"humidity":.5,"precipitation_mm_day":0}).kind=="frost","freezing explicitly identified")
	ck(Solar.weather({"temperature_c":30,"humidity":.1,"drought":true}).kind=="drought","actual drought flag shown")
	ck(Solar.weather({"temperature_c":20,"humidity":.95,"precipitation_mm_day":0}).kind=="overcast","humid cloud approximation distinguished from rain")
	ck(Solar.weather({}).kind=="unknown","legacy absent climate honest fallback")
	var malformed:=Solar.state(0,0,0,{"humidity":NAN,"wind_m_s":INF,"precipitation_mm_day":"not numeric"})
	ck(is_finite(malformed.ambient_energy) and is_finite(malformed.sun_energy),"malformed view scalars safely bounded")
func actual_sites(w)->Dictionary:
	var found:Dictionary={}
	var fallback:Dictionary={}
	# Test search only, not runtime. Prefer actual daytime sites so the
	# environment distinction is exercised by live scene, not just midnight.
	for y in range(17,490,9):
		for x in range(3,World.WIDTH,13):
			var coord:Array=w.center(Vector2i(x,y))
			var f:Dictionary=w.sample(coord[0],coord[1],180)
			var conditions:=Solar.weather(f.climate)
			var kind:String=conditions.kind
			if kind in ["rain","snow"] and conditions.precipitation_mm_day<5.0:continue
			if kind not in ["clear","rain","snow","storm","snowstorm"]:continue
			if not fallback.has(kind):fallback[kind]={"coord":coord,"sample":f}
			if not found.has(kind) and Solar.state(coord[0],coord[1],0,f.climate).altitude_degrees>12.0:
				found[kind]={"coord":coord,"sample":f}
			if found.has("clear") and found.has("rain") and found.has("snow") and (found.has("storm") or found.has("snowstorm")):return found
	for key in fallback:
		if not found.has(key):found[key]=fallback[key]
	return found
func run()->void:
	pure_checks()
	var scene=load("res://planet_preview.tscn").instantiate()
	scene.set_requested_world(World.SEED,false)
	root.add_child(scene)
	var deadline:=Time.get_ticks_msec()+90000
	while (scene.workshop==null or not scene.workshop.ready or scene.living==null or not scene.living.ready_for_life or scene.living.focus_job!=null) and Time.get_ticks_msec()<deadline:
		await create_timer(.05).timeout
	ck(scene.workshop!=null and scene.workshop.ready and scene.living.ready_for_life,"actual world preview ready")
	if scene.workshop==null or not scene.living.ready_for_life:scene.queue_free();quit(1);return
	scene.living.game_speed=0
	var w=scene.world
	var atlas_hash:String=w.atlas_hash();var environment_hash:String=w.environment_hash()
	var sites:=actual_sites(w)
	var storm_key:="storm" if sites.has("storm") else "snowstorm"
	ck(sites.has("clear") and sites.has("rain") and sites.has("snow") and sites.has(storm_key),"actual generated clear/rain/snow/storm sites")
	if not sites.has(storm_key):scene.queue_free();quit(1);return
	var stale_focus_cases:=0
	for key in ["clear","rain","snow",storm_key]:
		var coord:Array=sites[key].coord
		var sample:Dictionary=sites[key].sample
		var midday:=Solar.state(coord[0],coord[1],noon_tick(coord[1]),sample.climate)
		var midnight:=Solar.state(coord[0],coord[1],posmod(noon_tick(coord[1])+Solar.DAY_TICKS/2,Solar.DAY_TICKS),sample.climate)
		ck(midday.weather.kind==key and midnight.weather.kind==key and sample==w.sample(coord[0],coord[1],180),"actual climate deterministic "+key)
		ck(midnight.sun_energy<=midday.sun_energy,"actual site's solar direction preserved "+key)
		# Jump only the renderer location; no next frame occurs before this
		# snapshot/visual-only comparison, so the life focus may still be stale.
		scene._jump(coord[0],coord[1])
		var tick:int=scene.living.ecology.tick
		var old_ecology:String=scene.living.ecology.state_hash()
		var old_plants:Dictionary=scene.living.plants.snapshot()
		var old_stock:Dictionary=scene.workshop.production.snapshot()
		var old_construction:Dictionary=scene.workshop.construction.snapshot()
		var actual:Dictionary=w.local_sample(scene.target.x,scene.target.z,180+tick/Solar.DAY_TICKS)
		var expected:=Solar.state(coord[0],coord[1],tick,actual.climate)
		if Solar.weather(scene.living.climate).kind!=expected.weather.kind:stale_focus_cases+=1
		var old_child_count:int=scene.get_child_count()
		scene.last_solar_tick=-1;scene._update_solar()
		ck(scene.sky_environment.background_color.is_equal_approx(expected.sky) and scene.sky_environment.ambient_light_color.is_equal_approx(expected.ambient_color),"real scene sky+ambient color "+key)
		ck(is_equal_approx(scene.sun_light.light_energy,expected.sun_energy) and is_equal_approx(scene.sky_environment.ambient_light_energy,expected.ambient_energy),"real scene weather light "+key)
		ck(scene.label.text.contains(expected.weather.caption),"real HUD current camera-local actual conditions "+key)
		ck(scene.get_child_count()==old_child_count,"no weather render nodes created "+key)
		ck(scene.living.ecology.state_hash()==old_ecology and scene.living.plants.snapshot()==old_plants and scene.workshop.production.snapshot()==old_stock and scene.workshop.construction.snapshot()==old_construction,"visual refresh preserves all owners "+key)
		scene.set_graphics_preferences({"schema":1,"profile":"low","fps_cap":35})
		scene.last_solar_tick=-1;scene._update_solar()
		ck(scene.sky_environment.background_color.is_equal_approx(expected.sky) and scene.sky_environment.ambient_light_color.is_equal_approx(expected.ambient_color),"same cheap environment in Performance "+key)
		report.append({"kind":key,"loc":[coord[0],coord[1]],"precipitation_mm_day":sample.climate.precipitation_mm_day,"temperature_c":sample.climate.temperature_c,"wind_m_s":sample.climate.wind_m_s,
			"noon_sky":"#"+midday.sky.to_html(false),"night_sky":"#"+midnight.sky.to_html(false),"actual_scene_sky":"#"+scene.sky_environment.background_color.to_html(false),
			"noon_sun":midday.sun_energy,"noon_ambient":midday.ambient_energy,"actual_scene_caption":expected.weather.caption})
	ck(stale_focus_cases>0,"actual camera weather correct even with stale life-focus weather")
	ck(w.atlas_hash()==atlas_hash and w.environment_hash()==environment_hash,"exact planet hashes unchanged")
	print("WEATHER VISUAL checks=",checks," failures=",failures," stale_focus_cases=",stale_focus_cases," atlas=",atlas_hash," environment=",environment_hash," actual=",JSON.stringify(report))
	# Do not advance queued test-only focus; close actual scene normally.
	scene.queue_free();await process_frame;quit(1 if failures else 0)
