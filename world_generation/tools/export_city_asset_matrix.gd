extends SceneTree
## Development-only exact connectivity audit; no 3D resources are loaded.
## Run: godot --headless --path . --script res://tools/export_city_asset_matrix.gd -- --output=/tmp/city-asset-matrix.json
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Catalog=preload("res://production_catalog.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const World=preload("res://game/scripts/virtual_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var path:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--output="):path=arg.trim_prefix("--output=")
	if path.is_empty():printerr("Specify --output=FILE");quit(1);return
	var world:=World.new()
	var catalog:=Catalog.new()
	var session:=Session.new()
	var ecology:=Ecology.new()
	# Explicit current audit scope, deliberately not a historical-save migration.
	if not world.configure_virtual(20261230,1500000,6,14) or not catalog.valid or not session.configure(world,catalog) or not ecology.initialize(world):
		printerr("Current world/catalog did not configure");quit(1);return
	var profiles:=Profiles.new(catalog)
	profiles.construction_catalog=session.construction
	profiles.bind_gameplay_scope(world,ecology,session.production)
	var totals:=profiles.connection_counts()
	var rows:Dictionary={}
	var groups:Dictionary={}
	for entry in profiles.reference_rows():
		var id:String=str(entry[0]);var family:=id.get_slice("-",0)
		var status:=profiles.connection_kind(id)
		if rows.has(id) or not totals.has(status):printerr("Duplicate or invalid "+id);quit(1);return
		rows[id]=status
		if not groups.has(family):groups[family]={}
		groups[family][status]=int(groups[family].get(status,0))+1
	if rows.size()!=4275 or profiles.cache_count()>3:printerr("Invalid coverage or eager profiles");quit(1);return
	var payload:Dictionary={"schema":1,"seed":str(world.world_seed),"virtual_contract":world.virtual_contract(),"flora_revision":world.flora_revision(),"fauna_revision":world.fauna_revision(),"total_visual_ids":rows.size(),"construction_definitions":session.construction.definitions().size(),"totals":totals,"status_by_family":groups,"asset_status":rows}
	var file:=FileAccess.open(path,FileAccess.WRITE)
	if file==null:printerr("Could not write audit");quit(1);return
	file.store_string(JSON.stringify(payload,"",true,true)+"\n");file.close()
	print("CITY_ASSET_MATRIX "+JSON.stringify({"totals":totals,"families":groups}))
	quit()
