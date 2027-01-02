extends SceneTree
const PlayerText=preload("res://game/scripts/player_readable_text.gd")
const C=preload("res://production_catalog.gd")
const P=preload("res://game/scripts/asset_profiles.gd")
const ProfilePanel=preload("res://game/scripts/asset_profile_panel.gd")
func _initialize()->void:
	var catalog=C.new();assert(catalog.valid,catalog.errors)
	var profiles=P.new(catalog);var rows=profiles.reference_rows();assert(rows.size()==int(profiles.counts().primary_count)+int(profiles.counts().age_variant_count))
	var linked:=0;var tested:=0;var appended:=0;var references:=0;var host_count:=0;var max_cache:=0
	for group in ["WEA","PMC","PTE","PVT","PST"]:
		var shard=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/asset_profiles/"+group+".json"));assert(shard.records is Dictionary)
		for key in shard.records:
			var number=int(str(key).get_slice("-",1))
			if group=="WEA" and number==22:continue
			if group=="PMC" and number>=96 and number<=135:continue
			var p=profiles.inspect(key);assert(not p.is_empty());var text=ProfilePanel.profile_text(p);assert(text.contains(PlayerText.clean(p.description)) and text.contains(PlayerText.clean(p.acquire)) and not text.contains(key) and p.asset_id==key);assert(p.description!=p.name+" — "+str(p.category).to_lower()+".")
			if p.has("resource_id"):
				var rid:String=p.resource_id
				if group not in ["WEA","PMC"] or not catalog.has_resource(rid) or p.linked_resources!=[catalog.resource_name(rid)+" ("+rid+")"] or p.staged_recipe_links!=["prepare_"+rid] or not catalog.recipe("prepare_"+rid).outputs.has(rid) or p.recipes!=profiles.recipe_lines(rid) or p.recipes.is_empty():
					push_error("Invalid civilian stock binding "+key);quit(1);return
				linked+=1
			else:assert(not p.has("resource_id") and p.linked_resources.is_empty() and p.recipes.is_empty() and p.used_in.is_empty())
			if p.has("reference_workstation_catalog_recipe_ids"):
				var host=str(p.reference_workstation_id);assert(not catalog.workstation(host).is_empty());host_count+=1
				for rid in p.reference_workstation_catalog_recipe_ids:
					var r=catalog.recipe(rid);assert(not r.is_empty() and r.workstation==host);references+=1
			if group=="WEA":assert(p.rig_fit_status=="unverified" and p.mobile_mesh_parts.size()>0)
			max_cache=maxi(max_cache,profiles.cache_count());assert(max_cache<=3)
			if group=="PMC" and number>=221:
				assert(number<=256 and str(p.category) in ["Civilian profession equipment reference","Civilian magic research equipment reference"])
				appended+=1
			else:tested+=1
	assert(linked==43 and tested==338 and appended==36 and host_count==4 and references==44)
	print("CIVILIAN_PROFILE_GODOT_PASS ",tested," original source-specific profiles + ",appended," new checked equipment references; ",host_count," exact host-only station links with ",references," catalog recipe references; 43 exact inventory bindings; ",rows.size()," lookup rows; max ",max_cache," shards")
	quit(0)
