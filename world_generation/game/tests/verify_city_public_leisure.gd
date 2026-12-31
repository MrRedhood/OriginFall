extends "res://game/tests/verify_city_civic_variants.gd"
const Leisure=preload("res://game/scripts/city_communal_leisure.gd")
func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	def_data=Campus.expand(def_data);def_data=CivicCatalog.expand(def_data);def_data=Variants.expand(def_data)
	def_data=Variants.expand_leisure(def_data);var previous_size:int=def_data.records.size();def_data=Variants.expand_public_leisure(def_data)
	check(def_data.records.size()==previous_size+2 and def_data.compatible_prefix_counts.back()==previous_size,"Preserve earlier definition prefix")
	catalog=Catalog.new()
	var a:=care_setup();var other:=care_setup()
	var ids:=Variants.PUBLIC_LEISURE_IDS
	var stations:Array=[]
	for i in ids.size():
		stations.append(_place_variant(a,ids[i],22+i*28))
		check(not str(stations[-1]).is_empty(),"Actual authorized leisure site")
	for id in ids:
		var d:Dictionary=Variants.definition(id);var mesh:=Variants.mesh(id);check(d.source_mesh_sha256==Variants.PUBLIC_LEISURE_HASHES[id],"Measured exact source hash");var dims:Vector3=Variants.ROWS[id][9]
		check(absf(float(d.width_m)-dims.x)<.001 and absf(float(d.depth_m)-dims.y)<.001 and d.site_width_m>=d.width_m and d.site_depth_m>=d.depth_m,"Exact archived footprint "+id)
		check(mesh!=null and mesh.get_faces().size()/3<=500 and mesh.get_aabb().size.x<=d.site_width_m+.001 and mesh.get_aabb().size.z<=d.site_depth_m+.001 and mesh.get_aabb().position.y>=-.001 and mesh.get_aabb().end.y<=dims.z+.001 and Variants.picture(id)!=null,"Bounded ground pivot compact proxy "+id)
		check(Variants.profile(id).source==d.source and "archived" in Variants.profile(id).status,"Honest source profile "+id)
	var gates:=Research.new();gates.bind(a.owner,catalog,["stone_tools","wood.basic"])
	for id in ids:
		check(str(gates.gates.get(id,""))==Variants.gate(id),"Actual leisure research gate "+id)
	var leisure:=Leisure.new(a.world,a.stock,a.owner,a.camp)
	var techs:=[ "research.family_5_civic","research.family_8_civic"]
	check(not leisure.advance_day(1,a.survival,techs,"Modern").ok,"No early service before stock boundary")
	var seen:Dictionary={}
	var reporter:=false;var measurable:=false
	for day in range(1,65):
		check(advance(a.owner,day,1024,true) and advance(other.owner,day,1024,true),"Real completed day")
		var occupied:Array=[];var patients:Array=[]
		if day%4==0:
			for p in a.survival.workforce_residents():occupied.append(p.entity_id)
		elif day%4==1:
			for p in a.survival.all_residents().slice(0,10):patients.append(p.entity_id)
		var current:Array=techs if day>20 else []
		var result:Dictionary=leisure.advance_day(day,a.survival,current,"Modern",occupied,patients)
		check(result.ok,"Actual voluntary leisure day")
		var b:Dictionary=leisure.benefits()
		var counts:Dictionary={}
		for r in leisure.view().visits_today:
			check(r.entity_id not in occupied and r.entity_id not in patients and b[r.entity_id]==Variants.leisure_relief(r.definition_id)+int(day>=31 and day<=33),"No duplicate work or care")
			counts[r.station]=int(counts.get(r.station,0))+1
			check(int(counts[r.station])<=int(a.owner.definition(r.definition_id).capacity),"Venue seat bound")
			check(a.owner.is_operational(r.station) and day>20,"Actual unlocked operational site")
			seen[r.definition_id]=true
		check(b.size()<=48-patients.size() and b.size()==leisure.view().visits_today.size(),"One unique benefit per citizen")
		if not b.is_empty():
			reporter=true
			check(not result.events.is_empty() and str(result.events[0].text).length()<=240 and not leisure.report_since(day-1).is_empty(),"Actual named journal event")
			var raw:Dictionary=leisure.snapshot();var copy:=Leisure.new(a.world,a.stock,a.owner,a.camp)
			check(copy.restore(raw,day,a.survival) and copy.benefits()==b,"Mid-step exact benefit restoration")
			var corrupt:=raw.duplicate(true);corrupt.visits.append(corrupt.visits[0])
			check(not copy.restore(corrupt,day,a.survival),"Reject duplicate restoration")
			check(copy.advance_day(day,a.survival,current,"Modern").events.is_empty(),"Idempotent service")
		check(a.survival.advance_day(day,80,b).ok and other.survival.advance_day(day,80).ok,"Apply actual survival wellbeing, no fabricated inventory")
		if not b.is_empty() and a.survival.mean_wellbeing()>other.survival.mean_wellbeing():measurable=true
	for station in stations:check(a.owner.is_operational(station),"Actual complete leisure site")
	check(seen.size()==2 and reporter,"Every authorized venue used by real citizens")
	check(measurable,"Measurable positive wellbeing benefit on actual visit day")
	check(a.survival.total_food==other.survival.total_food and a.survival.total_water==other.survival.total_water and a.stock.audit().valid,"Physical survival and stock remain exact")
	var saved:=Leisure.new(a.world,a.stock,a.owner,a.camp)
	check(saved.restore(leisure.snapshot(),64,a.survival) and saved.view()==leisure.view(),"Completed exact restore")
	check(saved.restore({},64,a.survival) and saved.benefits().is_empty(),"Old save migrates without retroactive visits")
	print("CITY_PUBLIC_LEISURE_QA checks=%d failures=%d venues=%d"%[tested,failed,seen.size()]);quit(1 if failed else 0)
