extends SceneTree
const World=preload("res://planet_world.gd")
const E=preload("res://game/scripts/animal_ecology.gd")
var tests:=0
var errors:=0
func ck(v:bool,m:String)->void:
	tests+=1
	if not v:errors+=1;push_error(m)
func _initialize()->void:
	var world=World.new()
	if not world.load_atlas():quit(1);return
	var e=E.new();ck(e.initialize(world,null,null,true),"Actual reference-world owner")
	var origin:Array=[]
	for i in range(world.environment.provinces.size()):
		if world.environment.provinces[i]!=4:continue
		var p:Array=world.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		var candidates:Array=e.native_candidates(p[0],p[1])
		if "FAU-000003" in candidates and "FAU-000015" in candidates:origin=p;break
	if origin.is_empty():quit(1);return
	var a_id:String=e.create_test_actor("FAU-000003",origin[0],origin[1],"male")
	var b_id:String=e.create_test_actor("FAU-000015",origin[0],origin[1],"female")
	var a:Dictionary=e.entities[a_id];var b:Dictionary=e.entities[b_id]
	var pr:Dictionary=e.profiles[a.species_id]
	e._kill(b,"fixture")
	b.carcass_remaining=1;b.carcass_consumed=b.carcass_created-1;a.hunger=800
	ck(e._feed(a,pr,[{"id":b_id,"distance":0.5}]),"Actual last remaining carcass unit consumed")
	ck(b.carcass_remaining==0 and b.carcass_consumed==b.carcass_created,"Carcass conservation")
	ck(a.hunger<800 and a.hunger>640,"A tiny final unit cannot grant a full meal")
	var stock:Array=e.admit_managed("fixture-herd","PAN-000026",origin[0],origin[1],1,1)
	ck(stock.size()==1,"Actual managed fixture")
	var cow:Dictionary=e.entities[stock[0]];cow.hunger=800
	ck(e._feed(cow,e.profiles[cow.species_id],[]) and e.managed_feed[cow.owner]==0,"Actual finite managed ration")
	ck(cow.hunger>680 and cow.hunger<800,"Managed partial meal proportional")
	var herd:Array=e.admit_managed("fixture-local-ration","PAN-000026",origin[0],origin[1],1,100)
	ck(herd.size()==1,"Existing managed admission")
	var wanderer:Dictionary=e.entities[herd[0]]
	var wp:Dictionary=e.profiles[wanderer.species_id]
	# Real detailed movement from actual admitted home; no stock injection.
	for i in 30:
		if world.distance_m(wanderer.lat,wanderer.lon,wanderer.home_lat,wanderer.home_lon)>8.0:break
		e._move(wanderer,wp,0.0,false,"walk")
	var away:float=world.distance_m(wanderer.lat,wanderer.lon,wanderer.home_lat,wanderer.home_lon)
	ck(away>6.0,"Actual animal travelled away from ration anchor")
	wanderer.hunger=800
	ck(e._feed(wanderer,wp,[]) and e.managed_feed[wanderer.owner]==100 and wanderer.action=="walk" and wanderer.hunger==800,"Remote ration cannot feed; actual return movement")
	for i in 80:
		if e.managed_feed[wanderer.owner]<100:break
		e._feed(wanderer,wp,[])
	ck(e.managed_feed[wanderer.owner]<100 and world.distance_m(wanderer.lat,wanderer.lon,wanderer.home_lat,wanderer.home_lon)<=6.0,"Return reaches finite ration before eating")
	var saved=e.snapshot();var restored=E.new()
	ck(restored.initialize(world,null,null,true) and restored.restore(saved) and restored.state_hash()==e.state_hash(),"Managed home/stock save replay exact")
	var carcass:Dictionary=b.duplicate(true);carcass.carcass_remaining=20;carcass.owner="other-herd"
	ck(not e._carcass_access(a,pr,carcass,e.profiles[carcass.species_id]),"Wild animal cannot consume another owned carcass")
	var smooth:={"travel_cost":1.0,"climate":{"storm":false}}
	var rough:={"travel_cost":2.0,"climate":{"storm":true}}
	var calm:Dictionary=a.duplicate(true);calm.health=1000;calm.fatigue=0;calm.life_stage="adult"
	ck(e._mobility(calm,pr,smooth)>e._mobility(calm,pr,rough),"Terrain/weather cost matters")
	calm.life_stage="juvenile";calm.fatigue=500
	ck(e._mobility(calm,pr,smooth)<0.65,"Young fatigued animal moves slower")
	var camel=e.profiles["FAU-000020"]
	var ordinary=e.profiles["FAU-000015"]
	ck(e._metabolic_rates(calm,camel).y<e._metabolic_rates(calm,ordinary).y,"Shared dry-adapted juvenile water-rate contract")
	var patch={"plankton":0,"plankton_capacity":1000,"plankton_initial":1000,"plankton_consumed":1000,"plankton_regenerated":0,"last_regen_tick":0}
	e.tick=16;e._refill_patch(patch);ck(patch.plankton==0,"No instant plankton refill")
	e.tick=E.DAY_TICKS;e._refill_patch(patch);ck(patch.plankton==80,"Actual day-based bounded regeneration")
	e._refill_patch(patch);ck(patch.plankton==80,"No same-day repeat regeneration")
	e.fast_day=2;e._refill_patch(patch);ck(patch.plankton==160 and patch.plankton_initial+patch.plankton_regenerated-patch.plankton_consumed==patch.plankton,"Accelerated day conservation")
	print("ANIMAL SURVIVAL QA ",tests," checks failures=",errors," partial carcass hunger=",a.hunger," partial managed hunger=",cow.hunger," daily plankton=",patch.plankton)
	quit(1 if errors else 0)
