extends SceneTree
const World=preload("res://game/scripts/virtual_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Roster=preload("res://game/scripts/v1_roster_policy.gd")
const Policy=preload("res://game/scripts/v1_fauna_lod_policy.gd")
const EXPECTED_DIGESTS=["2f1798ab823922759049cf3d5959177ed8f3e3290a937b88bf66d61fa3d1941a","6e2c634f37045fbca6cfd4cf0143932852a042df6cfc35856637d49ea461b046","7ec2028a00884187e50150c8a8b660debdee514f5f391550cfb4bef75febd602","a99529d8b6326c73d5fb0dddc79649a7a06a079080bb55ec93e83088ea818179","dbc26da5a795e3ef46d4559c9770a9ed0029fed5003b1199bc83405478b9a29c","3b666cafd716a89fc0de70d5b4e566bb9e2c8bb0e8ea04bf98afc4f3aff1f3d7","603a5c4f4eafb8534a251dccc2692f7f7471747a63796403e11e99c5425a5c53","e2e23479ed7424e478c1424bc22510945d5db837efd64de3dcd3a24a1e7d7ff2"]
var checks:=0
var failures:=0
var hits:Dictionary={}
var spawned:Dictionary={}
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;push_error("V2_FAUNA_REV7 "+why)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	for id in Roster.REV7_MODELS:hits[id]=0;spawned[id]=0
	for seed in [42981,20261230,712553]:
		var worlds:Array=[]
		var engines:Array=[]
		for revision in range(8):
			var w:=World.new();ck(w.configure_virtual(seed,1500000,revision),"explicit accepted revision")
			var e:=Ecology.new();ck(e.initialize(w),"actual existing ecology catalog")
			var p:=e.v1_fauna_policy()
			ck(p.digest==EXPECTED_DIGESTS[revision] and Roster.revision_for_saved_digest(p.digest)==revision,"exact old/new digest selection")
			ck(p.spawn_ids.size()==[20,21,29,46,62,64,78,82][revision] and p.model_ids.size()==[34,35,43,60,76,78,92,96][revision],"exact model closure")
			worlds.append(w);engines.append(e)
		var w:World=worlds[7]
		var selected:Dictionary={}
		for zi in range(32):
			for xi in range(32):_sample(engines,w.from_global_meters((xi+.5)*46875.0,(zi+.5)*46875.0),selected)
		for lake in w.terrain.lake_centers:_sample(engines,w.from_global_meters(lake.x,lake.z),selected)
		for id in selected:
			if spawned[id]>0:continue
			for geo in selected[id]:
				var e:=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed)),"actual revision-7 ecosystem fixture")
				e.activate_region(geo[0],geo[1])
				var actor:Dictionary={}
				for a in e.entities.values():
					if a.species_id==id and a.model_id==id:
						spawned[id]+=1
						if actor.is_empty():actor=a
				if spawned[id]>0:
					var actor_id:String=actor.id
					var age:int=actor.lifecycle.age_days
					var represented:int=actor.represented_count
					var completed:=false
					for i in range(10000):
						var step:Dictionary=e.advance_days(1,256)
						ck(int(step.work)<=256,"bounded real daily animal work")
						if not step.busy and step.remaining==0:completed=true;break
					var after:Dictionary=e.entity_record(actor_id)
					ck(completed and not after.is_empty() and after.species_id==id and after.represented_count==represented and (not after.alive or int(after.lifecycle.age_days)==age+1),"actual elapsed survival behavior preserves actor identity; deaths are legitimate "+id)
					var saved:=e.snapshot();var loaded:=Ecology.new()
					ck(loaded.initialize(w,Plants.new(w.world_seed)) and loaded.restore(saved) and loaded.state_hash()==e.state_hash(),"actual progressed animal ecosystem roundtrip "+id)
					for rev in [0,1,2,3,4,5,6]:
						var prior:String=engines[rev].state_hash()
						ck(not engines[rev].restore(saved) and engines[rev].state_hash()==prior,"old policy refuses revision7 atomically")
					break
		var current:Ecology=engines[7]
		var before:=current.state_hash()
		for rev in [0,1,2,3,4,5,6]:ck(not current.restore(engines[rev].snapshot()) and current.state_hash()==before,"revision7 refuses old policy atomically")
	for id in Roster.REV7_MODELS:
		ck(hits[id]>0 and spawned[id]>0 and not Policy.static_only(id),"real habitat and normal cohort, compact skinned rendering "+id)
	ck(Roster.revision_for_saved_digest("f".repeat(64))==-1,"unknown save digest rejected")
	print("V2_FAUNA_REVISION7_QA checks=%d failures=%d hits=%s spawns=%s"%[checks,failures,JSON.stringify(hits),JSON.stringify(spawned)])
	quit(1 if failures else 0)
func _sample(engines:Array,geo:Array,selected:Dictionary)->void:
	var actual:Array=engines[7].native_candidates(geo[0],geo[1])
	var previous:Array=engines[6].native_candidates(geo[0],geo[1])
	ck(actual.filter(func(id):return not Roster.REV7_MODELS.has(id))==previous,"all earlier candidate decisions unchanged")
	for id in Roster.REV7_MODELS:
		if id in actual:
			hits[id]+=1
			if not selected.has(id):selected[id]=[]
			if selected[id].size()<60:selected[id].append(geo)
