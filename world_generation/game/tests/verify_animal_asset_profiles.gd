extends SceneTree
const PlayerText=preload("res://game/scripts/player_readable_text.gd")
const P=preload("res://game/scripts/asset_profiles.gd")
const C=preload("res://production_catalog.gd")
const E=preload("res://game/scripts/animal_ecology.gd")
const H=preload("res://habitats.gd")
const PanelView=preload("res://game/scripts/asset_profile_panel.gd")
const ViewSource=preload("res://game/scripts/living_view_source.gd")
class HabitatFixture extends RefCounted:
	var habitat=H.new()
	var v:Dictionary={}
	func sample(_lat:float,_lon:float,_d:int)->Dictionary:return v.duplicate(true)
	func cell(_lat:float,_lon:float)->Vector2i:return Vector2i.ZERO
	func field(_c:Vector2i)->Dictionary:return {"flags":0}
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("_run")
func water_for(domain:String)->String:
	return "ocean" if domain=="marine" else "freshwater lake" if domain=="freshwater" else "none"
func fixture_sample(water:String,biome:int,temp:float,height:float,moisture:float,landform:int=1,depth:float=50.0)->Dictionary:
	return {"water":water,"ocean":1 if water=="ocean" else 0,"biome":biome,"temp":temp,"height":height,"moisture":moisture,"landform_id":landform,"coast_distance_m":100.0,"freshwater_distance_m":100.0,"water_depth_m":depth,"vegetation_pool":[1]}
func _run()->void:
	var catalog=C.new();ck(catalog.valid,"Authoritative production catalog valid")
	var profiles=P.new(catalog);var panel=PanelView.new();root.add_child(panel);await process_frame
	var rows=profiles.reference_rows();var counts:Dictionary=profiles.counts();var refs:Dictionary={}
	for row in rows:refs[row[0]]=row
	ck(rows.size()==int(counts.primary_count)+int(counts.age_variant_count) and rows.size()==refs.size() and rows.size()>=4082,"Complete unique lookup rows")
	var fake=HabitatFixture.new();var ecology=E.new();ck(ecology.initialize(fake),"Actual ecology/lifecycle source valid")
	var base:Dictionary=ecology.profiles
	var life=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/animal_lifecycle_profiles.json")).profiles
	var anim=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/animal_animation_bindings.json")).animals
	var juv=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/juvenile_model_bindings.json")).variants
	ck(base.size()==156 and life.size()==144 and anim.size()==156 and juv.size()==32,"Exact base and dedicated juvenile coverage")
	var rule_by_id:Dictionary={}
	for rule in H.RULES:
		for n in rule[0]:rule_by_id["FAU-%06d"%int(n)]=rule
	var managed:Array=[]
	for id in base:
		if base[id].management=="managed":managed.append(id)
	ck(managed.size()==32 and ecology.care_models.size()==12,"Actual management and mother-linked care scope")
	var native_count:=0;var managed_count:=0;var juvenile_count:=0;var all_count:=0;var wildlife_plan_count:=0;var husbandry_plan_count:=0
	var tested_native:Array=[]
	for group in ["FAU","PAN","JUV"]:
		var shard=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/asset_profiles/"+group+".json"))
		for id in shard.records:
			var p:Dictionary=profiles.inspect(id);var adult:String=str(p.get("source_species_definition_id",""))
			var s:Dictionary=base.get(adult,{})
			ck(not s.is_empty() and p.asset_id==id and p.name==refs[id][1] and p.category==refs[id][2] and p.get("era","")==refs[id][3],"Exact unchanged source identity "+id)
			ck(p.description.length()>25 and p.use.length()>60 and p.find.length()>80 and p.acquire.length()>60,"Specific appearance, real game context and limitations "+id)
			var l:Dictionary=life[s.species_key]
			var expected={"species_key":s.species_key,"diet":s.diet,"maturity_days":l.maturity_days,"lifespan_days":l.max_age_days,"development_days":l.duration_days,"mode":l.mode,"timing_status":l.timing_status}
			ck(p.lifecycle==expected and p.simulation_domain==s.domain and p.simulation_management==s.management and p.simulation_forage_lane==s.forage_kind and p.source_reference_species_key==s.species_key,"Exact authoritative lifecycle/domain/forage "+id)
			if id in ["FAU-000029","FAU-000030","FAU-000031"]:
				var expected_stock:String="Deer meat (deer_meat)" if id=="FAU-000030" else "Rabbit meat (rabbit_meat)" if id=="FAU-000031" else "Boar meat (boar_meat)"
				ck(p.linked_resources==[expected_stock] and p.recipes.is_empty() and not p.used_in.is_empty() and not p.has("resource_id") and p.get("carcass_catalog_only")==true and p.observed.is_empty() and p.acquire.contains("currently eligible"),"Exact conditional catalog link, not direct available stock "+id)
			else:ck(p.linked_resources.is_empty() and p.recipes.is_empty() and p.used_in.is_empty() and not p.has("resource_id"),"No direct stock/recipe link "+id)
			if p.has("planning_species_reference_id"):
				ck(str(p.planning_species_reference_id).begins_with("FAU-") and str(p.planning_species_source_git_blob).length()==40,"Exact original wildlife planning reference "+id)
				wildlife_plan_count+=1
			if p.has("related_husbandry_plan_reference_id"):
				ck(str(p.related_husbandry_plan_reference_id).begins_with("DOM-") and p.find.contains("planning shelter") and p.use.contains("plan"),"Related husbandry planning reference remains non-authoritative "+id)
				husbandry_plan_count+=1
			if group=="JUV":
				ck(p.adult_id==adult and juv[id].adult_species_id==adult and p.profile_spawn_context=="lifecycle_age_visual","Dedicated same-species age model "+id)
				var selected:Dictionary=ecology.lifecycle.offspring_model_selection(s.species_key,"female")
				ck(selected.juvenile_visual_available and selected.model_id==id,"Actual lifecycle selects exact juvenile "+id)
				var expected_care:int=int(E.CARE_WINDOWS.get(s.species_key,0))
				ck(p.juvenile_care_window_game_days==expected_care and (expected_care!=0)==ecology.care_models.has(s.species_key),"Actual specialized mother-linked care scope "+id)
				juvenile_count+=1
			else:
				ck(anim.has(id) and p.animation_binding_ref.ends_with("/"+id),"Existing actual animation binding "+id)
				if s.management=="managed":
					ck(p.profile_spawn_context=="managed_receipt" and p.find.contains("Managed admission only") and p.acquire.contains("receipt"),"Managed not wild "+id)
					managed_count+=1
				elif s.management=="variant":
					ck(id=="PAN-000054" and p.profile_spawn_context=="seeded_boar_juvenile_variant" and p.find.contains("not an independent candidate"),"Wild boar seed substitution only")
					ck(ecology.lifecycle.offspring_model_selection("wild_29","female").model_id==id,"Actual wild boar juvenile selection")
				else:
					var water:String=water_for(s.domain);var sample:Dictionary={}
					if s.fictional:
						ck(p.profile_spawn_context=="fictional_native_rule" and p.fictional_habitat_profile_ids==s.habitat_profiles,"Exact fictional habitat profiles "+id)
						sample=fixture_sample(water,0 if water=="ocean" else 4,16,0,.8,int(s.habitat_profiles[0]))
					elif group=="FAU":
						var r:Array=rule_by_id[id];var kind:String=r[2];var biome:int=r[1][0]
						if water=="none" and s.domain=="amphibious" and kind=="fresh_or_near":water="freshwater lake"
						elif id in ["FAU-000072","FAU-000074"]:water="ocean"
						if water=="ocean" and 0 in r[1]:biome=0
						sample=fixture_sample(water,biome,(float(r[3])+float(r[4]))*.5,minf(0.0,float(r[5])),maxf(.8,float(r[6])))
						ck(p.profile_spawn_context=="native_rule" and p.habitat_rule_reference.ends_with(id),"Exact real wildlife rule "+id)
					else:
						ck(id in ["PAN-000034","PAN-000059","PAN-000060"],"Exact additional native category "+id)
						sample=fixture_sample(water,4,20,0,.8,1,1)
					fake.v=sample
					var candidates:Array[String]=ecology.native_candidates(0,0)
					ck(id in candidates,"Actual native rule admits suitable synthetic sample "+id)
					var no_managed:=true
					for m in managed:
						if m in candidates:no_managed=false
					ck(no_managed and not "PAN-000054" in candidates,"No domestic models or boar variant directly in candidates "+id)
					tested_native.append(id);native_count+=1
			ck(panel.open_profile(p),"Actual profile panel opens "+id)
			ck(panel.action_bar.get_child_count()==0,"Static animal profile has no spawn or inventory action "+id)
			ck(panel.body.text.contains(PlayerText.clean(p.description)) and panel.body.text.contains(PlayerText.clean(p.use)) and panel.body.text.contains(PlayerText.clean(p.find)) and panel.body.text.contains(PlayerText.clean(p.acquire)) and panel.body.text.contains(PlayerText.clean(p.status)) and not panel.body.text.contains(id) and panel.current.asset_id==id,"Actual complete visible profile text "+id)
			ck(profiles.cache_count()<=3,"Bounded group cache "+id)
			panel.close_profile();all_count+=1
	# Explicit strict thresholds verified through actual candidate function.
	fake.v=fixture_sample("none",4,20,0,.25);var c:Array[String]=ecology.native_candidates(0,0)
	ck(not "PAN-000034" in c and not "PAN-000060" in c,"Pollinator moisture threshold is strict")
	fake.v=fixture_sample("freshwater lake",4,20,0,.8,1,.4);c=ecology.native_candidates(0,0)
	ck(not "PAN-000059" in c,"River school depth threshold is strict")
	fake.v=fixture_sample("none",12,20,0,.8);c=ecology.native_candidates(0,0)
	ck(not "FAU-000099" in c,"Seahorse cannot spawn on a dry beach")
	fake.v=fixture_sample("ocean",0,20,0,.8,1,91);c=ecology.native_candidates(0,0)
	ck(not "FAU-000099" in c,"Seahorse shallow-water restriction")
	for id in ["FAU-000001","JUV-FAU-000009","PAN-000060"]:
		var observed=ViewSource.animal_observed({"life_stage":"juvenile" if id.begins_with("JUV-") else "adult","action":"rest","age_days":17,"health":900,"represented_count":2 if id=="PAN-000060" else 1})
		var live=profiles.inspect(id,"QA_INSTANCE",observed)
		ck(panel.open_profile(live) and panel.body.text.contains("Observed life stage") and panel.body.text.contains("Age (game days)\n17") and panel.body.text.contains("Activity\nrest") and not panel.body.text.contains("QA_INSTANCE") and panel.current.instance_id=="QA_INSTANCE","Actual observed projection displayed "+id)
		panel.close_profile()
		ck(profiles.inspect(id).observed.is_empty(),"Static catalog does not impersonate live observation "+id)
	ck(all_count==188 and native_count==123 and managed_count==32 and juvenile_count==32 and wildlife_plan_count==120 and husbandry_plan_count==36,"Exact unchanged scope and source reference coverage")
	print("ANIMAL_ASSET_PROFILE_CHECKS ",checks," failures=",failures," profiles=",all_count," native_candidate_profiles=",native_count," managed=",managed_count," dedicated_juvenile=",juvenile_count," parent_care=",ecology.care_models.size()," lookup=",rows.size()," cache=",profiles.cache_count())
	panel.queue_free();await process_frame
	quit(1 if failures else 0)
