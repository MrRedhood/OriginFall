extends SceneTree
const World=preload("res://planet_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
var failures:=0
var checks:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:
	var w:=World.new()
	if not w.load_atlas():quit(1);return
	var e:=Ecology.new();e.initialize(w,null,null,true)
	var pos:Array=[]
	for i in range(w.environment.provinces.size()):
		if w.environment.provinces[i]!=4:continue
		var p:=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		var pool:=e.native_candidates(p[0],p[1])
		if pool.has("FAU-000003") and pool.has("FAU-000015"):pos=p;break
	if pos.is_empty():quit(1);return
	var predator:=e.create_test_actor("FAU-000003",pos[0],pos[1],"male")
	var prey:=e.create_test_actor("FAU-000015",pos[0],pos[1],"female")
	ck(not predator.is_empty() and not prey.is_empty(),"Actual synthetic actors")
	if predator.is_empty() or prey.is_empty():quit(1);return
	var pristine:Dictionary=e.snapshot()
	var r:=Ecology.new();r.initialize(w,null,null,true)
	ck(r.restore(pristine) and e.state_hash()==r.state_hash(),"Legacy/current living state exact restore")
	e._kill(e.entities[prey],"fixture")
	ck(e._feed(e.entities[predator],e.profiles[e.entities[predator].species_id],[{"id":prey,"distance":0.5}]),"Actual finite predator meal")
	var corpse:Dictionary=e.entities[prey]
	ck(corpse.carcass_consumed>0 and corpse.carcass_remaining>0,"Partially consumed real corpse")
	var valid:Dictionary=e.snapshot()
	ck(r.restore(valid) and e.state_hash()==r.state_hash() and r.event_counts.deaths==1,"Partially consumed historical corpse exact restore")
	var path_valid:="user://valid_carcass_fixture.json"
	ck(e.save(path_valid)==OK and r.load_save(path_valid) and r.state_hash()==e.state_hash(),"Valid current disk save exact restore")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path_valid))
	var legacy:=e.snapshot(false)
	ck(r.restore(legacy),"Legacy snapshot with no precision sidecar accepted")
	var variants:Array=[
		[prey,{"carcass_created":corpse.carcass_created+1,"carcass_remaining":corpse.carcass_remaining+1}],
		[prey,{"carcass_created":corpse.carcass_created,"carcass_consumed":-1,"carcass_remaining":corpse.carcass_created+1}],
		[prey,{"carcass_consumed":corpse.carcass_consumed+0.5,"carcass_remaining":corpse.carcass_remaining-0.5}],
		[prey,{"carcass_created":0,"carcass_consumed":0,"carcass_remaining":0}],
		[prey,{"death_reason":""}],
		[prey,{"action":"eat"}],
		[predator,{"carcass_created":12,"carcass_consumed":0,"carcass_remaining":12}],
		[predator,{"death_reason":"fixture"}],
	]
	for i in range(variants.size()):
		var forged:=valid.duplicate(true)
		for field in variants[i][1]:forged.entities[variants[i][0]][field]=variants[i][1][field]
		if i==2:forged.erase("precision") # old saves lacked the bit companion
		var payload:=JSON.stringify(e._canonical(forged),"",true,true)
		var path:="user://forged_carcass_fixture_%s.json"%i
		var f:=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify({"payload":payload,"sha256":payload.sha256_text()}));f.close()
		var before:=r.state_hash()
		ck(not r.load_save(path),"Checksum-valid malformed corpse %s rejected"%i)
		ck(r.state_hash()==before,"Failed restore does not replace live state %s"%i)
		# Restore clean state again so old vulnerable version fails independently.
		r.restore(valid)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	while corpse.carcass_remaining>0:
		if not e._feed(e.entities[predator],e.profiles[e.entities[predator].species_id],[{"id":prey,"distance":0.5}]):break
	ck(corpse.carcass_created==corpse.carcass_consumed and corpse.carcass_remaining==0,"Normal full feeding remains conserved")
	ck(r.restore(e.snapshot()) and e.state_hash()==r.state_hash(),"Exhausted resident terminal restore")
	e.active.clear()
	var moved:=e.compact_inactive(10)
	ck(moved.archived==1 and e.archive.actors.has(prey),"Actual exhausted carcass archived")
	ck(r.restore(e.snapshot()) and e.state_hash()==r.state_hash() and r.entity_record(prey).carcass_remaining==0 and r.event_counts.deaths==1,"Archived terminal exact restore")
	print("CARCASS RESTORE INTEGRITY ",checks," checks; ",failures," failures")
	quit(1 if failures else 0)
