extends SceneTree
const PlayerText=preload("res://game/scripts/player_readable_text.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Catalog=preload("res://production_catalog.gd")
const PanelView=preload("res://game/scripts/asset_profile_panel.gd")
var checked:=0
var failed:=0
func check(ok:bool,label:String)->void:
	checked+=1
	if not ok:failed+=1;push_error(label)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var c=Catalog.new()
	check(c.valid,"Valid authoritative production catalog")
	var p=Profiles.new(c)
	var panel=PanelView.new()
	root.add_child(panel)
	await process_frame
	var rows=p.reference_rows()
	var count_data:Dictionary=p.counts()
	check(rows.size()==int(count_data.primary_count)+int(count_data.age_variant_count) and rows.size()>=4074,"Complete lookup")
	var refs:Dictionary={}
	for row in rows:
		refs[row[0]]=row
	check(refs.size()==rows.size(),"Search IDs remain unique")
	var natural:={};var data=JSON.parse_string(FileAccess.get_file_as_string("res://data/natural_asset_bindings.json"))
	for row in data:natural[row.id]=row.path
	var enriched:=0;var active:=0;var resource_count:=0
	for group in ["PRS","TRN"]:
		var shard=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/asset_profiles/"+group+".json"))
		for id in shard.records:
			var number=int(str(id).get_slice("-",1))
			if group=="PRS" and number>117:continue
			var rec:Dictionary=p.inspect(id)
			check(not rec.is_empty() and rec.asset_id==id and rec.name==refs[id][1] and rec.category==refs[id][2] and rec.get("era","")==refs[id][3],"Exact retained identity "+id)
			check(rec.description!=str(rec.name)+" — "+str(rec.category).to_lower()+"." and rec.has("authoring_manifest") and rec.visual_lod_triangles.has("R0"),"Source-specific visual "+id)
			check(rec.acquire.length()>45 and rec.status.length()>50 and rec.find.length()>55,"Explicit limitations "+id)
			if rec.has("natural_binding_ref"):
				check(natural.has(id) and rec.status.contains("instance- and seed-dependent"),"Existing exact visual binding "+id)
				active+=1
			else:
				check(not natural.has(id),"No invented world binding "+id)
			if rec.has("resource_id"):
				check(id=="PRS-000087" and rec.resource_id=="ostrich_egg" and not c.resource("ostrich_egg").is_empty(),"Only exact pre-existing resource link")
				resource_count+=1
			else:
				check(rec.linked_resources.is_empty() and rec.recipes.is_empty() and rec.used_in.is_empty(),"No invented resource or recipe "+id)
			check(panel.open_profile(rec),"Actual profile panel opens "+id)
			check(panel.body.text.contains(PlayerText.clean(rec.description)) and panel.body.text.contains(PlayerText.clean(rec.acquire)) and panel.body.text.contains(PlayerText.clean(rec.status)) and not panel.body.text.contains(id) and panel.current.asset_id==id,"Actual profile body renders exact source-specific content "+id)
			check(p.cache_count()<=3,"Bounded asset shards "+id)
			panel.close_profile()
			enriched+=1
	check(enriched==137 and active==6 and resource_count==1,"Expected profile group counts")
	print("GEOLOGY_ASSET_PROFILE_CHECKS ",checked," failures=",failed," updated=",enriched," active_natural_bindings=",active," retained_resource_links=",resource_count," lookup=",rows.size())
	panel.queue_free()
	await process_frame
	quit(1 if failed else 0)
