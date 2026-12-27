extends SceneTree
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const ProfilePanel=preload("res://game/scripts/asset_profile_panel.gd")
const Catalog=preload("res://production_catalog.gd")
var checks:=0
var failures:=0
func check(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)
func _initialize():
	call_deferred("_test")
func _test():
	var catalog:=Catalog.new()
	check(catalog.valid and catalog.list_recipes().size()==457,"Existing exact catalog")
	var profiles:=Profiles.new(catalog)
	var ids=JSON.parse_string(FileAccess.get_file_as_string("res://new_ids.json"))
	var panel=ProfilePanel.new();root.add_child(panel)
	await process_frame
	var rows:=profiles.reference_rows()
	check(rows.size()==4058,"4011 existing +15 primary +32 age variant exact lookup")
	var seen:Dictionary={}
	for row in rows:
		if row[0] in ids:
			seen[row[0]]=true
	check(seen.size()==15,"All 15 exact added reference IDs unique")
	for id in ids:
		var result:Dictionary=profiles.inspect(id)
		check(result.asset_id==id and result.source_reference_id==id,"Exact profile ID "+id)
		check(not result.has("resource_id") and result.linked_resources.is_empty() and result.recipes.is_empty() and result.used_in.is_empty(),"No invented recipe/stock "+id)
		check(panel.open_profile(result) and panel.title_label.text==result.name and panel.body.text.contains(result.description),"Actual panel visual profile "+id)
		check(panel.icon.visible and panel.icon.texture is AtlasTexture and panel.icon.texture.get_size()==Vector2(128,128),"Actual icon materialized "+id)
		check(panel.action_bar.get_child_count()==0,"No UI gameplay action "+id)
		var t:AtlasTexture=panel.icon.texture
		var img:Image=t.atlas.get_image().get_region(Rect2i(t.region))
		var alpha:=false
		for y in range(0,img.get_height(),4):
			for x in range(0,img.get_width(),4):
				if img.get_pixel(x,y).a>.5:alpha=true
		check(alpha,"Actual atlas region has rendered object "+id)
		result.name="tampered"
		check(profiles.definition(id).name==panel.title_label.text,"Copy-only provider "+id)
	check(profiles.cache_count()<=3 and panel.visuals._cache.size()==1,"Bounded profile/icon caches")
	panel.queue_free()
	await process_frame
	print("CIVILIAN_PROP_PROFILE_QA checks=",checks," failures=",failures," assets=",ids.size()," refs=",rows.size())
	quit(1 if failures else 0)
