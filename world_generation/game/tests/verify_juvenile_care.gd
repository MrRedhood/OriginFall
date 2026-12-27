extends SceneTree
const World=preload("res://planet_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Presenter=preload("res://game/scripts/animal_animation_presenter.gd")
var failures:=0
var tests:=0
func ck(v:bool,m:String)->void:
	tests+=1
	if not v:failures+=1;push_error(m)
	else:print("PASS ",m)

func _initialize()->void:
	call_deferred("_run")

func _run()->void:
	var w:=World.new()
	if not w.load_atlas():quit(1);return
	var e:=Ecology.new()
	ck(e.initialize(w,null,null,true),"actual configured ecology")
	ck(e.care_models.size()==12,"only dedicated 12 mother-linked real-mammal variants")
	var pr:Dictionary=e.profiles["FAU-000023"]
	var origin:Array[float]=[]
	for i in range(w.environment.provinces.size()):
		var p:=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		if e.native_candidates(p[0],p[1]).has(pr.id):origin=p;break
	ck(not origin.is_empty(),"real goat habitat")
	if origin.is_empty():quit(1);return
	var mid:=e.create_test_actor(pr.id,origin[0],origin[1],"female")
	var fid:=e.create_test_actor(pr.id,origin[0],origin[1],"male")
	ck(not mid.is_empty() and not fid.is_empty(),"actual synthetic parent fixture")
	if mid.is_empty() or fid.is_empty():quit(1);return
	var m:Dictionary=e.entities[mid];var f:Dictionary=e.entities[fid]
	var day:=0;var children:Array[String]=[]
	# Synthetic test fixtures satisfy physiology; actual deterministic lifecycle
	# proposes the litter, and actual ecology atomically records the birth.
	for d in range(1,1000):
		day=d;m.hunger=20;m.thirst=20;m.health=1000;m.fatigue=0
		f.hunger=20;f.thirst=20;f.health=1000;f.fatigue=0
		var parent_out:Dictionary=e.lifecycle.daily_update(e._life_input(f),pr,d)
		e._apply_life(f,parent_out.actor)
		var r:Dictionary=e.lifecycle.daily_update(e._life_input(m),pr,d,e._life_input(f))
		e._apply_life(m,r.actor)
		if not r.birth_proposals.is_empty():
			e.tick=d*Ecology.DAY_TICKS
			ck(e._commit_birth(m,pr,r.birth_proposals[0],d),"actual lifecycle proposal and committed birth")
			for id in e.entities:
				if id.begins_with("B:"):children.append(id)
			break
	ck(not children.is_empty(),"actual child born with birth receipt")
	if children.is_empty():quit(1);return
	var a:Dictionary=e.entities[children[0]]
	ck(a.model_id=="JUV-FAU-000023" and e._care_parent_id(a,e.birth_events)==mid and e._care_mother(a).id==mid,"verified exact juvenile art and mother lineage")
	m.hunger=100;m.thirst=100;m.fatigue=0;m.action="idle";m.health=1000
	a.hunger=400;a.thirst=450;a.fatigue=0;a.health=950;a.action="idle"
	var epoch:=day*4
	e.active[a.tile]=true
	e.tick=day*Ecology.DAY_TICKS+1
	var before_food:int=a.hunger+m.hunger;var before_water:int=a.thirst+m.thirst
	e._update_actor(a)
	ck(a.action=="nurse" and a.goal_id==mid and a.hunger==355 and a.thirst==414,"actual detailed actor update selects nursing and relieves child")
	ck(a.hunger+m.hunger>=before_food and a.thirst+m.thirst>=before_water and m.hunger==154 and m.thirst==144,"existing parent reserve charged with overhead")
	ck(e.care_totals.food_relief==45 and e.care_totals.water_relief==36 and e.care_totals.food_cost==54 and e.care_totals.water_cost==44,"exact aggregate receipt")
	var old:=e.care_totals.duplicate()
	ck(not e._try_nurse(a,pr,day,epoch,false) and e.care_totals==old,"same epoch idempotence")
	ck(e._try_nurse(a,pr,day,epoch+1,false),"second bounded daily nursing opportunity")
	ck(not e._try_nurse(a,pr,day,epoch+2,false) and a.care.received_food==90 and a.care.received_water==72,"exact child daily cap")
	if children.size()>1:
		var sibling:Dictionary=e.entities[children[1]]
		sibling.hunger=500;sibling.thirst=500;sibling.health=950;sibling.action="idle"
		ck(e._try_nurse(sibling,pr,day,epoch+2,false),"second actual sibling uses only parent remaining cap")
		ck(m.care.given_food_cost<=144 and m.care.given_water_cost<=108,"shared per-mother cap")
	# Mother reserve gate, missing/forged lineage, age, separation.
	var tomorrow:=day+1
	m.hunger=565;m.thirst=580
	ck(not e._try_nurse(a,pr,tomorrow,tomorrow*4,false),"parent own reserve protected")
	m.hunger=100;m.thirst=100
	var real_mother:String=a.mother_id;a.mother_id=fid
	ck(not e._try_nurse(a,pr,tomorrow,tomorrow*4,false),"forged maternity never transfers resources")
	a.mother_id=real_mother
	var saved_age:int=a.age_days;a.age_days=90
	ck(not e._try_nurse(a,pr,tomorrow,tomorrow*4,false),"weaning-window exclusion")
	a.age_days=saved_age
	var saved_lat:float=a.lat;var saved_lon:float=a.lon
	var far:Array=w.geodesic(m.lat,m.lon,100,0)
	a.lat=far[0];a.lon=far[1]
	ck(not e._try_nurse(a,pr,tomorrow,tomorrow*4,false),"distant mother cannot transfer reserve")
	a.lat=saved_lat;a.lon=saved_lon
	# Real bounded play: choose a deterministic opportunity without changing
	# runtime random rules; verify charged energy and repeat protection.
	a.hunger=100;a.thirst=100;a.fatigue=0;a.health=950;a.action="idle"
	var play_day:=tomorrow
	while posmod(e._hash("%s:juvenile_play:%d"%[a.id,play_day*4]),100)>9:play_day+=1
	e.tick=play_day*Ecology.DAY_TICKS+1
	ck(e._try_juvenile_play(a,pr,play_day,play_day*4) and a.action=="play" and a.fatigue==22 and a.hunger==103 and a.thirst==102,"actual play opportunity costs energy and water")
	ck(not e._try_juvenile_play(a,pr,play_day,play_day*4) and e.care_totals.play_events==1,"play event once per day")
	var original_hash:=e.state_hash()
	var restored:=Ecology.new();restored.initialize(w,null,null,true)
	ck(restored.restore(e.snapshot()) and restored.state_hash()==original_hash,"actual care counters save/restore")
	var saved:=e.snapshot()
	var forged:=saved.duplicate(true);forged.entities[a.id].care.received_food=91
	ck(not restored.restore(forged) and restored.state_hash()==original_hash,"malformed child cap rejected atomically")
	forged=saved.duplicate(true);forged.care_totals.food_cost=0
	ck(not restored.restore(forged) and restored.state_hash()==original_hash,"forged global reserve receipt rejected atomically")
	var file:="user://juvenile_care_test.json"
	ck(e.save(file)==OK and restored.load_save(file) and restored.state_hash()==original_hash,"actual disk save/load care exact")
	# Bounded aggregate day entry point, exact replay across varied budgets.
	var coarse_a:=Ecology.new();coarse_a.initialize(w,null,null,true)
	var coarse_b:=Ecology.new();coarse_b.initialize(w,null,null,true)
	var coarse_state:=saved.duplicate(true)
	coarse_state.entities[a.id].hunger=420;coarse_state.entities[a.id].thirst=420;coarse_state.entities[a.id].fatigue=0;coarse_state.entities[a.id].health=950;coarse_state.entities[a.id].action="idle"
	coarse_state.entities[mid].hunger=100;coarse_state.entities[mid].thirst=100;coarse_state.entities[mid].fatigue=0;coarse_state.entities[mid].health=950;coarse_state.entities[mid].action="idle"
	for co in [coarse_a,coarse_b]:ck(co.restore(coarse_state),"coarse replay setup")
	var target_day:=play_day+1
	for step in range(100):
		if coarse_a.tick/Ecology.DAY_TICKS>=target_day:break
		coarse_a.advance_days(target_day,1)
	for step in range(100):
		if coarse_b.tick/Ecology.DAY_TICKS>=target_day:break
		coarse_b.advance_days(target_day,200)
	ck(coarse_a.tick/Ecology.DAY_TICKS==target_day and coarse_a.state_hash()==coarse_b.state_hash(),"actual daily aggregate nursing deterministic across budgets")
	ck(coarse_a.care_totals.nursing_events>e.care_totals.nursing_events,"actual daily aggregate entry point performs finite parental care")
	# Mark genuine mother dead, fully consume its existing carcass and use actual
	# archive operation. Persist prior lineage and never resume care.
	var archived:=Ecology.new();archived.initialize(w,null,null,true)
	ck(archived.restore(saved),"archive care setup")
	var am:Dictionary=archived.entities[mid];archived._kill(am,"fixture terminal parent")
	am.carcass_consumed=am.carcass_created;am.carcass_remaining=0
	archived.active.clear()
	for i in range(20):archived.compact_inactive(100)
	ck(not archived.entities.has(mid) and archived.archive.actors.has(mid),"actual terminal mother packed into archive")
	var archived_copy:=Ecology.new();archived_copy.initialize(w,null,null,true)
	ck(archived_copy.restore(archived.snapshot()) and archived_copy.state_hash()==archived.state_hash(),"archived mother lineage and care receipts retained")
	ck(archived_copy._care_mother(archived_copy.entities[a.id]).is_empty(),"archived deceased mother cannot nurse")
	# Actual native clip resolution and motion on every verified age model.
	var p:=Presenter.new();root.add_child(p)
	p.max_near=1;p.max_entities=2;p.pack_cache_limit=1
	for model_id in e.care_models.values():
		var adult:String=String(model_id).trim_prefix("JUV-")
		var snap={"id":"QA_"+adult,"species_id":model_id,"taxon_model_id":adult,"life_stage":"juvenile","juvenile_visual_available":true,"juvenile_render_mode":"verified_juvenile","visual_detail":"near"}
		for action in ["nurse","play"]:
			var ok:bool=p.show_entity(snap,Vector3.ZERO,0.0,action)
			ck(ok,model_id+" actual "+action+" loaded "+p.get_last_error())
			if not ok:continue
			var visual:Dictionary=p.get_entity_visual_state(snap.id)
			var expected:="nurse" if action=="nurse" else "juvenile_play"
			ck(visual.source=="native" and visual.clip==expected and visual.resolved==action and visual.dedicated_juvenile_model,model_id+" exact native "+expected+" binding")
			var record:Dictionary=p._entities[snap.id]
			var player:AnimationPlayer=record.animation
			var skeleton:Skeleton3D=record.skeleton
			player.seek(0.0,true)
			var initial:Array=[]
			for bi in range(skeleton.get_bone_count()):initial.append(skeleton.get_bone_pose(bi))
			player.seek(player.get_animation(expected).length*.37,true)
			var changed:=false
			for bi in range(skeleton.get_bone_count()):
				if not initial[bi].is_equal_approx(skeleton.get_bone_pose(bi)):changed=true;break
			ck(changed,model_id+" actual evaluated bone motion "+expected)
		p.remove_entity(snap.id)
	p.queue_free()
	print("JUVENILE_CARE tests=",tests," failures=",failures," births=",children.size()," totals=",e.care_totals)
	quit(1 if failures else 0)
