extends SceneTree
const World=preload("res://planet_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
var errors:=0
func ck(b:bool,m:String)->void:
	if not b:errors+=1;push_error(m)
func _initialize()->void:
	var w:=World.new()
	if not w.load_atlas():quit(1);return
	var e:=Ecology.new();ck(e.initialize(w),"all 156 species registry")
	var picked:=false
	var origin:Array[float]=[]
	for i in range(w.environment.provinces.size()):
		if w.environment.provinces[i]!=4:continue
		var p:=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		var pool:=e.native_candidates(p[0],p[1])
		if pool.has("FAU-000003") and pool.has("FAU-000015"):
			origin=p;picked=true;break
	ck(picked,"savanna eligible lion/zebra")
	if not picked:quit(1);return
	ck(e.activate_region(origin[0],origin[1])>0,"actual seeded patches")
	var initial:=e.entities.size()
	ck(initial>0,"native actors materialized")
	var baseline:=e.state_hash();e.activate_region(origin[0],origin[1])
	ck(e.entities.size()==initial and e.state_hash()==baseline,"revisit no duplicate births")
	for id in e.entities:
		var a:Dictionary=e.entities[id]
		ck(e.profiles[a.species_id].management!="managed","no spontaneously stocked livestock")
	# Deterministic fixed work budget replay.
	var f:=Ecology.new();f.initialize(w);ck(f.restore(e.snapshot()),"state restore")
	while e.tick<12:e.advance_to(12,500)
	while f.tick<12:f.advance_to(12,3)
	ck(e.state_hash()==f.state_hash(),"budget invariance")
	var t:=Ecology.new();t.initialize(w,null,null,true)
	var a_id:=t.create_test_actor("FAU-000003",origin[0],origin[1],"male")
	var at:Array=w.geodesic(origin[0],origin[1],1.0,0.0)
	var b_id:=t.create_test_actor("FAU-000015",at[0],at[1],"female")
	ck(not a_id.is_empty() and not b_id.is_empty(),"predator/prey fixture")
	t.entities[a_id].hunger=1000;t.entities[a_id].thirst=0;t.entities[a_id].fatigue=0;t.entities[b_id].health=100
	t.active[t.entities[a_id].tile]=true
	for i in range(1,8):
		t.advance_to(i,1000)
		print("FIXTURE TICK ",i," predator=",t.entities[a_id].action," prey=",t.entities[b_id].health," carcass=",t.entities[b_id].carcass_remaining," feeding=",t.event_counts.feeding)
	ck(t.event_counts.attacks>0,"actual predator attack")
	ck(t.event_counts.deaths==1 and t.event_counts.feeding>0,"actual carcass consumed")
	var carcass:Dictionary=t.entities[b_id]
	ck(carcass.carcass_created==carcass.carcass_remaining+carcass.carcass_consumed,"carcass conservation")
	var stock=t.admit_managed("farm-A","PAN-000026",origin[0],origin[1],2,80)
	ck(stock.size()==2 and t.admit_managed("farm-A","PAN-000026",origin[0],origin[1],2,80).is_empty(),"managed admission receipt idempotent")
	var save_file="user://animal_ecology_test.json"
	t.advance_to(10,2);ck(t.save(save_file)==OK,"atomic save")
	var restored:=Ecology.new();restored.initialize(w,null,null,true)
	ck(restored.load_save(save_file) and restored.state_hash()==t.state_hash(),"midtick save/restore")
	while t.tick<10:t.advance_to(10,500)
	while restored.tick<10:restored.advance_to(10,2)
	ck(t.state_hash()==restored.state_hash(),"postsave replay")
	print("ANIMAL ECOLOGY initial=",initial," events=",t.event_counts," hash=",t.state_hash()," FAILURES=",errors)
	quit(1 if errors else 0)
