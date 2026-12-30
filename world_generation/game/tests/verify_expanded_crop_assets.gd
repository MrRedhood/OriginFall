extends "res://game/tests/verify_city_crop_farms.gd"
const VWorld=preload("res://game/scripts/virtual_world.gd")
const Sites=preload("res://game/scripts/wild_seed_sites.gd")
const Visuals=preload("res://game/scripts/city_crop_visuals.gd")

func _old_definition(w,id:String)->Dictionary:
	# Frozen pre-extension V2 seed algorithm, used only by QA. Every
	# pre-existing successful physical source identity must remain exact.
	var parts:=id.split(":")
	var signature: String=("virtual_wild_crop_seed_patch_v1:"+id).sha256_text()
	if float(signature.substr(0,8).hex_to_int())/4294967296.0>=.20:return {}
	var pt:Array=w.from_global_meters(minf((float(parts[2])+.5)*32.0,w.side_length_m-.5),minf((float(parts[3])+.5)*32.0,w.side_length_m-.5))
	var options:=Sites._stock_options(w.sample_base(pt[0],pt[1],180))
	if options.is_empty():return {}
	var ix:=clampi(floori(float(signature.substr(8,8).hex_to_int())/4294967296.0*options.size()),0,options.size()-1)
	var capacity:=1+clampi(floori(float(signature.substr(16,8).hex_to_int())/4294967296.0*4.0),0,3)
	return {"id":id,"kind":"wild_seed","resource_id":options[ix],"lat":float(pt[0]),"lon":float(pt[1]),"capacity":capacity,"interval":0,"rate":0,"plant_id":"","evidence":"Seeded wilderness crop propagule cache; one finite habitat-matched collection (virtual_wild_crop_seed_patch_v1)"}

func run()->void:
	catalog=Catalog.new()
	check(catalog.valid,"Production catalog")
	var bindings:Dictionary={}
	for row in JSON.parse_string(FileAccess.get_file_as_string("res://data/natural_asset_bindings.json")):
		bindings[row.id]=row
	var profiles:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/plant_ecology_profiles.json"))
	var lanes:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/gather_bindings.json")).profiles
	check(Farm.CROPS.size()-Farm.VEGETABLE_CROPS.size()-Farm.FIELD12_CROPS.size()-Farm.FIELD15_CROPS.size()==39 and Farm.CROP_ASSETS.size()==Farm.CROPS.size() and Sites.EXTENDED_STOCK.size()==24,"24 additive legacy crops and 39 prior farm species preserved")
	for id in Farm.CROPS:
		var asset:String=Farm.CROP_ASSETS[id]
		check(catalog.has_resource(id) and catalog.has_resource(str(Farm.CROPS[id].get("output",id))) and bindings.has(asset) and profiles.has(asset),"Exact botanical asset profile and stock: "+id)
		if id in Sites.EXTENDED_STOCK:check(lanes.get(asset,{}).get("lanes",{}).get("seed")==id,"Explicit canonical seed binding: "+id)
	var actual:=VWorld.new();var replay:=VWorld.new()
	check(actual.configure_virtual(20261230) and replay.configure_virtual(20261230),"Actual procedural V2 world")
	var old_count:=0;var extension_count:=0;var discovered:Dictionary={};var misses:=0;var preserved:=true;var valid_sources:=true
	for z in 100:
		for x in 100:
			var pt:Array=actual.from_global_meters(1016.0+x*14992+32*(z%7),1016.0+z*14992+32*(x%5))
			var id:=Sites.cell_id(actual,pt[0],pt[1])
			var prior:=_old_definition(actual,id);var now:=Sites.definition(actual,id)
			if not prior.is_empty():
				old_count+=1
				if prior!=now:preserved=false
			elif not now.is_empty():
				extension_count+=1;discovered[now.resource_id]=true
				var base:Dictionary=actual.sample_base(now.lat,now.lon,180)
				if now.resource_id not in Sites.EXTENDED_STOCK or now.resource_id not in Sites._expanded_options(base) or now.capacity<1 or now.capacity>4 or now.interval!=0 or now.rate!=0 or now!=Sites.definition(replay,id):valid_sources=false
			else:misses+=1
	check(preserved and old_count>400,"All prior successful sampled caches bit-identical")
	check(valid_sources and extension_count>50 and discovered.size()>=16 and misses>5000,"Actual expanded finite sources, habitat-gated and deterministic")
	print("EXPANDED_CROP_SOURCE_QA old=",old_count," new=",extension_count," species=",discovered.size()," misses=",misses)
	# Actual field owner/ledger and controlled weather fixture isolate
	# seasonal labor and production correctness from random site weather.
	def_data=Plot.expand(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json")))
	var w:=FieldWorld.new();var p=Production.new(catalog);var arrival:=240
	check(prod_advance(p,arrival*24,10000),"Field calendar")
	var owner=make(w,p,arrival,2)
	var grain:=_field(w,p,owner,"PBL-000115",750100,2,2,arrival)
	var oil:=_field(w,p,owner,"PBL-000119",750200,2,3,arrival)
	for id in [grain,oil]:owner.set_crew(id,0)
	var day:=arrival
	for id in [grain,oil]:
		check(owner.set_crew(id,2).ok,"Actual field construction workers")
		day+=10;check(advance(owner,day,1000,true) and owner.is_operational(id),"Actual completed field")
	var farms:=Farm.new(w,p,owner)
	check(farms.valid,"Expanded crop authority")
	check(p.credit_external("spelt_wheat_grain",4,"fixture:expanded:spelt") and p.credit_external("sesame_seed",6,"fixture:expanded:sesame"),"Finite explicit fixture propagation stock")
	check(not farms.sow(grain,"sesame_seed",day,["wood.basic"],"Neolithic").ok and not farms.sow(oil,"spelt_wheat_grain",day,["wood.basic"],"Neolithic").ok,"Cross-field crops refused")
	check(farms.sow(grain,"spelt_wheat_grain",day,["wood.basic"],"Neolithic").ok and farms.sow(oil,"sesame_seed",day,["wood.basic"],"Neolithic").ok,"Exact new seed types accepted")
	check(p.available("spelt_wheat_grain")==0 and p.available("sesame_seed")==0,"Actual input debit")
	var view:Dictionary=farms.view(day,["wood.basic"],"Neolithic")
	check(view.fields.size()==2 and view.fields[0].cycle.visual_id=="CRP-000149" and view.fields[1].cycle.visual_id=="CRP-000180","Existing crop art identities carried through actual field view")
	check(Visuals.from_owner(farms,grain).phase=="sowing" and Visuals.from_owner(farms,oil).asset=="CRP-000180","Actual ordered crop states expose exact sowing visuals")
	var start:=day
	var peer
	var presenter:=PresenterScript.new();root.add_child(presenter)
	check(presenter.bind(w,owner),"Actual building presenter bound")
	var field_geo:Array=w.from_global_meters(750100,751000)
	while day<start+300:
		day+=1
		if not _day(owner,farms,day,1):check(false,"Budgeted daily work");quit(1);return
		if day==start+20:
			peer=Farm.new(w,p,owner)
			check(peer.restore(farms.snapshot(),day,p.snapshot()) and peer.snapshot()==farms.snapshot(),"Progressed new crop state exact reload")
			farms=peer
			check(Visuals.valid_state(Visuals.from_owner(farms,grain)) and Visuals.from_owner(farms,grain).phase=="growing","Restored real growing cycle drives valid render stage")
			presenter.bind_farms(farms)
			var before:Dictionary=farms.snapshot()
			var rendered:Dictionary=presenter.refresh(field_geo[0],field_geo[1],420.0)
			var node:MeshInstance3D=presenter._visible_nodes.get(grain)
			check(rendered.ok and node!=null and node.mesh.get_surface_count()==2,"Real rendered field has authoritative crop overlay")
			if node!=null:
				var mesh:Mesh=node.mesh
				presenter.refresh(field_geo[0],field_geo[1],420.0)
				check(presenter._visible_nodes[grain].mesh==mesh and farms.snapshot()==before,"Unchanged render reuses bounded geometry without mutating farm")
		for field in [grain,oil]:
			var cycle:Dictionary=farms.rows.get(farms.active.get(field,""),{})
			if not cycle.is_empty() and int(cycle.mature_day)>=0 and int(cycle.harvest_order_day)<0 and Calendar.season_slot(day) in Farm.CROPS[cycle.crop].harvest:
				check(farms.harvest(field,day).ok,"Mature in-season harvest order")
		if farms.active.is_empty():break
	check(farms.active.is_empty() and p.available("spelt_wheat_grain")==12 and p.available("sesame_seed")==18,"Exact finite new harvest after growth/crew days")
	check(Visuals.from_owner(farms,grain).is_empty() and Visuals.from_owner(farms,oil).is_empty(),"Actual completed harvest clears crop overlays")
	presenter.refresh(field_geo[0],field_geo[1],420.0)
	check(presenter._visible_nodes.has(grain) and presenter._visible_nodes[grain].mesh.get_surface_count()==1,"Actual presenter drops harvested crop surface")
	presenter.queue_free();await process_frame
	check(p.audit().valid and farms.expected_external_ids().size()==2 and farms.expected_reservation_ids().size()==2,"Conserved stock receipts, no duplicate credit")
	peer=Farm.new(w,p,owner)
	check(peer.restore(farms.snapshot(),day,p.snapshot()) and peer.snapshot()==farms.snapshot(),"Completed expanded crop roundtrip")
	print("EXPANDED_CROP_ASSET_QA checks=",tested," failures=",failed)
	quit(1 if failed else 0)
