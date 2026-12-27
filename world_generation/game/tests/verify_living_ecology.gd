extends SceneTree
const World=preload("res://planet_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
var errors:=0
func ck(b:bool,m:String)->void:
	if not b:errors+=1;push_error(m)
func _initialize()->void:
	var w:=World.new()
	if not w.load_atlas():quit(1);return
	var p:=Plants.new(w.world_seed)
	var e:=Ecology.new()
	ck(e.initialize(w,p,null,true),"integrated registry")
	# Find real habitat-qualified savanna grass with a verified finite graze stock.
	var candidate:Dictionary={}
	var candidate_position:Array[float]=[]
	for i in range(w.environment.provinces.size()):
		if w.environment.provinces[i]!=4:continue
		var pos:=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		if "FAU-000015" not in e.native_candidates(pos[0],pos[1]):continue
		var view=w.render_snapshot();view.set_anchor(pos[0],pos[1])
		for x in view.natural_instances(Vector2i.ZERO,180):
			if str(x.id).begins_with("PLANT:") and p.profiles.has(x.asset) and "graze" in p.profiles[x.asset].diets:
				candidate=x;candidate_position=[x.lat,x.lon];break
		if not candidate.is_empty():break
	ck(not candidate.is_empty(),"actual generated pasture grass")
	if candidate.is_empty():quit(1);return
	ck(e.register_plant(candidate),"real plant stock registered")
	var id:=e.create_test_actor("FAU-000015",candidate_position[0],candidate_position[1],"female")
	ck(not id.is_empty(),"actual grazer created")
	e.active[e.entities[id].tile]=true;e.entities[id].hunger=850;e.entities[id].thirst=0;e.entities[id].fatigue=0
	var before:int=p.view(candidate.id).edible
	e.advance_to(1,200)
	var after:int=p.view(candidate.id).edible
	ck(after<before and e.entities[id].action=="eat","herbivore eats actual finite grass, no extra patch food")
	ck(e.register_plant(candidate) and p.view(candidate.id).edible==after,"revisit does not refill grass")
	print("GRAZING ",candidate.asset," before=",before," after=",after," actor=",e.entities[id].action)
	# Exercise a genuine deterministic lifecycle proposal then root birth transaction.
	var sire_at:Array=w.geodesic(candidate_position[0],candidate_position[1],1.5,0)
	var sire:=e.create_test_actor("PAN-000026",sire_at[0],sire_at[1],"male")
	var dam:=e.create_test_actor("PAN-000026",candidate_position[0],candidate_position[1],"female")
	ck(not sire.is_empty() and not dam.is_empty(),"livestock pair fixture")
	# Synthetic test scenario: controlled daily evaluation with adequate nutrition
	# and hydration; production advances through the fixed clock instead.
	for id2 in [sire,dam]:
		e.entities[id2].owner="test-herd";e.entities[id2].hunger=0;e.entities[id2].thirst=0;e.entities[id2].fatigue=0;e.entities[id2].health=1000
	var dur:int=0
	for day in range(1,2001):
		e.entities[dam].hunger=0;e.entities[dam].thirst=0;e.entities[dam].health=1000
		e.entities[sire].hunger=0;e.entities[sire].thirst=0;e.entities[sire].health=1000
		e._lifecycle_update(e.entities[sire],e.profiles[e.entities[sire].species_id],day)
		e._lifecycle_update(e.entities[dam],e.profiles[e.entities[dam].species_id],day)
		if e.event_counts.births>0:dur=day;break
	ck(e.event_counts.births>0 and e.birth_events.size()==1 and dur>=283,"accepted actual animal birth after realistic game days")
	print("BIRTH DAY=",dur," biological offspring=",e.event_counts.births," unique birth events=",e.birth_events.size())
	if dur>0:
		var child:Dictionary={}
		for k in e.entities:
			if e.entities[k].mother_id==dam:child=e.entities[k];break
		ck(not child.is_empty() and child.life_stage=="juvenile" and child.father_id==sire,"birth identity and juvenile state")
		ck(child.model_id=="JUV-PAN-000026","actual dedicated calf asset")
		var size_before:=e.entities.size();e._lifecycle_update(e.entities[dam],e.profiles[e.entities[dam].species_id],dur)
		ck(e.entities.size()==size_before,"same birth day cannot duplicate")
	# Full ecology snapshot: same-world plants and animal state restore atomically.
	var saved=e.snapshot()
	var p2:=Plants.new(w.world_seed);var e2:=Ecology.new();e2.initialize(w,p2,null,true)
	ck(e2.restore(saved) and e2.state_hash()==e.state_hash(),"whole living-world snapshot")
	ck(p2.view(candidate.id).edible==after,"forage preserved under restore")
	print("LIVING ECOLOGY FAILURES=",errors)
	quit(1 if errors else 0)
