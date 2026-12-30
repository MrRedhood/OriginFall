extends SceneTree
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Catalog=preload("res://production_catalog.gd")
const ProfilePanel=preload("res://game/scripts/asset_profile_panel.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const World=preload("res://game/scripts/virtual_world.gd")
var checks:=0
var failures:=0
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL "+label)
func _initialize()->void:call_deferred("run")
func run()->void:
	var profiles:=Profiles.new(Catalog.new())
	var rows:=profiles.reference_rows()
	check(rows.size()==4275,"All 4243 primary and 32 age appearances indexed")
	var citizens:=0
	for row in rows:
		var p:=profiles.definition(row[0])
		check(not p.is_empty() and p.name==row[1] and p.category==row[2] and not p.description.is_empty() and not p.use.is_empty() and not p.find.is_empty() and not p.acquire.is_empty(),"All guide fields "+row[0])
		if str(row[0]).begins_with("CIT-"):
			citizens+=1
			check(p.has("citizen_visual") and not p.has("resource_id") and p.acquire.contains("Not a crafted item"),"Citizen semantics")
	check(citizens==138 and profiles.cache_count()<=3,"Citizen profiles and bounded cache")
	var world:=World.new()
	world.configure_virtual(20261227)
	var session:=Session.new()
	check(session.configure(world),"Actual construction authority")
	profiles.construction_catalog=session.construction
	for d in session.construction.definitions():
		var p:=profiles.inspect(d.id)
		check(p.has("construction_requirements"),"Exact construction plan "+d.id)
		if not p.has("construction_requirements"):continue
		var hours:=0
		for stage in d.stages:hours+=int(stage.labor_hours)
		check(int(p.construction_requirements.labor_hours)==hours and p.construction_requirements.stages.size()==d.stages.size(),"Exact labor "+d.id)
		var text:=ProfilePanel.profile_text(p)
		check(text.contains("Construction requirements"),"Actual profile text "+d.id)
		if p.gameplay_connection.kind=="reference":
			check(p.get("construction_reference_only",false) and text.contains("reference estimate — no placement"),"Reference construction estimate is explicitly non-operational "+d.id)
		else:
			check(not p.get("construction_reference_only",false) and not text.contains("reference estimate — no placement"),"Actual operational plan retains construction requirements "+d.id)
	var p:=profiles.inspect("BLD-001301")
	check(p.has("construction_requirements") and ProfilePanel.profile_text(p).contains("person-hours"),"Real housing variant")
	check(profiles.inspect("CIT-SPC-000001-adolescent-female-01").recipes.is_empty(),"No fictional citizen recipe")
	print("COMPLETE_ASSET_GUIDE_QA checks=%d failures=%d profiles=%d citizens=%d"%[checks,failures,rows.size(),citizens])
	quit(1 if failures else 0)
