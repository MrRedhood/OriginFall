extends "res://game/tests/verify_construction.gd"
## Actual independent V2 construction, inventory and citizen owners. The
## reference-era route test uses explicitly labelled finite fixture inputs,
## never a player stock or money grant. No original catalog row is changed.
const Virtual=preload("res://game/scripts/virtual_world.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Survival=preload("res://game/scripts/city_citizen_survival.gd")
const Research=preload("res://game/scripts/settlement_research.gd")
const Housing=preload("res://game/scripts/city_housing_expansion.gd")
const Stores=preload("res://game/scripts/city_storage_catalog.gd")
const Classifier=preload("res://game/scripts/city_playability.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Art=preload("res://game/ui/colony_art.gd")
const PenAliases=preload("res://game/scripts/city_livestock_housing_aliases.gd")
const HOUSE:="BLD-000046"
const STORE:="BLD-000028"
const HEARTH:="BLD-000031"
const FORAGE:="camp_dried_wild_forage"
func _safe(w)->Array:
	for z in range(50000,1450000,50000):
		for x in range(50000,1450000,50000):
			var pt:Array=w.from_global_meters(float(x),float(z))
			if Camp.site(w,pt[0],pt[1]).is_empty():return pt
	return []
func _site(w,c,center:Array,id:String,techs:Array,era:String)->Array:
	for distance in [35,50,65,85,110,150]:
		for i in 24:
			var angle:=float(i)*TAU/24.0
			var pt:Array=w.geodesic(center[0],center[1],distance*cos(angle),distance*sin(angle))
			var q:Dictionary=c.assess(id,pt[0],pt[1],c.current_day(),techs,era)
			if q.get("ok",false):return pt
	return []
func _build(w,c,p,center:Array,id:String,research,tag:String)->String:
	var d:Dictionary=c.definition(id)
	var gate:String=research.gates.get(id,"")
	var allowed:Array=d.techs.duplicate()
	if not gate.is_empty():allowed.append("research."+gate)
	add_materials(p,d,tag,10)
	var pt:=_site(w,c,center,id,allowed,d.era)
	check(not pt.is_empty(),"Actual suitable local site "+id)
	if pt.is_empty():return ""
	if id in [HOUSE,STORE]:
		check(not gate.is_empty() and not c.assess(id,pt[0],pt[1],c.current_day(),d.techs,d.era).ok,"Unchanged research gate actually refuses unreached plan "+id)
		check(not c.assess(id,pt[0],pt[1],c.current_day(),allowed,"Stone Age").ok,"Unchanged actual era gate "+id)
	var q:Dictionary=c.place(id,pt[0],pt[1],c.current_day(),allowed,true,d.era)
	check(q.ok,"Actual paid canonical plan "+id)
	if not q.ok:return ""
	check(c.set_crew(q.instance.id,3).ok,"Ordinary finite construction crew "+id)
	return str(q.instance.id)
func _ui(c,p,point:Array,research,profiles)->void:
	var panel=PanelScript.new();root.add_child(panel);root.size=Vector2i(640,320);panel.position=Vector2(20,20);panel.size=Vector2(600,720)
	var access:={"lat":point[0],"lon":point[1],"day":c.current_day(),"era":"Stone Age","techs":[],"research_enabled":true,"research_gates":{HOUSE:research.gates[HOUSE],STORE:research.gates[STORE]},"camp":true}
	check(panel.bind(c,p,func():return access),"Actual mobile construction authority binding")
	check(not panel._defs.any(func(d):return d.id in [HOUSE,STORE]),"Locked new operational plans absent from default menu")
	access.era="Bronze Age";access.research_gates={};access.techs=["research."+research.gates[HOUSE],"research."+research.gates[STORE]]
	panel.refresh()
	check(panel._defs.any(func(d):return d.id==HOUSE) and panel._defs.any(func(d):return d.id==STORE),"Both exact plans visible by default after eligible era/research context")
	check(not panel._defs.any(func(d):return d.id in ["BLD-000044","BLD-000029","BLD-000033"]),"Unverified batch designs still absent")
	var pen:Dictionary=c.definition("BLD-000051")
	var effect:Dictionary=Classifier.building(pen,catalog,c)
	check(PenAliases.matches(pen) and effect.status==Classifier.PLAYABLE and "managed_animal_assignment" in effect.effects and "managed_livestock_upkeep" in effect.effects and "managed_livestock_reproduction" in effect.effects,"Promoted Woven Animal Pen now has actual managed livestock effects, not an inert shell")
	for i in panel._role_picker.item_count:
		if panel._role_picker.get_item_metadata(i)=="shelter":panel._role_picker.select(i);panel._refresh_definitions(true);break
	check(panel._defs.any(func(d):return d.id==HOUSE) and not panel._defs.any(func(d):return d.id==STORE),"Farmhouse visible in actual shelter filter, not storage")
	for i in panel._role_picker.item_count:
		if panel._role_picker.get_item_metadata(i)=="storage":panel._role_picker.select(i);panel._refresh_definitions(true);break
	check(panel._defs.any(func(d):return d.id==STORE) and not panel._defs.any(func(d):return d.id==HOUSE),"Preserved-food store visible in actual storage filter")
	var hp:Dictionary=profiles.inspect(HOUSE);var sp:Dictionary=profiles.inspect(STORE)
	check(hp.gameplay_connection.kind=="build" and hp.construction_requirements.role=="shelter" and hp.construction_requirements.capacity==5 and hp.use.contains("no automatic farming"),"Live guide shows exact five-bed shelter and no farm effect")
	check(sp.gameplay_connection.kind=="build" and sp.construction_requirements.role=="storage" and sp.construction_requirements.capacity==250 and sp.use.contains("not implemented"),"Live guide shows exact preserved-stock custody and limits")
	check(Art.category(c.definition(HOUSE))=="Homes" and Art.category(c.definition(STORE))=="Stores","Correct categories and retained identity cards")
	# Exact actual legacy atlas cells when running the imported developer stage.
	# Source-only/V1 projects may intentionally omit that gallery.
	if Art.legacy_gallery_available():
		for id in [HOUSE,STORE]:
			var actual:=Art.picture(id) as AtlasTexture
			var expected:=Art.exterior(preload("res://game/scripts/city_exterior_plans.gd").cell(id)) as AtlasTexture
			check(actual!=null and expected!=null and actual.region==expected.region and actual.atlas.resource_path==expected.atlas.resource_path,"Exact original authored preview atlas cell "+id)
	panel.queue_free();await process_frame
func run()->void:
	var w:=Virtual.new();check(w.configure_virtual(20261230),"Actual seeded 1500 km V2 world")
	var s:=Session.new(true);check(s.configure(w),"Complete current construction catalog")
	if not s.ready:quit(1);return
	catalog=s.catalog;def_data=s.definitions
	var p:=Production.new(catalog);var c=make(w,p,0,16)
	var research:=Research.new();research.bind(c,catalog,["food.hearth"])
	var point:=_safe(w);check(not point.is_empty(),"Actual safe camp")
	if point.is_empty():quit(1);return
	var camp:=Camp.new();camp.populate(point[0],point[1]);c.assign_camp(camp.point);c.reconcile_city_workforce(30)
	var citizens:=Survival.new(w,p,c,camp)
	var baseline:String=c.catalog_fingerprint()
	var hd:Dictionary=c.definition(HOUSE);var sd:Dictionary=c.definition(STORE)
	check(hd.role=="exterior" and hd.capacity==0 and sd.role=="exterior" and sd.capacity==0,"Historic paid definitions unchanged; effective owner policy is separate")
	check(Housing.aux_matches(hd) and c.housing_capacity_for_definition(HOUSE)==5 and Stores.aux_matches(sd),"Exact accepted owner-backed plans")
	check(Classifier.building(hd,catalog,c).effects==["housing"] and Classifier.building(sd,catalog,c).effects==["owned_storage"],"Only exact supported effects")
	var forged:=hd.duplicate(true);forged.site_width_m+=1
	check(not Housing.aux_matches(forged) and Classifier.building(forged,catalog,c).status==Classifier.REFERENCE,"Forged farmhouse cannot activate beds")
	var profiles:=Profiles.new(catalog);profiles.construction_catalog=c;profiles.bind_gameplay_scope(w,null,p)
	await _ui(c,p,point,research,profiles)
	check(p.credit_external("hazelnut",10000,"fixture:ag-batch1:food") and p.credit_external("rainwater",10000,"fixture:ag-batch1:water"),"Explicit finite fixture citizen ration stocks")
	var house:=_build(w,c,p,point,HOUSE,research,"ag-farmhouse")
	var store:=_build(w,c,p,point,STORE,research,"ag-preserved-store")
	var hearth:=_build(w,c,p,point,HEARTH,research,"ag-hearth")
	if house.is_empty() or store.is_empty() or hearth.is_empty():quit(1);return
	check(c.housing_capacity_in_radius(point[0],point[1],160,30)==0,"Unfinished paid farmhouse grants no bed")
	var day:=0
	for n in range(1,32):
		day=n
		check(advance(c,day,512,true) and citizens.advance_day(day).ok,"Actual finite construction and citizen day "+str(day))
		if c.is_operational(house) and c.is_operational(store) and c.is_operational(hearth):break
	check(c.structurally_ready(house) and c.structurally_ready(store) and c.structurally_ready(hearth),"Actual completed three paid sites")
	for site in [house,store]:
		for i in c.definition(c.get_instance(site).definition_id).stages.size():check(p.reservation("build:"+site+":stage:"+str(i)).status=="consumed","Actual original stage receipt "+site)
	var bed_view:Dictionary=c.housing_site_view(house,point[0],point[1],160)
	check(bed_view.eligible and bed_view.capacity==5 and c.housing_capacity_in_radius(point[0],point[1],160,30)==5 and c.homes_in_radius(point[0],point[1],160)==1,"Existing spatial shelter owner uses exactly five paid operational beds")
	var actual:int=citizens.states.values().filter(func(row):return row.sheltered and int(row.death_day)<0).size()
	check(actual==5 and citizens.families.residences.values().count(house)==5,"Five real citizens housed and registered in actual farmhouse")
	var layout:Dictionary=citizens.housing_inspection(day,[house])
	check(layout.sites.has(house) and int(layout.sites[house].registered)==5,"Live household inspection exposes real registered residents")
	var stock_save:Dictionary=JSON.parse_string(JSON.stringify(p.snapshot()));var construction_save:Dictionary=JSON.parse_string(JSON.stringify(c.snapshot()));var citizen_save:Dictionary=JSON.parse_string(JSON.stringify(citizens.snapshot()))
	var peer_p:=Production.new(catalog);var peer_c=make(w,peer_p,0,16);var peer_r:=Research.new();peer_r.bind(peer_c,catalog,["food.hearth"]);peer_c.assign_camp(camp.point)
	check(peer_p.restore(stock_save) and peer_c.restore(construction_save) and peer_c.catalog_fingerprint()==baseline,"Unchanged catalog fingerprint and actual paid owner save restored")
	var peer_people:=Survival.new(w,peer_p,peer_c,camp)
	check(peer_people.restore(citizen_save,day,stock_save) and peer_people.snapshot()==citizens.snapshot() and peer_people.families.residences.values().count(house)==5,"Exact family and thermal save restore with new historical farmhouse owner")
	var poison:=citizen_save.duplicate(true)
	for resident in citizens.states:
		if not poison.families.residences.has(resident):poison.families.residences[resident]=house;break
	check(not Survival.new(w,peer_p,peer_c,camp).restore(poison,day,stock_save),"Sixth forged resident rejected by actual family capacity validator")
	# Genuine paid recipe from explicitly fixture-owned raw ingredients.
	check(p.credit_external("wild_pear",6,"fixture:ag-batch1:pear") and p.credit_external("dry_firewood",1,"fixture:ag-batch1:fuel"),"Explicit finite input stock for existing preservation recipe")
	var job:Dictionary=c.start_recipe(hearth,"camp_dry_wild_pear",["food.hearth"],"Stone Age",1)
	check(job.ok,"Actual existing hearth recipe accepted")
	if not job.ok:quit(1);return
	check(advance(c,day+3,512,true) and p.available(FORAGE)==3 and p.job(job.job_id).status=="completed","Actual paid production creates three preserved-food units, no fixture output")
	day+=3
	var record:Dictionary=c.get_instance(store);var view:Dictionary=c.local_cache_view(store,record.lat,record.lon,day)
	check(view.ready and view.capacity==250 and view.used==0,"Finite completed preserved-food store has no automatic stock")
	var result:Dictionary=c.transfer_local_cache({"api":1,"action":"cache_deposit","instance_id":store,"resource_id":FORAGE,"units":3,"serial":view.next_serial},record.lat,record.lon,day)
	check(result.ok and p.available(FORAGE)==0 and c.local_cache_view(store,record.lat,record.lon,day).used==3,"Exact previously produced preserved goods held as real reserved lot")
	check(not c.transfer_local_cache({"api":1,"action":"cache_deposit","instance_id":store,"resource_id":"hazelnut","units":1,"serial":view.next_serial+1},record.lat,record.lon,day).ok,"Unrelated raw food rejected")
	var stored_p:Dictionary=JSON.parse_string(JSON.stringify(p.snapshot()));var stored_c:Dictionary=JSON.parse_string(JSON.stringify(c.snapshot()))
	var p2:=Production.new(catalog);var c2=make(w,p2,0,16);var r2:=Research.new();r2.bind(c2,catalog,["food.hearth"]);c2.assign_camp(camp.point)
	check(p2.restore(stored_p) and c2.restore(stored_c) and c2.local_cache_view(store,record.lat,record.lon,day).used==3,"Full exact stock/lot restore with historical paid definition")
	check(c2.transfer_local_cache({"api":1,"action":"cache_retrieve","instance_id":store,"lot_id":result.get("receipt","")},record.lat,record.lon,day).ok and p2.available(FORAGE)==3 and p2.audit().valid,"Retrieving real preserved stock releases original receipt, no duplicate output")
	print("AG_BATCH1_ACCEPTANCE_EVIDENCE ",JSON.stringify({"house":house,"store":store,"house_beds":bed_view.capacity,"actual_sheltered":actual,"registered":citizens.families.residences.values().count(house),"stored_produced_units":3,"catalog_fingerprint":baseline,"stock_valid":p2.audit().valid,"house_gate":research.gates[HOUSE],"store_gate":research.gates[STORE],"house_stages":hd.stages,"store_stages":sd.stages}))
	print("AG_BATCH1_ACCEPTANCE_QA checks=",tested," failures=",failed);quit(1 if failed else 0)
