extends SceneTree
## Owner-backed guide text may differ from immutable authored catalog data,
## but must not authorize an unsupported effect or mutate any owner state.
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const GuidePanel=preload("res://game/scripts/asset_profile_panel.gd")
const Catalog=preload("res://production_catalog.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const World=preload("res://game/scripts/virtual_world.gd")
const Stores=preload("res://game/scripts/city_storage_catalog.gd")
const House=preload("res://game/scripts/city_housing_expansion.gd")
const Coordinates=preload("res://game/scripts/virtual_world_coordinates.gd")
const ICE:="BLD-000029"
var checks:=0
var failures:=0
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL "+label)
	else:print("PASS "+label)
func _initialize()->void:call_deferred("run")
func run()->void:
	var catalog:=Catalog.new()
	var profiles:=Profiles.new(catalog)
	var ids:Array=Stores.AUX_STORES.keys();ids.append(House.AUX_HOUSE)
	var raw:Dictionary={}
	for id in ids:
		raw[id]=profiles.definition(id)
		check(not raw[id].is_empty(),"Original static asset identity "+id)
	var v1:=World.new();var legacy:=Session.new(true)
	check(v1.configure_virtual(20261230,Coordinates.LEGACY_SIDE_M) and legacy.configure(v1) and not legacy.construction.tile_placement_enabled(),"Actual legacy virtual world and owner")
	profiles.construction_catalog=legacy.construction;profiles.bind_gameplay_scope(v1,null,legacy.production)
	for id in ids:
		check(profiles.definition(id)==raw[id],"Legacy static authored guide preserved "+id)
		var p:=profiles.inspect(id)
		check(p.gameplay_connection.kind=="reference" and not p.has("construction_requirements"),"Legacy unavailable owner not upgraded in guide "+id)
	var w:=World.new();var s:=Session.new()
	check(w.configure_virtual(20261230) and s.configure(w) and s.construction.tile_placement_enabled(),"Actual current V2 owner and research catalog")
	profiles.construction_catalog=s.construction;profiles.bind_gameplay_scope(w,null,s.production)
	var before:Dictionary=s.construction.snapshot();var stock:Dictionary=s.production.snapshot()
	for id in ids:
		var actual:Dictionary=s.construction.definition(id)
		var p:=profiles.inspect(id);var req:Dictionary=p.construction_requirements
		var text:=GuidePanel.profile_text(p)
		var role:="shelter" if id==House.AUX_HOUSE else "storage"
		var capacity:int=s.construction.housing_capacity_for_definition(id) if id==House.AUX_HOUSE else Stores.aux_capacity(id)
		check(actual.role=="exterior" and actual.capacity==0,"Original historical saved row unchanged "+id)
		check(req.role==role and req.capacity==capacity and text.contains("Verified building role\n"+role),"Exact effective owner role/capacity "+id)
		check(p.gameplay_connection.kind=="build" and p.gameplay_connection.reason.contains(role) and not p.gameplay_connection.reason.contains("OriginCoin budget"),"Guide connection agrees with real role and materials-only construction "+id)
		check(p.status.contains("unchanged") and p.acquire.to_lower().contains("materials") and p.acquire.to_lower().contains("labor") and not p.get("construction_reference_only",false),"Guide's status/acquire wording and scope "+id)
		var sum_hours:=0
		for stage in actual.stages:sum_hours+=int(stage.labor_hours)
		check(req.labor_hours==sum_hours and req.stages.size()==actual.stages.size() and req.era==actual.era and req.tile_footprint=="%d × %d tiles"%[int(actual.site_width_m),int(actual.site_depth_m)],"Original paid requirements intact "+id)
		check(not str(p.get("research_family","")).is_empty(),"Original research gate visible "+id)
		if id==House.AUX_HOUSE:
			check(text.contains("Housing capacity\n5 residents") and p.use.contains("no automatic farming") and not p.use.contains("No production or service effects"),"Actual farmhouse scope and capacity")
		else:
			var lot:int=Stores.aux_lot(id)
			check(req.get("storage_lot_capacity",-1)==lot and p.description.contains("%d abstract stock units"%capacity) and p.description.contains("%d units per lot"%lot),"Exact owner finite capacity and lot "+id)
			check(p.use.begins_with(Stores.aux_notes(id)) and p.use.contains("retrieve the exact lot"),"Signed-off actual custody limits "+id)
			for resource in Stores.aux_resources(id):
				check(p.use.contains(catalog.resource_name(resource)+" ("+resource+")"),"Exact named approved resource "+id+"/"+resource)
	var known:=profiles.inspect(ICE)
	check(known.gameplay_connection.kind=="reference" and known.construction_reference_only and GuidePanel.profile_text(known).contains("reference estimate — no placement") and not known.construction_requirements.has("storage_lot_capacity"),"Unsupported Ice House stays reference-only")
	check(s.construction.snapshot()==before and s.production.snapshot()==stock,"Guide never changes actual construction or stock")
	profiles.construction_catalog=null;profiles.bind_gameplay_scope(null,null,null)
	for id in ids:check(profiles.definition(id)==raw[id],"No sticky current-world effect or cached catalog mutation "+id)
	print("AUX_ASSET_GUIDE_QA checks=",checks," failures=",failures);quit(int(failures>0))
