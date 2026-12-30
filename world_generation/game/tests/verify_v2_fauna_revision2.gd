extends SceneTree
const World=preload("res://game/scripts/virtual_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Roster=preload("res://game/scripts/v1_roster_policy.gd")
const Policy=preload("res://game/scripts/v1_fauna_lod_policy.gd")
const EXPECTED_DIGESTS=["2f1798ab823922759049cf3d5959177ed8f3e3290a937b88bf66d61fa3d1941a","6e2c634f37045fbca6cfd4cf0143932852a042df6cfc35856637d49ea461b046","7ec2028a00884187e50150c8a8b660debdee514f5f391550cfb4bef75febd602"]
var checks:=0
var failures:=0
var worlds:Array=[]
var engines:Array=[]
var hits:Dictionary={}
var selected:Dictionary={}
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;push_error("V2_FAUNA_REV2 "+why)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	for rev in range(3):
		var w:=World.new();ck(w.configure_virtual(42981,1500000,rev),"explicit revision")
		var e:=Ecology.new();ck(e.initialize(w),"real roster initializes")
		var p:=e.v1_fauna_policy()
		ck(p.digest==EXPECTED_DIGESTS[rev] and Roster.revision_for_saved_digest(p.digest)==rev,"exact old and new persisted digests")
		ck(p.spawn_ids.size()==[20,21,29][rev] and p.model_ids.size()==[34,35,43][rev],"exact policy and closure count")
		worlds.append(w);engines.append(e)
	var w:World=worlds[2]
	for id in Roster.REV2_MODELS:hits[id]=0
	for zi in range(24):
		for xi in range(24):_sample(w.from_global_meters((xi+.5)*62500.0,(zi+.5)*62500.0))
	for lake in w.terrain.lake_centers:_sample(w.from_global_meters(lake.x,lake.z))
	var spawned:Dictionary={}
	for id in Roster.REV2_MODELS:
		spawned[id]=0
		ck(hits[id]>0 and Policy.static_only(id),"actual habitat and compact static role "+id)
		for geo in selected.get(id,[]):
			var e:=Ecology.new();e.initialize(w)
			e.activate_region(geo[0],geo[1])
			for a in e.entities.values():
				if a.species_id==id and a.model_id==id:spawned[id]+=1
			if spawned[id]>0:
				var saved:=e.snapshot();var loaded:=Ecology.new();ck(loaded.initialize(w) and loaded.restore(saved) and loaded.state_hash()==e.state_hash(),"actual cohort round-trip "+id)
				for rev in [0,1]:
					var older:Ecology=engines[rev];var prior:=older.state_hash()
					ck(not older.restore(saved) and prior==older.state_hash(),"old revision rejects new saved cohort atomically")
				break
		ck(spawned[id]>0,"normal ecology admitted exact species "+id)
	var final:Ecology=engines[2];var before:=final.state_hash()
	for rev in [0,1]:
		ck(not final.restore(engines[rev].snapshot()) and final.state_hash()==before,"revision2 rejects old policy atomically")
	print("V2_FAUNA_REVISION2_QA checks=%d failures=%d hits=%s spawns=%s"%[checks,failures,JSON.stringify(hits),JSON.stringify(spawned)])
	quit(1 if failures else 0)
func _sample(geo:Array)->void:
	var actual:Array=engines[2].native_candidates(geo[0],geo[1])
	var previous:Array=engines[1].native_candidates(geo[0],geo[1])
	var base_only:=actual.filter(func(id):return not Roster.REV2_MODELS.has(id))
	ck(base_only==previous,"all old suitability results retained")
	for id in Roster.REV2_MODELS:
		if id in actual:
			hits[id]+=1
			if not selected.has(id):selected[id]=[]
			if selected[id].size()<20:selected[id].append(geo)
