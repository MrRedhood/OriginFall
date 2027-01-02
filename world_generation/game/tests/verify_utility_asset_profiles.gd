extends SceneTree
const PlayerText=preload("res://game/scripts/player_readable_text.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Catalog=preload("res://production_catalog.gd")
const PanelView=preload("res://game/scripts/asset_profile_panel.gd")
var checks:=0
var failures:=0
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var c=Catalog.new()
	check(c.valid,"Authoritative production catalog valid")
	var p=Profiles.new(c)
	var panel=PanelView.new();root.add_child(panel);await process_frame
	var rows=p.reference_rows()
	var counts:Dictionary=p.counts()
	check(rows.size()==int(counts.primary_count)+int(counts.age_variant_count) and rows.size()>=4074,"Exact complete current reference rows")
	var refs:Dictionary={}
	for row in rows:refs[row[0]]=row
	check(refs.size()==rows.size(),"All lookup IDs unique")
	var changed:=0;var existing_appliances:=0
	var expected={"INF":56,"WTR":39,"ENG":26,"LGT":62,"HUT":30}
	for group in expected:
		var shard=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/asset_profiles/"+group+".json"))
		var group_count:=0
		for id in shard.records:
			var row:Dictionary=p.inspect(id)
			if group=="HUT" and not row.has("verified_visual_git_blob"):
				# Existing closed-appliance source-specific profiles must be preserved.
				check(row.description!=row.name+" — "+str(row.category).to_lower()+".","Existing appliance profile intact "+id)
				check(row.has("source_reference_id"),"Existing appliance exact provenance "+id)
				existing_appliances+=1
				continue
			check(row.asset_id==id and row.name==refs[id][1] and row.category==refs[id][2] and row.get("era","")==refs[id][3],"Exact unchanged reference identity "+id)
			check(row.description!=row.name+" — "+str(row.category).to_lower()+".","Source-specific description "+id)
			check(row.source_reference_id==id and row.design_source.ends_with(".md.gz") and str(row.design_source_git_blob).length()==40 and str(row.source_status_git_blob).length()==40,"Exact canonical/status evidence "+id)
			check(row.verified_visual_path.ends_with(".glb") and str(row.verified_visual_git_blob).length()==40 and row.verified_lod_tiers.has("R0"),"Verified historical visual evidence "+id)
			check(row.acquire.length()>50 and row.status.length()>60 and row.find.length()>70,"Specific context and honest limits "+id)
			if id in ["HUT-000018","HUT-000019","HUT-000029","HUT-000037"]:
				var rid:String=row.resource_id
				check(c.has_resource(rid) and row.linked_resources==[c.resource_name(rid)+" ("+rid+")"] and row.staged_recipe_links==["prepare_"+rid] and c.recipe("prepare_"+rid).outputs.has(rid) and row.recipes==p.recipe_lines(rid) and not row.recipes.is_empty(),"Exact household stock and output "+id)
			else:check(not row.has("resource_id") and row.linked_resources.is_empty() and row.recipes.is_empty() and row.used_in.is_empty(),"No new inventory or recipe links "+id)
			check(panel.open_profile(row),"Actual profile panel opens "+id)
			check(panel.body.text.contains(PlayerText.clean(row.description)) and panel.body.text.contains(PlayerText.clean(row.use)) and panel.body.text.contains(PlayerText.clean(row.find)) and panel.body.text.contains(PlayerText.clean(row.acquire)) and panel.body.text.contains(PlayerText.clean(row.status)) and not panel.body.text.contains(id) and panel.current.asset_id==id,"All source-specific panel text "+id)
			check(p.cache_count()<=3,"Profile cache bounded "+id)
			panel.close_profile()
			group_count+=1;changed+=1
		check(group_count==expected[group],"Expected group count "+group)
	check(changed==213 and existing_appliances==10,"Exact changes and untouched appliances")
	print("UTILITY_ASSET_PROFILE_CHECKS ",checks," failures=",failures," updated=",changed," untouched_existing_appliances=",existing_appliances," lookup=",rows.size()," cache=",p.cache_count())
	panel.queue_free();await process_frame
	quit(1 if failures else 0)
