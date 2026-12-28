extends SceneTree
const Weather=preload("res://game/scripts/native_weather_presentation.gd")
var checks:=0
var failures:=0
var calls:=0
var provided:Dictionary={}
func ck(ok:bool,reason:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(reason)
func _initialize()->void:call_deferred("run")
func provider(_chunk:Vector2i)->Dictionary:
	calls+=1;return provided
func sample_weather(world:String,day:int,chunk:Vector2i,rain:int,storm:bool=false,drought:bool=false,temp:int=230)->Dictionary:
	return {"ok":true,"schema":1,"world_key":world,"day":day,"x":chunk.x,"y":chunk.y,"temperature_deci_c":temp,"rainfall_mm":rain,"wind_kmh":25,"drought":drought,"storm":storm,"heat_exposure":0,"cold_exposure":0}
func run()->void:
	var stage:=Node3D.new();root.add_child(stage)
	var env:=Environment.new();var we:=WorldEnvironment.new();we.environment=env;stage.add_child(we)
	var cam:=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=80;stage.add_child(cam);cam.position=Vector3(0,48,48);cam.look_at(Vector3.ZERO)
	var light:=DirectionalLight3D.new();stage.add_child(light)
	var model:=Weather.new();model.bind(env,light,cam)
	var world:="test-only-presentation-fixture";var c:=Vector2i.ZERO
	ck(not env.fog_enabled and not is_instance_valid(model.effects.particles),"no weather allocation on startup")
	provided=sample_weather(world,0,c,0,false,true)
	model.service(provider,world,0,c,true,true,"balanced")
	ck(calls==1 and not env.fog_enabled and is_equal_approx(env.ambient_light_energy,Weather.CLEAR_ENERGY) and model.description.contains("Drought"),"drought/no rainfall")
	var idle:=model.apply_count
	for i in 120:model.service(provider,world,0,c,true,true,"balanced")
	ck(calls==1 and model.apply_count==idle and not is_instance_valid(model.effects.particles),"idle no query, no state writes, no particles")
	provided=sample_weather(world,1,c,7);model.service(provider,world,1,c,true,true,"balanced")
	ck(calls==2 and env.fog_enabled and env.fog_density>0 and light.light_energy<Weather.CLEAR_DIRECT and is_instance_valid(model.effects.particles),"actual presentation fixture rainfall uses fog and light")
	var rain:=model.effects.particles
	ck(rain.visible and rain.multimesh.visible_instance_count>0 and rain.multimesh.visible_instance_count<=210 and rain.multimesh.instance_count==420,"bounded 210 balanced rain")
	model.service(provider,world,1,c,true,true,"high")
	ck(calls==2 and rain.multimesh.visible_instance_count<=420 and rain.visible,"quality changes no query")
	cam.size=8;model.service(provider,world,1,c,true,true,"high")
	ck(is_equal_approx(rain.scale.z,8.0/60.0) and rain.scale.y*40.0>=cam.size,"actual close via screen relative scaled volume")
	cam.size=900;model.service(provider,world,1,c,true,true,"high")
	ck(not rain.visible and rain.multimesh.visible_instance_count==0 and env.fog_enabled,"distant map keeps optical shading but no particles")
	cam.size=80;model.service(provider,world,1,c,false,true,"high")
	ck(calls==2 and not rain.visible and env.fog_enabled and model.description.contains("Displayed completed day only"),"pending state retains exact displayed-day shading but hides particles")
	model.service(provider,world,1,c,true,false,"high")
	ck(calls==2 and not rain.visible and not env.fog_enabled,"map hidden no query and no particles or fog")
	model.service(provider,world,1,c,true,true,"low")
	ck(calls==2 and not rain.visible and not env.fog_enabled and light.light_energy<1.0,"low profile rain only lighting")
	provided=sample_weather(world,2,c,80,true,false,-50);model.service(provider,world,2,c,true,true,"high")
	ck(calls==3 and rain.visible and rain.multimesh.visible_instance_count==420 and not model.effects.particle_material.get_shader_parameter("snow") and model.description.contains("Storm") and model.description.contains("-5.0°C"),"storm uses cap; cold rainfall does not infer snow")
	var invalid=provided.duplicate(true);invalid.x=1;provided=invalid;model.service(provider,world,3,c,true,true,"high")
	ck(calls==4 and not rain.visible and not env.fog_enabled and model.receipt.is_empty() and model.description.contains("No weather is inferred"),"invalid/stale receipt fail closed")
	for i in 60:model.service(provider,world,3,c,true,true,"high")
	ck(calls==4,"unavailable not polled repeatedly")
	provided=sample_weather(world,3,c,6)
	for field in ["ok","schema","world_key","day","x","y","temperature_deci_c","rainfall_mm","wind_kmh","drought","storm","heat_exposure","cold_exposure"]:
		var bad:=provided.duplicate();bad.erase(field);ck(not Weather.valid_receipt(bad,world,3,c),"reject missing "+field)
	for bad in [sample_weather(world,3,c,6,false,true),sample_weather(world,3,c,0,true),sample_weather(world,3,c,81)]:
		ck(not Weather.valid_receipt(bad,world,3,c),"reject contradictory or out-of-range native receipt")
	var wrong_wind:=provided.duplicate();wrong_wind.wind_kmh=96;ck(not Weather.valid_receipt(wrong_wind,world,3,c),"reject unsupported wind bound")
	model.reset();ck(not rain.visible and model.query_key.is_empty() and model.receipt.is_empty() and light.light_energy==1.0,"reset clears scene, receipt and lighting")
	model.service(provider,world,3,c,true,true,"high");ck(calls==5 and rain.visible,"session reset requeries once")
	var stable_count:=calls
	model.service(provider,world,4,c,false,true,"high",3)
	ck(calls==stable_count and model.receipt.day==3 and model.description.contains("Displayed completed day only") and env.fog_enabled and not rain.visible,"stale displayed day retains exact old shade, never current weather")
	model.service(provider,world,4,Vector2i(1,0),false,true,"high",3)
	ck(calls==stable_count and not env.fog_enabled and not rain.visible and model.description.contains("waits"),"pending different chunk never reuses old weather")
	provided=sample_weather(world,3,c,0,false,true)
	model.service(provider,world,3,c,true,true,"high",3,"changed-source-digest")
	ck(calls==stable_count+1 and model.receipt.drought and not rain.visible and not env.fog_enabled,"same-day changed geographic source requeries and clears old optical weather")
	stage.queue_free();await process_frame
	print("NATIVE_WEATHER_PRESENTATION_FIXTURES checks=",checks," failures=",failures," (presentation-only fabricated QA samples)");quit(0 if failures==0 else 1)
