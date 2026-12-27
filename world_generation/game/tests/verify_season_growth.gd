extends SceneTree
const World=preload("res://planet_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
var failures:=0
func ck(v:bool,msg:String)->void:
	if not v:failures+=1;push_error(msg)
func _initialize()->void:call_deferred("run")
func run()->void:
	var w=World.new();print("SEASON_QA atlas")
	if not w.load_atlas():quit(1);return
	var p=Plants.new(w.world_seed);var e=Ecology.new();e.initialize(w,p,null,true)
	# Actual verified reference southern temperate oak latitude. Geography and
	# original natural asset remains unchanged.
	var lat:=-0.66111840295553;var lon:=-2.22110600508106
	var summer:Dictionary=w.sample(lat,lon,0);var winter:Dictionary=w.sample(lat,lon,180)
	print("Actual southern climate day0 ",summer.temp," day180 ",winter.temp," annual ",summer.climate.annual_temperature_c,"/",winter.climate.annual_temperature_c," slots ",summer.climate.season_slot,"/",winter.climate.season_slot)
	ck(summer.temp>winter.temp+10 and is_equal_approx(float(summer.climate.annual_temperature_c),float(winter.climate.annual_temperature_c)),"Season temperature changes in actual full sample; annual stable")
	var summer_oak=e.plant_habitat_for_weather("PLT-000026",summer)
	var winter_oak=e.plant_habitat_for_weather("PLT-000026",winter)
	ck(summer_oak.growth_active and not winter_oak.growth_active and winter_oak.dormant_survival,"Actual temperate oak summer activity and winter dormancy")
	ck(not e.plant_habitat_for_weather("PLT-000001",winter).bloom and not e.plant_habitat_for_weather("PLT-000001",summer).bloom,"Actual orchard bloom not year-round")
	var spring_found:=false;var crop_contrast:=false
	for day in range(365):
		var weather:Dictionary=w.sample(lat,lon,day)
		if weather.climate.season_slot==0 and e.plant_habitat_for_weather("PLT-000001",weather).bloom:spring_found=true
		if e.plant_habitat_for_weather("PLT-000070",weather).growth_active and not e.plant_habitat_for_weather("PLT-000078",weather).growth_active:crop_contrast=true
	ck(spring_found,"Actual suitable spring bloom exists")
	ck(crop_contrast,"Actual cool-season wheat grows on days warm-season maize cannot")
	# Explicit synthetic crop/pine fixtures at actual site, not canonical world
	# population. Assert actual weather gating then climate stress override.
	var grain_parent="PLANT:20261227:test:wheatparent";var grain="PLANT:20261227:test:wheat"
	var oak_parent="PLANT:20261227:test:oakparent";var sapling="PLANT:20261227:test:oak"
	var mild={"temperature_c":20.0,"humidity":.5,"water":"none"}
	ck(p.register_initial(grain_parent,"PLT-000070",mild) and p.plant_from_seed(grain_parent,grain,mild),"Wheat seed fixture")
	ck(p.register_initial(oak_parent,"PLT-000026",mild) and p.plant_from_seed(oak_parent,sapling,mild),"Oak seed fixture")
	# This actually sampled winter is below the active threshold.
	var initial_age:int=p.view(sapling).age
	for day in range(1,11):
		p.update_habitat(sapling,winter_oak)
		p.update_habitat(grain,e.plant_habitat_for_weather("PLT-000070",winter))
		while not p.advance_budget(day,2).complete:pass
	ck(p.view(sapling).growth==0 and p.view(sapling).age==initial_age+10 and p.view(sapling).stress==0,"Ten dormant days age but no growth or inappropriate cold injury")
	ck(p.view(grain).growth==0,"Wheat stays seed in actual sub-freezing inactive conditions")
	for day in range(11,41):
		p.update_habitat(sapling,summer_oak)
		while not p.advance_budget(day,2).complete:pass
	ck(p.view(sapling).growth==30 and p.life_stage(sapling)=="seedling","Thirty actual suitable summer samples advance only thirty development days")
	# Synthetic extreme relative-to-home weather, within canonical hardy pine
	# winter envelope; no generic immunity for warm crops.
	var frost={"temp":-25.0,"moisture":.5,"soil_moisture":.5,"water":"none","climate":{"temperature_c":-25.0,"freeze":true,"season_slot":3,"daylight_hours":8.0}}
	var pine_winter=e.plant_habitat_for_weather("PLT-000155",frost)
	var corn_winter=e.plant_habitat_for_weather("PLT-000078",frost)
	ck(not pine_winter.growth_active and pine_winter.dormant_survival and not corn_winter.suitable and not corn_winter.dormant_survival,"Hardy named pine dormancy not generic warm crop tolerance")
	var pine_parent="PLANT:20261227:test:pineparent";var pine="PLANT:20261227:test:pine"
	ck(p.register_initial(pine_parent,"PLT-000155",mild) and p.plant_from_seed(pine_parent,pine,mild),"Hardy pine planted fixture")
	for day in range(41,46):
		p.update_habitat(pine,pine_winter)
		while not p.advance_budget(day,2).complete:pass
	ck(p.view(pine).stress==0 and p.view(pine).growth==0,"Hardy winter tolerance pauses growth without erroneous cold stress")
	var old_oak="PLANT:20261227:test:regen"
	ck(p.register_initial(old_oak,"PLT-000026",mild) and p.fell(old_oak)>0,"Seed bank dormant fixture")
	var ready_day:int=p.view(old_oak).ready_tick
	p.update_habitat(old_oak,winter_oak)
	while not p.advance_budget(ready_day+5,1000).complete:pass
	ck(p.view(old_oak).stage=="felled" and p.view(old_oak).seeds==1,"Natural regeneration does not consume seed in inactive season")
	p.update_habitat(old_oak,summer_oak)
	while not p.advance_budget(ready_day+6,1000).complete:pass
	ck(p.view(old_oak).stage=="seed" and p.view(old_oak).seeds==0,"Suitable active season spends real seed exactly once")
	var snap=p.snapshot();var loaded=Plants.new(w.world_seed)
	ck(loaded.restore(JSON.parse_string(JSON.stringify(snap,"",true,true))) and loaded.snapshot()==snap,"Season state persists exactly")
	print("SEASON_QA actual full-call climate, hemisphere, dormancy, bloom, cool/warm crop, active age distinction, exact state restore; failures=",failures)
	quit(1 if failures else 0)
