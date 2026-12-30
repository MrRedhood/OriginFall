extends "res://game/tests/verify_construction.gd"
const Nonbuilding=preload("res://game/scripts/city_nonbuilding_assets.gd")
const Industry=preload("res://game/scripts/city_industry_catalog.gd")
const Base:="res://game/data/asset_profiles/"

func load_group(group:String)->Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(Base+group+".json")).records

func run()->void:
	catalog=Catalog.new();check(catalog.valid,"Canonical production catalog valid")
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	def_data=Industry.expand(def_data)
	var world:=FixtureWorld.new();var stock:=Production.new(catalog);var owner=make(world,stock,0,8)
	var totals:Dictionary={"catalog_only":0,"stock_ledger_linked":0}
	var assets:=0;var links:=0;var supported:=0
	for group in Nonbuilding.GROUPS:
		var entries:=load_group(group)
		var valid:=true
		for id in entries:
			var row:Dictionary=Nonbuilding.coverage(str(id),entries[id],catalog,owner)
			valid=valid and row.asset_id==id and totals.has(row.status) and ((row.status=="stock_ledger_linked")==not row.resource_ids.is_empty())
			if not valid:break
			totals[row.status]+=1;assets+=1;links+=row.resource_ids.size()
			if not row.supported_recipe_ids.is_empty():supported+=1
			for rid in row.resource_ids:
				valid=valid and catalog.has_resource(rid) and (entries[id].get("resource_id")==rid or rid in entries[id].get("visual_alias_resources",[]))
			for rid in row.supported_recipe_ids:
				valid=valid and rid in row.catalog_producer_ids and not catalog.recipe(rid).is_empty()
			if row.status=="catalog_only":valid=valid and Nonbuilding.owned_rows(str(id),entries[id],catalog,stock).is_empty()
		check(valid,"Every exact "+group+" profile receives truthful bounded coverage ("+str(entries.size())+" records)")
	check(assets==1495,"Full nonbuilding scope accounted once: "+str(assets))
	check(totals.stock_ledger_linked==367 and totals.catalog_only==1128,"367 exact stock-linked, 1128 catalog-only records: "+str(totals))
	check(links==373,"Explicit shared-appearance aliases only; no fuzzy links")
	check(supported>0,"Actual construction-compatible producer recipes detected")
	var material:=load_group("PRS")
	var ingot:Dictionary=Nonbuilding.coverage("PRS-000182",material["PRS-000182"],catalog,owner)
	check(ingot.resource_ids==["copper_ingot"],"Generic metal icon never invents 13 alternative stock bindings")
	var food:=load_group("PFS")
	var shared:Dictionary=Nonbuilding.coverage("PFS-000072",food["PFS-000072"],catalog,owner)
	check(shared.resource_ids==["dried_fruit","camp_dried_wild_forage"],"Exact documented separate shared-appearance stock alias")
	check(shared.catalog_producer_ids.has("camp_dry_wild_pear") and shared.supported_recipe_ids.has("camp_dry_wild_pear"),"Exact actual hearth recipe available as distinct stock route")
	check(not Nonbuilding.coverage("PFS-000072",food["PFS-000072"],catalog).supported_recipe_ids.has("camp_dry_wild_pear"),"No construction authority, no operation claim")
	var wearable:Dictionary=Nonbuilding.coverage("WEA-000013",load_group("WEA")["WEA-000013"],catalog,owner)
	check(wearable.status=="catalog_only" and "equipping" in wearable.reason,"Clothing art never grants equipment")
	var vehicle:Dictionary=Nonbuilding.coverage("VEH-000001",load_group("VEH")["VEH-000001"],catalog,owner)
	check(vehicle.status=="catalog_only" and "travel" in vehicle.reason,"Vehicle art never claims travel")
	var fake:Dictionary={"resource_id":"not-a-real-resource","visual_alias_resources":["also-invalid"]}
	check(Nonbuilding.resource_ids("VEH-000001",fake,catalog).is_empty(),"Malformed/unrecognized resource references fail closed")

	# Real ownership projection never credits or modifies stock. Shares one
	# stock object with actual construction and its canonical workshop jobs.
	var est:=load_group("EST")
	var id:="EST-000003";var profile:Dictionary=est[id]
	check(Nonbuilding.owned_rows(id,profile,catalog,stock)[0].available_units==0,"Zero stock means zero, not free model")
	check(stock.credit_external("green_firewood",5,"fixture:green-firewood"),"Own real finite inputs")
	var d:Dictionary=owner.definition("BLD-000132")
	add_materials(stock,d,"actual-firewood-station",12)
	var planned:Dictionary=owner.place("BLD-000132",0,100.0/world.radius,0,d.techs,false,"Stone Age")
	check(planned.ok,"Genuine firewood shelter construction "+str(planned.get("reason","")))
	if planned.ok:
		check(owner.set_crew(planned.instance.id,7).ok,"Actual construction crew")
		for day in range(1,15):
			check(advance(owner,day,1024,true),"Complete authoritative calendar day")
			if owner.is_operational(planned.instance.id):break
		check(owner.is_operational(planned.instance.id),"Genuine operational workplace")
		var techs:Array=d.techs.duplicate();techs.append("wood.drying")
		var job:Dictionary=owner.start_recipe(planned.instance.id,"shelter_dry_firewood_small",techs,"Stone Age",1)
		check(job.ok,"Submit actual supported production job")
		if job.ok:
			check(advance(owner,owner.current_day()+2,1024,true),"Complete actual elapsed workshop labor")
			check(Nonbuilding.owned_rows(id,profile,catalog,stock)[0].available_units==3,"Asset profile reflects exact real production yield")
			var before:Dictionary=stock.snapshot()
			for i in 10:Nonbuilding.owned_rows(id,profile,catalog,stock)
			check(stock.snapshot()==before,"Repeated stock inspections non-mutating")
			check(stock.reserve_inputs({"dry_firewood":2},"fixture:reserve"),"Genuine input escrow")
			check(Nonbuilding.owned_rows(id,profile,catalog,stock)[0].available_units==1,"Available stock excludes actual reserved units")
			check(stock.release_reservation("fixture:reserve"),"Release same escrow")
			check(Nonbuilding.owned_rows(id,profile,catalog,stock)[0].available_units==3,"Released stock reappears accurately")
			check(stock.audit().valid,"No invented resources or conservation loss")
	# Identical art may depict two inventory identities but quantities remain separate.
	check(stock.credit_external("dried_fruit",2,"fixture:dried-fruit") and stock.credit_external("camp_dried_wild_forage",7,"fixture:wild-forage"),"Independent exact IDs and quantities")
	var row:=Nonbuilding.owned_rows("PFS-000072",food["PFS-000072"],catalog,stock)
	check(row.size()==2 and row[0].available_units==2 and row[1].available_units==7,"Shared stock art does not merge inventory ownership")
	check(Nonbuilding.owned_rows(id,profile,catalog,null).is_empty(),"No active world gives reference only")
	print("CITY_NONBUILDING_ASSET_QA checks=%d failures=%d assets=%d stock_linked=%d catalog_only=%d links=%d supported_producer_assets=%d"%[tested,failed,assets,totals.stock_ledger_linked,totals.catalog_only,links,supported])
	quit(1 if failed else 0)
