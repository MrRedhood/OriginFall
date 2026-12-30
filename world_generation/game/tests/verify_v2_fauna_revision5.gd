extends SceneTree
const World=preload("res://game/scripts/virtual_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Roster=preload("res://game/scripts/v1_roster_policy.gd")
const Policy=preload("res://game/scripts/v1_fauna_lod_policy.gd")
const EXPECTED_DIGESTS=["2f1798ab823922759049cf3d5959177ed8f3e3290a937b88bf66d61fa3d1941a","6e2c634f37045fbca6cfd4cf0143932852a042df6cfc35856637d49ea461b046","7ec2028a00884187e50150c8a8b660debdee514f5f391550cfb4bef75febd602","a99529d8b6326c73d5fb0dddc79649a7a06a079080bb55ec93e83088ea818179","dbc26da5a795e3ef46d4559c9770a9ed0029fed5003b1199bc83405478b9a29c","3b666cafd716a89fc0de70d5b4e566bb9e2c8bb0e8ea04bf98afc4f3aff1f3d7"]
var checks:=0
var failures:=0
var hits:Dictionary={}
var spawned:Dictionary={}
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;push_error("V2_FAUNA_REV5 "+why)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	for id in Roster.REV5_MODELS:hits[id]=0;spawned[id]=0
	for seed in [42981,20261230,712553]:
		var worlds:Array=[]
		var engines:Array=[]
		for revision in range(6):
			var w:=World.new();ck(w.configure_virtual(seed,1500000,revision),"explicit accepted revision")
			var e:=Ecology.new();ck(e.initialize(w),"actual existing ecology catalog")
			var p:=e.v1_fauna_policy()
			ck(p.digest==EXPECTED_DIGESTS[revision] and Roster.revision_for_saved_digest(p.digest)==revision,"exact old/new digest selection")
			ck(p.spawn_ids.size()==[20,21,29,46,62,64][revision] and p.model_ids.size()==[34,35,43,60,76,78][revision],"exact model closure")
			worlds.append(w);engines.append(e)
		var w:World=worlds[5]
		var selected:Dictionary={}
		for zi in range(32):
			for xi in range(32):_sample(engines,w.from_global_meters((xi+.5)*46875.0,(zi+.5)*46875.0),selected)
		for lake in w.terrain.lake_centers:_sample(engines,w.from_global_meters(lake.x,lake.z),selected)
		for id in selected:
			if spawned[id]>0:continue
			for geo in selected[id]:
				var e:=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed)),"actual revision-5 ecosystem fixture with plant stock")
				e.activate_region(geo[0],geo[1])
				var cohort:Dictionary={}
				for a in e.entities.values():
					if a.species_id==id and a.model_id==id:
						spawned[id]+=1
						if cohort.is_empty():cohort=a
				if spawned[id]>0:
					var age:int=cohort.lifecycle.age_days
					var represented:int=cohort.represented_count
					var cohort_id:String=cohort.id
					ck(cohort.lifecycle.mode=="cohort_reproduction" and cohort.lifecycle.sex=="cohort" and cohort.represented_count==cohort.lifecycle.represented_count and represented in range(1,13),"one bounded actual cohort record, not human identities "+id)
					var complete:=false
					for i in range(10000):
						var step:Dictionary=e.advance_days(7,256)
						ck(int(step.work)<=256,"real cohort daily work budget")
						if not step.busy and step.remaining==0:complete=true;break
					var after:Dictionary=e.entity_record(cohort_id)
					ck(complete and not after.is_empty() and int(after.lifecycle.age_days)==age+7 and after.represented_count==after.lifecycle.represented_count,"actual elapsed survival behavior retained with consistent represented count "+id)
					var saved:=e.snapshot();var loaded:=Ecology.new()
					ck(loaded.initialize(w,Plants.new(w.world_seed)) and loaded.restore(saved) and loaded.state_hash()==e.state_hash(),"actual progressed cohort/plant-stock roundtrip "+id)
					for rev in [0,1,2,3,4]:
						var prior:String=engines[rev].state_hash()
						ck(not engines[rev].restore(saved) and engines[rev].state_hash()==prior,"old policy refuses revision5 atomically")
					break
		var current:Ecology=engines[5]
		var before:=current.state_hash()
		for rev in [0,1,2,3,4]:ck(not current.restore(engines[rev].snapshot()) and current.state_hash()==before,"revision5 refuses old policy atomically")
	for id in Roster.REV5_MODELS:
		ck(hits[id]>0 and spawned[id]>0 and Policy.static_only(id),"real habitat and normal cohort, compact static rendering "+id)
	ck(Roster.revision_for_saved_digest("f".repeat(64))==-1,"unknown save digest rejected")
	print("V2_FAUNA_REVISION5_QA checks=%d failures=%d hits=%s spawns=%s"%[checks,failures,JSON.stringify(hits),JSON.stringify(spawned)])
	quit(1 if failures else 0)
func _sample(engines:Array,geo:Array,selected:Dictionary)->void:
	var actual:Array=engines[5].native_candidates(geo[0],geo[1])
	var previous:Array=engines[4].native_candidates(geo[0],geo[1])
	ck(actual.filter(func(id):return not Roster.REV5_MODELS.has(id))==previous,"all earlier candidate decisions unchanged")
	for id in Roster.REV5_MODELS:
		if id in actual:
			hits[id]+=1
			if not selected.has(id):selected[id]=[]
			if selected[id].size()<30:selected[id].append(geo)
