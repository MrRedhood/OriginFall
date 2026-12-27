extends SceneTree
const Ecology=preload("res://plant_ecology.gd")
var failed:=0
func check(v:bool,msg:String)->void:
	if not v:failed+=1;push_error(msg)
func _initialize()->void:
	call_deferred("run")
func step(e:RefCounted,tick:int,budget:int)->void:
	var guard:=0
	while not e.advance_budget(tick,budget).complete:
		guard+=1
		if guard>100000:check(false,"budget never completes");return
func run()->void:
	var e=Ecology.new(42)
	check(e.profiles.size()==293,"All primary forms")
	var a="PLANT:42:1:1";var b="PLANT:42:1:2";var c="PLANT:42:1:3"
	var h={"temperature_c":20.0,"humidity":0.5,"water":"none","natural_regeneration":false}
	check(e.register_initial(a,"PLT-000001",h),"wild apple")
	check(e.register_initial(b,"PLT-000155",h),"pine")
	check(e.register_initial(c,"PLT-000008",h),"strawberry")
	check(not e.register_initial("PLANT:999:1:1","PLT-000001",h),"foreign seed")
	check(not e.register_initial("PLANT:42:1:4","PLT-000001",h,true),"no free planted seed")
	var start:int=e.view(a).edible
	check(start>0 and e.consume_forage(a,start+20,"fruit")==start,"finite forage")
	check(e.consume_forage(a,1)==0 and e.visual_stage(a)=="harvested","not duplicated")
	check(e.register_initial(a,"PLT-000001",h) and e.view(a).edible==0,"camera re-register cannot add food")
	check(e.consume_forage(b,100)==0,"unlisted plant not assumed edible")
	check(e.consume_forage(c,1,"aquatic")==0,"diet restricted")
	var mid=e.advance_budget(1,1)
	check(not mid.complete and mid.clock==0 and mid.work==1,"budget partial")
	check(e.consume_forage(c,1)==0,"no midtick transactions")
	var saved=JSON.parse_string(JSON.stringify(e.snapshot()))
	var loaded=Ecology.new(42)
	check(loaded.restore(saved),"mid-tick persistence")
	step(e,1,1);step(loaded,1,100)
	check(e.snapshot()==loaded.snapshot() and JSON.stringify(e.snapshot())==JSON.stringify(loaded.snapshot()),"budget-independent exact continuation")
	check(e.view(a).edible>0 and e.view(a).edible<start,"bounded growth")
	check(e.local_forage([a,a,c],999)>0 and e.view(a).edible==0 and e.view(c).edible==0,"unique local plant consumption")
	var received:int=e.fell(a)
	check(received>0 and e.fell(a)==0 and e.visual_stage(a)=="felled","finite wood and one cut")
	check(not e.seed_or_replant(a),"no immediate replant")
	var ready:int=e.view(a).ready_tick
	step(e,ready,3)
	check(e.seed_or_replant(a) and e.view(a).generation==1 and e.view(a).seeds==0 and e.visual_stage(a)=="removed","seed bank conserved")
	var germination:int=e.profiles["PLT-000001"].germination_days
	step(e,ready+germination-1,2)
	check(e.visual_scale(a)==0.0,"seed remains hidden before germination")
	step(e,ready+germination,2)
	check(e.visual_stage(a)=="seedling" and e.view(a).wood==0 and e.consume_forage(a,99)==0,"sapling cannot be felled/harvested")
	var first_scale:float=e.visual_scale(a)
	step(e,ready+365,7)
	check(e.visual_scale(a)>first_scale and e.visual_scale(a)<.25 and e.fell(a)==0,"one year still young apple, continuous size")
	step(e,ready+int(e.profiles["PLT-000001"].growth_ticks)-1,7)
	check(e.visual_scale(a)<1.0 and e.fell(a)==0,"cannot cut before eight suitable years")
	step(e,ready+int(e.profiles["PLT-000001"].growth_ticks),7)
	check(e.visual_stage(a)=="harvested" and e.view(a).wood>0 and e.visual_scale(a)==1.0,"time-driven growth")
	step(e,e.clock+1,7)
	check(e.visual_stage(a)=="mature" and e.view(a).edible>0,"gradual fruit biomass")
	var seeds_before:int=e.view(b).seeds
	check(e.plant_from_seed(b,"PLANT:42:1:4",h),"new plant consumes actual parent's seed")
	check(e.view(b).seeds==seeds_before-1 and e.view("PLANT:42:1:4").stage=="seed","seed transaction")
	check(not e.plant_from_seed(b,"PLANT:42:1:4",h),"no seed double spend on same identity")
	var bad=h.duplicate();bad.suitable=false
	check(e.update_habitat(a,bad),"climate update")
	step(e,e.clock+int(e.profiles["PLT-000001"].stress_limit_ticks),7)
	check(e.visual_stage(a)=="dead" and e.view(a).edible==0 and e.view(a).wood==0,"climate death")
	var before=e.snapshot()
	var forged=before.duplicate(true);forged.plants[a].edible=999
	check(not e.restore(forged) and e.snapshot()==before,"reject corrupt stock atomically")
	check(not Ecology.new(43).restore(before),"wrong world")
	var natural=Ecology.new(42);var auto_h=h.duplicate();auto_h.natural_regeneration=true
	check(natural.register_initial(a,"PLT-000001",auto_h),"natural patch")
	check(natural.fell(a)>0,"natural tree cut")
	var delay:int=natural.view(a).ready_tick
	step(natural,delay-1,1)
	check(natural.visual_stage(a)=="felled","not camera or instant regrowth")
	step(natural,delay,1)
	check(natural.view(a).stage=="seed" and natural.view(a).seeds==0 and natural.view(a).generation==1,"actual local automatic seed consumption")
	step(natural,delay+germination,1)
	check(natural.visual_stage(a)=="seedling","natural seedling after time")
	var pollinators=Ecology.new(42)
	var flower="PLANT:42:2:1"
	check(pollinators.register_initial(flower,"PLT-000059",h),"lavender checked flower")
	check(pollinators.register_initial(a,"PLT-000001",h),"dual stock apple")
	check(pollinators.register_initial(b,"PLT-000155",h),"non nectar pine")
	var nectar:int=pollinators.view(flower).nectar
	var food:int=pollinators.view(a).edible
	check(nectar>0 and pollinators.consume_forage(flower,999,"nectar")==nectar,"finite pollinator nectar stock")
	check(pollinators.consume_forage(flower,1,"nectar")==0 and pollinators.consume_forage(flower,1,"any_plant")==0,"no nectar duplication or generic food")
	check(pollinators.register_initial(flower,"PLT-000059",h) and pollinators.view(flower).nectar==0,"no camera refill nectar")
	check(pollinators.consume_forage(a,1,"nectar")==1 and pollinators.view(a).edible==food,"independent fruit and nectar accounting")
	check(pollinators.consume_forage(b,1,"nectar")==0,"pine not marked nectar")
	step(pollinators,1,1)
	check(pollinators.view(flower).nectar==1,"bounded nectar replenishment")
	var rest=h.duplicate();rest.bloom=false
	check(pollinators.update_habitat(flower,rest) and pollinators.consume_forage(flower,10,"nectar")==0,"no nectar outside bloom")
	check(pollinators.update_habitat(flower,h) and pollinators.consume_forage(flower,10,"nectar")==0,"bloom toggle cannot refill")
	step(pollinators,2,1)
	check(pollinators.view(flower).nectar==1,"time-driven bloom stock")
	var nectar_snapshot=JSON.parse_string(JSON.stringify(pollinators.snapshot()))
	var nectar_loaded=Ecology.new(42)
	check(nectar_loaded.restore(nectar_snapshot) and nectar_loaded.snapshot()==pollinators.snapshot(),"nectar exact save/load")
	var old=nectar_snapshot.duplicate(true)
	for id in old.plants:
		old.plants[id].erase("nectar")
		old.plants[id].home.erase("bloom")
		old.plants[id].habitat.erase("bloom")
	check(nectar_loaded.restore(old) and nectar_loaded.view(flower).nectar==0,"old saves do not gain free nectar")
	var forged_nectar=nectar_snapshot.duplicate(true);forged_nectar.plants[flower].nectar=999
	check(not nectar_loaded.restore(forged_nectar),"forged nectar rejected")
	var crops=Ecology.new(42)
	var wheat="PLANT:42:4:1";var seedling="PLANT:42:4:2"
	check(crops.register_initial(wheat,"PLT-000070",h),"wheat profile")
	check(crops.plant_from_seed(wheat,seedling,h),"wheat sown from recorded seed")
	check(crops.profiles["PLT-000070"].growth_ticks==105,"wheat representative duration days")
	step(crops,6,2);check(crops.visual_scale(seedling)==0.0,"wheat before germination")
	step(crops,7,2);var crop_first:float=crops.visual_scale(seedling)
	check(crops.life_stage(seedling)=="seedling" and crop_first>0.0,"wheat seedling")
	var winter=h.duplicate();winter.growth_active=false
	check(crops.update_habitat(seedling,winter),"dormant interval")
	step(crops,17,2);check(crops.visual_scale(seedling)==crop_first,"ten dormant days without growth")
	check(crops.update_habitat(seedling,h),"resume suitable growing days")
	step(crops,114,5);check(crops.visual_scale(seedling)<1.0 and crops.consume_forage(seedling,1)==0,"wheat still not mature after 104 suitable days")
	step(crops,115,5);check(crops.visual_scale(seedling)==1.0 and crops.consume_forage(seedling,99)>0,"wheat mature after 105 suitable days")
	step(crops,116,5);check(crops.consume_forage(seedling,99)==0,"annual harvest not automatically replenished")
	step(crops,157,10);check(crops.visual_stage(seedling)=="dead","annual aging lifecycle")
	var tree_test=Ecology.new(42)
	check(tree_test.register_initial(b,"PLT-000155",h) and tree_test.plant_from_seed(b,seedling,h),"Scots pine planted")
	step(tree_test,365,10);check(tree_test.visual_scale(seedling)<.1 and tree_test.fell(seedling)==0,"one year pine is still young")
	step(tree_test,10949,1000);check(tree_test.visual_scale(seedling)<1 and tree_test.fell(seedling)==0,"pine not ready until thirty suitable years")
	step(tree_test,10950,1000);check(tree_test.visual_scale(seedling)==1.0 and tree_test.fell(seedling)>0,"pine mature after thirty years")
	var obsolete=tree_test.snapshot();obsolete.schema=1;obsolete.erase("time_unit")
	check(not tree_test.restore(obsolete),"old compressed clock explicitly rejected")
	var empty=Ecology.new(42);var r=empty.advance_budget(1000,3)
	check(r.work==3 and r.clock==3 and not r.complete,"empty tick bounded")
	print("PLANT_ECOLOGY_QA: 293 morphology profiles; daily growth wheat 105 days, apple 8 years, Scots pine 30 years; finite forage, nectar and seed/wood; no duplicate stock; climate death; exact budget/save continuation; explicit seeded regrowth; bounded empty world; forged stock rejected.")
	quit(1 if failed else 0)
