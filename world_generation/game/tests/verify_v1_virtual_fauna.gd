extends SceneTree
const World=preload("res://game/scripts/virtual_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
var checks:=0
var failures:=0
func ck(condition:bool,label:String)->void:
	checks+=1
	if not condition:failures+=1;push_error("V1_VIRTUAL_FAUNA: "+label)
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	var w:=World.new()
	ck(w.configure_virtual(42981),"actual virtual map seed configured")
	var ecology:=Ecology.new()
	ck(ecology.initialize(w),"actual world ecology accepted core policy")
	var policy:=ecology.v1_fauna_policy()
	ck(policy.restricted and policy.model_ids.size()==34 and policy.spawn_ids.size()==20,"exact policy and lifecycle closure")
	var habitat_counts:Dictionary={}
	var nonempty:=0
	var land:Array[float]=[]
	var shore:Array[float]=[]
	# Evaluate actual seeded 1,000km map sites, independently compute the
	# expected intersection of habitat eligibility and core roster (not a
	# fabricated testing biome). Empty habitat remains empty.
	for zi in range(10):
		for xi in range(10):
			var geo:=w.from_global_meters((xi+.5)*100000.0,(zi+.5)*100000.0)
			var sample:=w.sample(geo[0],geo[1],180)
			var field:=w.field(w.cell(geo[0],geo[1]))
			var expected:Array[String]=[]
			for x in w.habitat.eligible(sample,field):
				var id:="FAU-%06d"%int(x)
				if policy.spawn_ids.has(id) and ecology.profiles.has(id) and ecology._domain_ok(ecology.profiles[id],sample,true):expected.append(id)
			expected.sort()
			var actual:=ecology.native_candidates(geo[0],geo[1])
			ck(actual==expected,"existing habitat intersection at "+str(geo))
			var k:String=str(sample.water)
			if not habitat_counts.has(k):habitat_counts[k]={"sites":0,"populated_candidate_sites":0}
			habitat_counts[k].sites+=1
			if not actual.is_empty():
				nonempty+=1;habitat_counts[k].populated_candidate_sites+=1
				if sample.water=="none" and land.is_empty():land=geo
				if sample.water=="ocean" and shore.is_empty():shore=geo
	ck(nonempty>0 and not land.is_empty(),"real land habitat admits at least one core species")
	# Exact seeded lake-center records exercise sparse freshwater locations
	# missed by coarse 100km sampling; inspect actual water and habitat.
	for lake in w.terrain.lake_centers:
		var geo:=w.from_global_meters(lake.x,lake.z)
		var sample:=w.sample(geo[0],geo[1],180)
		ck(sample.water=="freshwater lake","actual generated freshwater lake")
		var expected:Array[String]=[]
		for x in w.habitat.eligible(sample,w.field(w.cell(geo[0],geo[1]))):
			var id:="FAU-%06d"%int(x)
			if policy.spawn_ids.has(id) and ecology.profiles.has(id) and ecology._domain_ok(ecology.profiles[id],sample,true):expected.append(id)
		expected.sort()
		var actual:=ecology.native_candidates(geo[0],geo[1])
		ck(actual==expected,"freshwater eligible subset")
		if not habitat_counts.has("freshwater lake"):habitat_counts["freshwater lake"]={"sites":0,"populated_candidate_sites":0}
		habitat_counts["freshwater lake"].sites+=1
		if not actual.is_empty():habitat_counts["freshwater lake"].populated_candidate_sites+=1
	if not shore.is_empty():
		var marine:=Ecology.new()
		ck(marine.initialize(w),"separate actual marine fixture")
		ck(marine.activate_region(shore[0],shore[1])>0,"seeded marine patch")
		for a in marine.entities.values():
			ck(policy.model_ids.has(a.model_id),"marine patch actor model exists")
			ck(marine._domain_ok(marine.profiles[a.species_id],w.sample(a.lat,a.lon,180),true),"marine patch actor domain suitability")
	if not land.is_empty():
		var active:=ecology.activate_region(land[0],land[1])
		ck(active>0 and active<=9,"actual bounded local wildlife patches")
		ck(not ecology.entities.is_empty(),"actual seeded native cohorts")
		for a in ecology.entities.values():
			ck(policy.model_ids.has(a.model_id) and policy.model_ids.has(a.species_id),"seeded real model remains in roster "+str(a.model_id))
		var initial_hash:=ecology.state_hash()
		var refused:=ecology.admit_managed("v1:excluded","PAN-000004",land[0],land[1],1,10)
		ck(refused.is_empty() and ecology.state_hash()==initial_hash,"archived turkey cannot become hidden actor or receipt")
		var accepted:=ecology.admit_managed("v1:duck","PAN-000007",land[0],land[1],2,100)
		ck(accepted.size()==2,"selected domestic duck admitted with genuine receipt")
		for id in accepted:
			var a:Dictionary=ecology.entity_record(id)
			ck(policy.model_ids.has(a.model_id),"managed selected actor model exists")
		var saved:=ecology.snapshot()
		var same:=Ecology.new()
		ck(saved.get("v1_fauna_roster_sha256")==policy.digest and same.initialize(w),"exact save policy persisted")
		ck(same.restore(saved),"restore actual active cohorts and managed stock")
		ck(same.state_hash()==ecology.state_hash(),"exact restored ecology hash")
		var altered:=saved.duplicate(true)
		altered.v1_fauna_roster_sha256="f".repeat(64)
		var prior_hash:=same.state_hash()
		ck(not same.restore(altered) and same.state_hash()==prior_hash,"different roster save refused atomically")
		altered=saved.duplicate(true);altered.erase("v1_fauna_roster_sha256")
		ck(not same.restore(altered) and same.state_hash()==prior_hash,"unknown old virtual roster refused, no data loss")
	print("V1_VIRTUAL_FAUNA_HABITAT ",JSON.stringify(habitat_counts))
	print("V1_VIRTUAL_FAUNA_QA checks=%d failures=%d"%[checks,failures])
	quit(0 if failures==0 else 1)
