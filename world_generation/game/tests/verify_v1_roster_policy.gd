extends SceneTree
const Roster=preload("res://game/scripts/v1_roster_policy.gd")
var checks:=0
var failures:=0
func ck(condition:bool,label:String)->void:
	checks+=1
	if not condition:failures+=1;push_error("V1_ROSTER: "+label)
func json(path:String)->Dictionary:return JSON.parse_string(FileAccess.get_file_as_string(path))
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	var raw:=json("res://game/data/v1_core_manifest.json")
	var species:=json("res://game/data/animal_species.json")
	var profiles:Dictionary={}
	for r in species.records:profiles[r.id]=r
	ck(profiles.size()==156,"all legacy species preserved")
	var juveniles:=json("res://game/data/juvenile_model_bindings.json")
	var life:=json("res://game/data/animal_lifecycle_profiles.json")
	var binds:=json("res://game/data/animal_animation_bindings.json")
	var policy:=Roster.configure_fauna(raw,profiles,juveniles.variants,life,binds.animals)
	ck(policy.ok,"actual manifest accepted: "+str(policy.get("reason","")))
	if not policy.ok:
		print("V1_ROSTER_QA checks=%d failures=%d"%[checks,failures]);quit(1);return
	ck(policy.spawn_ids.size()==20 and policy.allowed_models.size()==34,"20 core and 14 lifecycle dependencies")
	ck(policy.spawn_ids.has("FAU-000092") and not policy.spawn_ids.has("PAN-000003"),"marine selection and dependent chick")
	for id in ["PAN-000003","PAN-000008","PAN-000013","PAN-000054","JUV-FAU-000030","JUV-PAN-000023"]:
		ck(policy.allowed_models.has(id),"actual dependency "+id)
	for id in ["FAU-000001","FAU-000004","PAN-000060","PAN-000006"]:
		ck(not policy.allowed_models.has(id),"non-core visual excluded "+id)
	ck(policy.digest.length()==64,"persistent deterministic policy identity")
	var reversed:=raw.duplicate(true);reversed.animals.reverse()
	var repeat:=Roster.configure_fauna(reversed,profiles,juveniles.variants,life,binds.animals)
	ck(repeat.ok and repeat.digest==policy.digest,"identity independent of JSON record order")
	var malformed:=raw.duplicate(true);malformed.animals.append(malformed.animals[0])
	ck(not Roster.configure_fauna(malformed,profiles,juveniles.variants,life,binds.animals).ok,"duplicate policy ID rejected")
	malformed=raw.duplicate(true)
	for i in malformed.animals.size():
		if malformed.animals[i].id=="PAN-000013":malformed.animals.remove_at(i);break
	malformed.counts.animal_lifecycle_primary_dependencies-=1
	ck(not Roster.configure_fauna(malformed,profiles,juveniles.variants,life,binds.animals).ok,"missing required male model not silently accepted")
	malformed=raw.duplicate(true);malformed.animals[0].repository_path="assets/runtime/fauna/not_the_bound_model.glb"
	ck(not Roster.configure_fauna(malformed,profiles,juveniles.variants,life,binds.animals).ok,"incorrect source path rejected")
	malformed=raw.duplicate(true);malformed.counts.animal_primaries=21
	ck(not Roster.configure_fauna(malformed,profiles,juveniles.variants,life,binds.animals).ok,"forged count rejected")
	malformed=raw.duplicate(true);malformed.animals.append({"id":"FAU-000001","species_id":"FAU-000001","repository_path":binds.animals["FAU-000001"].repository_path,"state":"required_lifecycle_model"});malformed.counts.animal_lifecycle_primary_dependencies+=1
	ck(not Roster.configure_fauna(malformed,profiles,juveniles.variants,life,binds.animals).ok,"unrelated species disguised as dependency rejected")
	var actual:=Roster.read_fauna(profiles,juveniles.variants,life)
	ck(actual.ok and actual.digest==policy.digest,"runtime reader and tested policy identical")
	ck(not Roster.applies(null),"no world fails mode match")
	print("V1_ROSTER_QA checks=%d failures=%d"%[checks,failures])
	quit(0 if failures==0 else 1)
