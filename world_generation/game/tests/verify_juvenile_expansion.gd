extends SceneTree
## Actual new variants in the live ecology's existing lifecycle registry; no forced births.
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Life=preload("res://game/scripts/animal_lifecycle.gd")
const World=preload("res://planet_world.gd")
const IDS=["FAU-000009","FAU-000010","FAU-000016","FAU-000017","FAU-000018","FAU-000019","FAU-000020","FAU-000021","FAU-000022","FAU-000023","FAU-000024","FAU-000027"]
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func run()->void:
	var w=World.new();ck(w.load_atlas(),"Actual atlas")
	var e=Ecology.new();ck(e.initialize(w),"Actual current ecology")
	var previous=Life.new()
	ck(previous.configure(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/animal_species.json")),JSON.parse_string(FileAccess.get_file_as_string("res://game/data/animal_lifecycle_profiles.json"))).ok,"Legacy 156-base definition")
	for aid in IDS:
		var p:Dictionary=e.profiles[aid];var key:String=p.species_key;var j:="JUV-"+str(aid)
		var selected:Dictionary=e.lifecycle.offspring_model_selection(key,"female")
		ck(selected.model_id==j and selected.juvenile_visual_available and selected.adult_model_id==aid,"New offspring model "+aid)
		var input={"id":"synthetic-juvenile-"+aid,"species_key":key,"sex":"female","species_id":aid,"life_stage":"juvenile","birth_day":0,"age_days":0,"alive":true,"wellbeing":{"health":100,"nutrition":100,"hydration":100},"available_food":100,"available_water":100}
		var newborn:Dictionary=e.lifecycle.initialize(input,p,0,"female")
		ck(newborn.model_id==j and newborn.birth_day==0 and newborn.age_days==0 and not newborn.lifecycle.fertile and newborn.species_id==aid,"Newborn stable identity and maturity "+aid)
		var older:Dictionary=previous.initialize(input,p,0,"female")
		var migrated:Dictionary=e.lifecycle.initialize(older,p,0,"female")
		ck(older.model_id==aid and migrated==older and not migrated.has("lifecycle_error"),"Existing fallback save remains valid and unchanged "+aid)
		var m:int=newborn.lifecycle.maturity_days
		var nearly:Dictionary=e.lifecycle.initialize(input,p,m-1,"female")
		ck(nearly.model_id==j and nearly.age_days==m-1 and nearly.life_stage=="juvenile","No premature maturity "+aid)
		var grown:Dictionary=e.lifecycle.daily_update(nearly,p,m)
		ck(grown.ok and grown.actor.model_id==aid and grown.actor.life_stage=="adult" and grown.actor.age_days==m and grown.actor.id==input.id,"Actual elapsed maturity retains identity "+aid)
		ck(float(e.juvenile_growth[j].scale_to_adult_height)>1.0 and e.juvenile_assets[aid].id==j,"Actual measured geometry ratio "+aid)
	ck(e.profiles.size()==156 and e.juvenile_assets.size()==32,"No duplicate species or primary entries")
	print("JUVENILE EXPANSION ",checks," checks failures=",failures," species=",e.profiles.size()," dedicated_variants=",e.juvenile_assets.size())
	quit(1 if failures else 0)
