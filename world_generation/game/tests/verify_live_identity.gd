extends SceneTree
const World=preload("res://planet_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Session=preload("res://game/scripts/independent_session.gd")
var checks:=0
var errors:=0
func _initialize()->void:call_deferred("run")
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:errors+=1;push_error(label)
func write_payload(path:String,data:Dictionary)->void:
	var payload:=JSON.stringify(data,"",true,true)
	var f:=FileAccess.open(path,FileAccess.WRITE)
	f.store_string(JSON.stringify({"sha256":payload.sha256_text(),"payload":payload}));f.close()
func renamed(data:Dictionary,id:String,replacement:String)->Dictionary:
	var bad:Dictionary=data.duplicate(true)
	var actor:Dictionary=bad.ecology.entities[id]
	actor.id=replacement;bad.ecology.entities.erase(id);bad.ecology.entities[replacement]=actor
	var bits:Dictionary=bad.ecology.precision.actors[id];bad.ecology.precision.actors.erase(id);bad.ecology.precision.actors[replacement]=bits
	return bad
func run()->void:
	var w=World.new();ck(w.load_atlas(),"Actual reference atlas")
	var s=Session.new();ck(s.configure(w),"Session configured")
	var e=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed),null,false) and s.ensure_gathering(e),"Canonical actual owner")
	var target:Array=[]
	for i in range(w.environment.provinces.size()):
		if w.environment.provinces[i]!=4:continue
		var pos:Array=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		if w.sample(pos[0],pos[1],180).water!="none" or e.native_candidates(pos[0],pos[1]).is_empty():continue
		var t:Vector2i=e.tile(pos[0],pos[1])
		if e._planned_native_cohort(t,e.key(t)).size()>=2:target=pos;break
	ck(not target.is_empty(),"Actual seeded land")
	if target.is_empty():quit(1);return
	e.activate_region(target[0],target[1]);var ids:Array=e.entities.keys();ids.sort()
	ck(ids.size()>=2,"Actual native identities")
	if ids.size()<2:quit(1);return
	var id:String=ids[0]
	var good:Dictionary=s.snapshot(e)
	var path:="user://qa_live_identity_checked.json"
	var forged_path:="user://qa_live_identity_forged.json"
	write_payload(path,good)
	var hash:=FileAccess.get_sha256(path)
	var restored:Dictionary=s.restore_file(path)
	ck(not restored.is_empty(),"Original exact combined save restores")
	var before=s.production
	var bad:=renamed(good,id,id.substr(0,id.rfind(":")+1)+"99")
	write_payload(forged_path,bad)
	var forged_hash:=FileAccess.get_sha256(forged_path)
	var got:Dictionary=s.restore_file(forged_path)
	print("ACTUAL_FORGED_HOT_ID original=",id," replacement=",id.substr(0,id.rfind(":")+1)+"99"," accepted=",not got.is_empty()," status=",s.save_status)
	ck(got.is_empty() and s.production==before,"Forged impossible seeded resident ID rejected atomically")
	ck(FileAccess.get_sha256(path)==hash and FileAccess.get_sha256(forged_path)==forged_hash,"Original/forged fixture bytes untouched")
	# Finite native slot range alone is not proof. Use a real unadmitted
	# slot within the same generated cohort and unchanged authoritative owner.
	var absent:=""
	var prefix:String=id.substr(0,id.rfind(":")+1)
	for slot in range(8):
		var probe:=prefix+str(slot)
		if not good.ecology.entities.has(probe):absent=probe;break
	ck(not absent.is_empty(),"Actual unadmitted in-range native cohort slot")
	if not absent.is_empty():
		ck(s.load_snapshot(renamed(good,id,absent)).is_empty() and s.production==before,"Unadmitted seeded slot rejected")
	ck(s.load_snapshot(renamed(good,id,"arbitrary_alive_actor")).is_empty() and s.production==before,"Arbitrary hot actor ID rejected")
	ck(s.load_snapshot(renamed(good,id,"T:"+str(w.world_seed)+":1")).is_empty(),"Canonical world never accepts synthetic hot identities")
	var legacy:Dictionary=good.duplicate(true);legacy.ecology.erase("precision")
	ck(not s.load_snapshot(legacy).is_empty(),"Unchanged supported legacy actor snapshot without precision restores")
	var original:Dictionary=s.restore_file(path)
	ck(not original.is_empty() and original.ecology.state_hash()==e.state_hash(),"Real original canonical state restored exactly")
	# Actual managed admission, synthetic actor and elapsed lifecycle birth
	# are separately exercised through their existing supported interfaces.
	var t=Ecology.new();ck(t.initialize(w,null,null,true),"Explicit isolated synthetic ecology")
	var admitted:Array=t.admit_managed("qa:actual_husbandry","PAN-000026",target[0],target[1],2,80)
	var sire:String=t.create_test_actor("PAN-000026",target[0],target[1],"male")
	var dam:String=t.create_test_actor("PAN-000026",target[0],target[1],"female")
	ck(admitted.size()==2 and not sire.is_empty() and not dam.is_empty(),"Actual managed and explicit test identity admissions")
	if admitted.size()!=2 or sire.is_empty() or dam.is_empty():quit(1);return
	for actor_id in [sire,dam]:t.entities[actor_id].owner="qa:controlled_lifecycle"
	var birth_day:=0
	for day in range(1,2001):
		for actor_id in [sire,dam]:
			var actor:Dictionary=t.entities[actor_id]
			actor.hunger=0;actor.thirst=0;actor.fatigue=0;actor.health=1000
			t._lifecycle_update(actor,t.profiles[actor.species_id],day)
		if t.event_counts.births>0:birth_day=day;break
	var child:=""
	for actor_id in t.entities:
		if actor_id.begins_with("B:") and t.entities[actor_id].mother_id==dam:child=actor_id;break
	ck(birth_day>=283 and not child.is_empty(),"Genuine elapsed gestation and accepted birth receipt")
	if child.is_empty():quit(1);return
	var live:Dictionary=t.snapshot()
	var peer=Ecology.new();peer.initialize(w,null,null,true)
	ck(peer.restore(JSON.parse_string(JSON.stringify(live,"",true,true))) and peer.state_hash()==t.state_hash(),"Valid hot M/T/B identities and juvenile persist in JSON roundtrip")
	var prior:String=peer.state_hash()
	var bad_life:Dictionary=live.duplicate(true);bad_life.birth_events.clear()
	ck(not peer.restore(bad_life) and peer.state_hash()==prior,"Live juvenile without actual birth receipt rejected atomically")
	bad_life=live.duplicate(true);bad_life.entities[admitted[0]].owner="qa:unadmitted"
	ck(not peer.restore(bad_life) and peer.state_hash()==prior,"Hot managed actor without admitted owner rejected")
	print("LIVE_IDENTITY_ACTUAL native=",ids.size()," managed=",admitted.size()," test_parents=2 birth_day=",birth_day," child=",child," canonical_hash=",e.state_hash())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path));DirAccess.remove_absolute(ProjectSettings.globalize_path(forged_path))
	print("LIVE_IDENTITY checks=",checks," errors=",errors)
	quit(1 if errors else 0)
