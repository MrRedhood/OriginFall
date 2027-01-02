extends SceneTree
const PlayerText=preload("res://game/scripts/player_readable_text.gd")
const C=preload("res://production_catalog.gd")
const P=preload("res://game/scripts/asset_profiles.gd")
const ProfilePanel=preload("res://game/scripts/asset_profile_panel.gd")
func _initialize()->void:
	var catalog=C.new();assert(catalog.valid,catalog.errors)
	var profiles=P.new(catalog);var rows=profiles.reference_rows();assert(rows.size()==int(profiles.counts().primary_count)+int(profiles.counts().age_variant_count))
	var tested:=0;var linked:=0;var missing:=0;var recipe_checked:=0;var visual_alias_count:=0;var ration_count:=0;var seed_stocks:=0;var wild_feather_stock:=0
	for group in ["PFD","PFS","PRS","APE"]:
		var shard=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/asset_profiles/"+group+".json"));assert(shard.records is Dictionary)
		for key in shard.records:
			if group=="PRS" and int(str(key).get_slice("-",1))<118:continue
			var p=profiles.inspect(key);assert(not p.is_empty());var text=ProfilePanel.profile_text(p);assert(text.contains(PlayerText.clean(p.description)) and text.contains(PlayerText.clean(p.acquire)) and not text.contains(key) and p.asset_id==key);assert(profiles.cache_count()<=3)
			if p.has("resource_id"):
				assert(catalog.has_resource(p.resource_id));assert(p.linked_resources.size()>=1);linked+=1
				for rid in p.get("staged_recipe_links",[]):
					var r=catalog.recipe(rid);assert(not r.is_empty() and (r.inputs.has(p.resource_id) or r.outputs.has(p.resource_id)));recipe_checked+=1
				var expected_count:=catalog.recipes_for_output(p.resource_id).size()
				var aliases:Array=p.get("visual_alias_resources",[])
				if key=="PFS-000072":
					assert(p.resource_id=="dried_fruit" and aliases==["camp_dried_wild_forage"] and p.description.contains("visual reuse"))
					assert(p.linked_resources.size()==2 and p.linked_resources.any(func(line):return str(line).ends_with("(camp_dried_wild_forage)")))
				elif key=="PFS-000025":
					assert(p.resource_id=="cocoa_bean" and aliases==["cacao_bean"] and p.linked_resources.size()==2)
				else:assert(aliases.is_empty())
				for alias in aliases:
					assert(catalog.has_resource(alias))
					var recipes:Array=catalog.recipes_for_output(alias)
					var actual_ids:Array=[]
					for recipe in recipes:actual_ids.append(recipe.id)
					actual_ids.sort()
					if key=="PFS-000072":
						var expected_ids=["camp_dry_wild_pear","camp_dry_blackberry","camp_dry_raspberry","camp_dry_wild_strawberry","camp_dry_blueberry","camp_dry_bilberry","camp_dry_lingonberry","camp_dry_cloudberry","camp_dry_mulberry","camp_dry_wild_fig","camp_dry_tamarind_pod","camp_dry_passion_fruit","camp_dry_sloe"]
						expected_ids.sort()
						assert(actual_ids==expected_ids)
					elif key=="PFS-000025":assert(actual_ids==["open_cacao_pod_stock"])
					var all_alias_ids:Array=[]
					for candidate in catalog.list_recipes():
						if candidate.inputs.has(alias) or candidate.outputs.has(alias):all_alias_ids.append(candidate.id)
					assert(p.staged_alias_recipe_links.get(alias)==all_alias_ids)
					for rid in all_alias_ids:
						var q=catalog.recipe(rid);assert(q.inputs.has(alias) or q.outputs.has(alias));recipe_checked+=1
					for recipe in recipes:
						assert(p.recipes.any(func(line):return str(line).contains(recipe.name)))
					expected_count+=recipes.size();visual_alias_count+=1
				if key=="PFS-000104":
					assert(p.resource_id=="camp_fruit_nut_ration" and aliases.is_empty() and p.linked_resources.size()==1)
					assert(expected_count==9 and p.staged_recipe_links==["camp_prepare_dried_fruit_nut_ration","camp_prepare_fresh_fruit_nut_ration","camp_ration_walnut","camp_ration_hickory_nut","camp_ration_pecan","forage_hut_pack_hazelnut","forage_hut_pack_walnut","forage_hut_pack_brazil_nut","forage_hut_pack_macadamia_nut"] and p.find.contains("BLD-000130"))
					assert(p.linked_resources[0].ends_with("(camp_fruit_nut_ration)"))
					ration_count+=1
				if key in ["PRS-000201","PRS-000202"]:
					var expected_resource:String="nettle_seed" if key=="PRS-000201" else "plantain_herb_seed"
					var expected_source:String="PLT-000042" if key=="PRS-000201" else "PLT-000061"
					assert(p.resource_id==expected_resource and p.linked_resources.size()==1 and p.linked_resources[0].ends_with("("+expected_resource+")"))
					assert(p.get("source_plant_id","")==expected_source and p.find.contains(expected_source))
					assert(aliases.is_empty() and p.staged_recipe_links.is_empty() and expected_count==0)
					seed_stocks+=1
				if key=="PRS-000203":
					assert(p.resource_id=="wild_bird_feather" and p.linked_resources.size()==1 and p.linked_resources[0].ends_with("(wild_bird_feather)"))
					assert(p.acquire.contains("naturally shed") and p.use.contains("not an edible") and aliases.is_empty() and p.staged_recipe_links.is_empty() and expected_count==0)
					wild_feather_stock+=1
				assert(p.recipes.size()==expected_count)
			elif key=="PFS-000064":
				var aliases:Array=p.visual_alias_resources
				assert(not catalog.has_resource("wheat_bran") and aliases==["bread_wheat_bran","durum_wheat_bran","einkorn_wheat_bran","emmer_wheat_bran","spelt_wheat_bran"] and p.linked_resources.size()==5)
				var expected_count:=0
				for alias in aliases:
					assert(catalog.has_resource(alias))
					var all_alias_ids:Array=[]
					for candidate in catalog.list_recipes():
						if candidate.inputs.has(alias) or candidate.outputs.has(alias):all_alias_ids.append(candidate.id)
					assert(p.staged_alias_recipe_links.get(alias)==all_alias_ids)
					for rid in all_alias_ids:
						var q=catalog.recipe(rid);assert(q.inputs.has(alias) or q.outputs.has(alias));recipe_checked+=1
					var producers:Array=catalog.recipes_for_output(alias)
					assert(producers.size()>=1)
					for recipe in producers:assert(p.recipes.any(func(line):return str(line).contains(recipe.name)))
					expected_count+=producers.size();visual_alias_count+=1
				assert(p.recipes.size()==expected_count)
				linked+=1
			else:
				assert(p.linked_resources.is_empty() and p.recipes.is_empty());missing+=1
			tested+=1
	assert(tested==535 and linked==300 and missing==235 and visual_alias_count==7 and ration_count==1 and seed_stocks==2 and wild_feather_stock==1)
	print("FOOD_STOCK_PROFILES_GODOT_PASS ",tested," profiles; ",linked," exact resource-backed; ",missing," explicit no canonical link; ",recipe_checked," exact input/output recipe relations; ",rows.size()," search rows; max three profile shards")
	quit(0)
