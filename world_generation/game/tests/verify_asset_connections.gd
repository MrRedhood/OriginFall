extends SceneTree
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const World=preload("res://game/scripts/virtual_world.gd")
const CropFarm=preload("res://game/scripts/city_crop_farms.gd")
const Orchards=preload("res://game/scripts/city_orchards.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Roster=preload("res://game/scripts/v1_roster_policy.gd")
const Catalog=preload("res://production_catalog.gd")
const Housing=preload("res://game/scripts/city_housing_expansion.gd")
const Guide=preload("res://game/scripts/recipe_book_panel.gd")
var checks:=0
var failures:=0
func ck(ok:bool,message:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL "+message)
func _initialize()->void:call_deferred("run")
func run()->void:
	var catalog:=Catalog.new()
	var profiles:=Profiles.new(catalog)
	ck(not profiles._connections._loaded,"Connection index stays lazy until queried")
	var world:=World.new()
	ck(world.configure_virtual(20261230,1500000,7,15),"Actual virtual world configured")
	var session:=Session.new()
	ck(session.configure(world,catalog),"All current gameplay definitions configure")
	profiles.construction_catalog=session.construction
	var ecology:=Ecology.new()
	ck(ecology.initialize(world),"Actual revision2 ecology bound")
	profiles.bind_gameplay_scope(world,ecology,session.production)
	var refs:=profiles.reference_rows()
	ck(refs.size()==4275,"Exact original 4,243 primaries and 32 age variants")
	var counts:=profiles.connection_counts()
	var copy:=profiles.connection_counts();copy.build=-1
	ck(profiles.connection_counts()==counts,"Cached totals cannot mutate internal classification")
	var sum:=0
	for value in counts.values():sum+=int(value)
	ck(sum==refs.size() and counts.build>=500 and counts.living>100 and counts.stock>200 and counts.reference>0,"Every identity classified once; genuine bound assets not equated to full library")
	var seen:Dictionary={}
	for row in refs:
		var id:String=row[0];var kind:=profiles.connection_kind(id)
		ck(not seen.has(id) and kind in ["build","living","stock","reference","transport"],"Unique valid connection "+id)
		seen[id]=true
		if kind=="build":
			ck(not session.construction.definition(id).is_empty(),"Build connection owns real definition "+id)
			var reason:String=profiles._connections.details(id,{}).reason
			ck(reason.contains("owned materials and citizen labor") and reason.contains("OriginCoin is for trade only") and not reason.contains("budget"),"Trade-only construction description "+id)
	ck(profiles.cache_count()<=3,"Coverage scan does not load all rich profiles")
	ck(Housing.IDS.size()>=350 and profiles.connection_kind(Housing.IDS[0])=="build","Large measured housing expansion actually available")
	var home:Dictionary=profiles.inspect(Housing.IDS[0])
	ck(home.has("construction_requirements") and home.gameplay_connection.kind=="build","House blueprint connection actual requirements")
	var vehicle:Dictionary=profiles.inspect("VEH-000001")
	ck(vehicle.gameplay_connection.kind=="reference" and not vehicle.has("construction_requirements"),"Unimplemented vehicle not assigned fictional operation")
	var stock:Dictionary=profiles.inspect("EST-000003")
	ck(stock.gameplay_connection.kind=="stock" and "dry_firewood" in stock.gameplay_connection.resource_ids,"Canonical processed asset stock binding")
	ck(stock.gameplay_connection.owned_stock.size()==1 and int(stock.gameplay_connection.owned_stock[0].available_units)==0,"No invented initial stock")
	ck(profiles.inspect("CIT-SPC-000001-adolescent-female-01").gameplay_connection.kind=="living","Actual admitted citizen appearance")
	ck(profiles.inspect("FAU-000006").gameplay_connection.kind=="living","Existing selected wildlife model")
	ck(profiles.inspect("FAU-000001").gameplay_connection.kind=="reference","Unadmitted elephant does not become an entity")
	for id in Roster.REV2_MODELS.keys()+Roster.REV3_MODELS.keys()+Roster.REV4_MODELS.keys()+Roster.REV5_MODELS.keys()+Roster.REV6_MODELS.keys()+Roster.REV7_MODELS.keys():
		ck(profiles.inspect(id).gameplay_connection.kind=="living","Actual fresh roster admits "+str(id))
	ck(profiles.inspect("FAU-000116").gameplay_connection.kind=="living","Revision1 starfish retained")
	for crop in CropFarm.CROP_ASSETS:
		var id:String=CropFarm.CROP_ASSETS[crop]
		var link:Dictionary=profiles.inspect(id).gameplay_connection
		ck(link.kind=="living" and link.get("crop_resource_id")==crop,"Exact field-capable crop advertised as cultivation "+id)
	var orchard_species:=Orchards.for_revision(15)
	for orchard_id in orchard_species:
		var orchard:Dictionary=profiles.inspect(orchard_id).gameplay_connection
		ck(orchard.kind=="living" and orchard.get("orchard_resource_id")==orchard_species[orchard_id][0],"Exact perennial orchard advertised with propagation identity "+orchard_id)
	var guide:=Guide.new()
	root.add_child(guide);guide.asset_catalog=profiles;guide.bind(catalog);guide.bind_workshop(session.construction,session.production,func():return {})
	guide.open_asset_browser()
	ck(guide._filtered.size()==4275 and guide._all_assets.size()==4275,"Complete guide browses all original asset identities")
	var groups:Dictionary={}
	var seen_reference:=false
	var ordered:=true
	for row in guide._filtered:
		groups[row.category]=true
		if profiles.connection_kind(row.id)=="reference":seen_reference=true
		elif seen_reference:ordered=false
	ck(ordered and seen_reference and groups.size()==29,"All categories navigable; owner-connected entries before reference-only entries")
	for i in guide.list.item_count:
		var id:String=guide.list.get_item_metadata(i)
		var label:String=guide.list.get_item_text(i)
		ck(not label.contains(id) and label.contains(profiles._connections.KINDS[profiles.connection_kind(id)]) and guide.list.get_item_icon(i)!=null,"Visible card has actual connection status, a category icon and hidden exact identity")
	guide.connection_filter.select(1);guide.connection_filter.item_selected.emit(1)
	ck(guide._filtered.size()==counts.build and guide._filtered.all(func(r):return profiles.connection_kind(str(r.id))=="build"),"Playable blueprint filter reflects actual owner")
	guide.connection_filter.select(4);guide.connection_filter.item_selected.emit(4)
	ck(guide._filtered.size()==counts.reference,"Reference-only assets remain accessible")
	ck(guide.open_asset_reference(Housing.IDS[0]) and guide._asset_build_button.visible,"Direct blueprint review resets old filter")
	ck(guide.search.text.is_empty() and guide.selected_id==Housing.IDS[0] and not guide.detail.text.contains(Housing.IDS[0]),"Direct exact asset selection does not expose internal identity")
	var emitted:Array=[]
	guide.asset_build_requested.connect(func(id):emitted.append(id))
	guide._asset_build_button.pressed.emit()
	ck(emitted==[Housing.IDS[0]] and session.construction.instance_count(true)==0,"Review action does not place or grant stock")
	ck(guide.open_asset_reference("EST-000003") and guide._asset_resource_button.visible and not guide._asset_build_button.visible,"Exact stock link navigates to resource without granting ownership")
	guide._asset_resource_button.pressed.emit()
	ck(guide.mode.selected==0 and guide.selected_id=="dry_firewood" and guide.search.text.is_empty(),"Actual linked inventory resource navigation")
	ck(guide.open_asset_reference("VEH-000002") and guide._asset_build_button.visible and guide._asset_build_button.text=="Open logistics","Real carrier guide links to logistics")
	var carriers:Array=[]
	guide.asset_transport_requested.connect(func(id):carriers.append(id))
	guide._asset_build_button.pressed.emit()
	ck(carriers==["VEH-000002"] and session.haul==null,"Review does not assemble or spawn a carrier before founding")
	ck(profiles.cache_count()<=3,"Bounded detailed profile loading through UI")
	print("ASSET_CONNECTIONS_QA checks=%d failures=%d counts=%s"%[checks,failures,JSON.stringify(counts)])
	guide.queue_free();await process_frame;quit(1 if failures else 0)
