extends SceneTree
## Developer-only read-only source dependency snapshot. Does not create a
## settlement, load visual assets, award stock, or replace the city compiler.
const Catalog=preload("res://production_catalog.gd")
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const Binding=preload("res://game/scripts/gather_binding_catalog.gd")
const LEDGER="res://tests/fixtures/city_playability_manifest.json"

func _initialize()->void:call_deferred("run")

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=1:printerr("Usage: -- absolute-output.json");quit(1);return
	var catalog:=Catalog.new()
	if not catalog.valid:printerr("Invalid production catalog");quit(1);return
	var supply:=Supply.new(catalog)
	var routes:Dictionary={}
	for id in catalog.resource_ids():
		var dependencies:Array=[]
		for route in supply.source_routes(id,Binding.LATEST_REVISION,true):
			var entry:Dictionary={"kind":route.kind,"input_id":str(route.get("input_id",""))}
			if not entry.input_id.is_empty() and not catalog.has_resource(entry.input_id):
				printerr("Unknown route input: "+entry.input_id);quit(1);return
			if entry not in dependencies:dependencies.append(entry)
		routes[id]=dependencies
	var output:=FileAccess.open(args[0],FileAccess.WRITE)
	if output==null:printerr("Output unavailable");quit(1);return
	var report:Dictionary={"schema":1,"flora_revision":Binding.LATEST_REVISION,"catalog_sha256":catalog.digest,"ledger_sha256":FileAccess.get_sha256(LEDGER),"direct_routes":routes}
	output.store_string(JSON.stringify(report,"",true,true)+"\n")
	output.close()
	print("RECIPE_GAP_DEPENDENCIES resources=%d revision=%d"%[routes.size(),Binding.LATEST_REVISION])
	quit()
