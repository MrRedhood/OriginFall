extends SceneTree
const C=preload("res://production_catalog.gd")
const P=preload("res://game/scripts/asset_profiles.gd")
const ProfilePanel=preload("res://game/scripts/asset_profile_panel.gd")
func _initialize()->void:
	var catalog=C.new();assert(catalog.valid,catalog.errors)
	var profiles=P.new(catalog);var rows=profiles.reference_rows();assert(rows.size()==int(profiles.counts().primary_count)+int(profiles.counts().age_variant_count))
	var tested:=0;var linked:=0;var missing:=0;var recipe_checked:=0
	for group in ["PFD","PFS","PRS","APE"]:
		var shard=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/asset_profiles/"+group+".json"));assert(shard.records is Dictionary)
		for key in shard.records:
			if group=="PRS" and int(str(key).get_slice("-",1))<118:continue
			var p=profiles.inspect(key);assert(not p.is_empty());var text=ProfilePanel.profile_text(p);assert(text.contains(p.description) and text.contains(p.acquire) and text.contains(key));assert(profiles.cache_count()<=3)
			if p.has("resource_id"):
				assert(catalog.has_resource(p.resource_id));assert(p.linked_resources.size()>=1);linked+=1
				for rid in p.get("staged_recipe_links",[]):
					var r=catalog.recipe(rid);assert(not r.is_empty() and (r.inputs.has(p.resource_id) or r.outputs.has(p.resource_id)));recipe_checked+=1
				assert(p.recipes.size()==catalog.recipes_for_output(p.resource_id).size())
			else:
				assert(p.linked_resources.is_empty() and p.recipes.is_empty());missing+=1
			tested+=1
	assert(tested==531 and linked==201 and missing==330)
	print("FOOD_STOCK_PROFILES_GODOT_PASS ",tested," profiles; ",linked," exact resource-backed; ",missing," explicit no canonical link; ",recipe_checked," exact input/output recipe relations; ",rows.size()," search rows; max three profile shards")
	quit(0)
