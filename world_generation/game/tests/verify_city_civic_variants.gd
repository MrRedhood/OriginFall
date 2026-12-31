extends "res://game/tests/verify_city_civic_services.gd"
const Variants=preload("res://game/scripts/city_civic_variant_catalog.gd")
const Storage=preload("res://game/scripts/local_basket_storage.gd")
const Research=preload("res://game/scripts/settlement_research.gd")
const Education=preload("res://game/scripts/city_citizen_education.gd")
const CareerFixture=preload("res://game/tests/verify_city_citizen_careers.gd")

func _place_variant(a:Dictionary,id:String,pos:int,day:int=0)->String:
	var d:Dictionary=a.owner.definition(id)
	if d.is_empty():return ""
	add_materials(a.stock,d,"variant:"+id,8)
	var techs:Array=d.techs.duplicate()
	if not Variants.gate(id).is_empty():techs.append("research."+Variants.gate(id))
	var placed:Dictionary=a.owner.place(id,0,float(pos)/a.world.radius,day,techs,false,d.era)
	check(placed.ok,"Actual "+id+" placement "+str(placed.get("reason","")))
	if not placed.ok:return ""
	check(a.owner.set_crew(placed.instance.id,5).ok,"Actual construction crew "+id)
	return str(placed.instance.id)

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	def_data=Campus.expand(def_data);def_data=CivicCatalog.expand(def_data)
	var base_count:int=def_data.records.size()
	def_data=Variants.expand(def_data)
	catalog=Catalog.new();check(catalog.valid,"Actual production catalog")
	check(Variants.IDS.size()==29 and def_data.records.size()==base_count+29 and def_data.compatible_prefix_counts.back()==base_count,"29 append-only exact authored identities")
	var seen:Dictionary={}
	for id in Variants.IDS:
		var d:=Variants.definition(id)
		check(not d.is_empty() and not seen.has(id) and d.id==id and d.procedural_civic_variant and d.asset_path.is_empty() and d.pack_file.is_empty(),"Exact compact variant "+id);seen[id]=true
		var dims:Vector3=Variants.ROWS[id][9]
		check(absf(float(d.width_m)-dims.x)<.001 and absf(float(d.depth_m)-dims.y)<.001 and d.site_width_m>=d.width_m and d.site_depth_m>=d.depth_m,"Verified measured footprint "+id)
		for stage in d.stages:
			for res in stage.materials:check(catalog.has_resource(res) and int(stage.materials[res])>0,"Owned physical construction input "+id+"/"+res)
		for res in Variants.storage_resources(id):check(catalog.has_resource(res),"Exact existing storage resource "+id+"/"+res)
		var mesh:=Variants.mesh(id)
		check(mesh!=null and mesh.get_aabb().size.x<=d.site_width_m+.001 and mesh.get_aabb().size.z<=d.site_depth_m+.001 and mesh.get_aabb().position.y>=-.001 and mesh.get_aabb().end.y<=dims.z+.001,"Bounded ground-pivot exterior "+id)
		check(mesh.get_faces().size()/3<=500 and Variants.picture(id)!=null and Variants.picture(id).get_width()==128,"Small cached geometry and card "+id)
		check(Variants.profile(id).source==d.source and "archived" in Variants.profile(id).status,"Honest original source profile "+id)
	var literacy:=Variants.picture("BLD-000851");var numeracy:=Variants.picture("BLD-000852")
	check(literacy!=null and numeracy!=null and literacy.get_image().get_data()!=numeracy.get_image().get_data(),"Starter literacy and numeracy measured compact shelter cards are visually distinct")
	check(Variants.kind("BLD-000851")=="school" and Variants.tier("BLD-000851")=="starter" and Variants.tier("BLD-000852")=="starter" and Variants.definition("BLD-000851").capacity==Variants.definition("BLD-000852").capacity,"Same existing starter school authority; schematic caption grants no new teaching effect")
	check(not Variants.has("BLD-000813") and not Variants.has("BLD-000033") and not Variants.has("BLD-001101"),"No unsupported trauma/well/government mechanics")
	var a:=care_setup()
	check(a.owner.definitions().size()==base_count+29,"Actual construction authority accepts exact variant catalog")
	if a.owner.definition("BLD-000801").is_empty():quit(1);return
	var forged:=def_data.duplicate(true);forged.records[-1].capacity=99999
	var rejected=Construction.new()
	check(not rejected.configure(a.world,a.stock,forged,0,2),"Forged variant capacity rejected")
	# Build the two actual herbal-care facilities together, plus two storage
	# sites. All actual material stage transactions remain owned by production.
	var clinic1:=_place_variant(a,"BLD-000801",100);var clinic2:=_place_variant(a,"BLD-000811",160)
	var wheat:=_place_variant(a,"BLD-000541",220);var root_store:=_place_variant(a,"BLD-000079",280)
	if clinic1.is_empty() or clinic2.is_empty() or wheat.is_empty() or root_store.is_empty():quit(1);return
	var day:=0
	var seen_clinic:Dictionary={}
	while day<100:
		day+=1
		check(advance(a.owner,day,1024,true),"Actual completed day")
		var before:int=a.stock.available("plantain_leaf")
		var visit:Dictionary=a.civic.advance_day(day,a.survival,["research.medicine_novice"],"Industrial")
		check(visit.ok,"Actual staffed care")
		var view:Dictionary=a.civic.view()
		for patient in view.visits:seen_clinic[patient.definition_id]=true
		check(before-int(a.stock.available("plantain_leaf"))==int(view.clinic_visits_today),"Exact one leaf per real clinic visit, aliases not double-debited")
		check(a.survival.advance_day(day,80,a.civic.benefits()).ok,"Actual wellbeing benefit")
		if a.owner.is_operational(clinic1) and a.owner.is_operational(clinic2) and a.owner.is_operational(wheat) and a.owner.is_operational(root_store) and seen_clinic.size()==2:break
	check(seen_clinic.has("BLD-000801") and seen_clinic.has("BLD-000811"),"Both actual authored clinic variants staffed and used")
	var care_save:Dictionary=a.civic.snapshot()
	check(Civic.new(a.world,a.stock,a.owner).restore(care_save,day,a.survival,a.stock.snapshot()),"Care aliases exact save/receipt restore")
	check(a.stock.credit_external("bread_wheat",300,"variant:owned:wheat") and a.stock.credit_external("potato",100,"variant:owned:potato") and a.stock.credit_external("river_pebble",10,"variant:owned:stone"),"Actual owned crop test stock")
	var pos:float=220.0/a.world.radius;var pos2:float=280.0/a.world.radius
	var bad:Dictionary=a.owner.transfer_local_cache({"api":1,"action":"cache_deposit","instance_id":wheat,"resource_id":"potato","units":1,"serial":1},0,pos,day)
	check(not bad.ok,"Wheat-specific store refuses potatoes")
	var deposit:Dictionary=a.owner.transfer_local_cache({"api":1,"action":"cache_deposit","instance_id":wheat,"resource_id":"bread_wheat","units":250,"serial":1},0,pos,day)
	check(deposit.ok and a.stock.available("bread_wheat")==50 and a.stock.reservation(deposit.get("receipt","")).status=="reserved","Actual wheat escrow exactly 250")
	bad=a.owner.transfer_local_cache({"api":1,"action":"cache_deposit","instance_id":root_store,"resource_id":"river_pebble","units":1,"serial":2},0,pos2,day)
	check(not bad.ok,"Root cellar rejects unrelated stones")
	var second:Dictionary=a.owner.transfer_local_cache({"api":1,"action":"cache_deposit","instance_id":root_store,"resource_id":"potato","units":100,"serial":2},0,pos2,day)
	check(second.ok and a.stock.available("potato")==0,"Actual root cellar escrow")
	var old:Dictionary=a.owner.snapshot();var snapshot:Dictionary=a.stock.snapshot()
	var copy_stock=Production.new(catalog);var copy=Construction.new()
	check(copy_stock.restore(snapshot) and copy.configure(a.world,copy_stock,def_data,0,2),"Storage variant save setup")
	copy.assign_camp(a.camp.point)
	check(copy.restore(old),"Storage variant exact finite receipts restore")
	var retrieved:Dictionary=copy.transfer_local_cache({"api":1,"action":"cache_retrieve","instance_id":wheat,"lot_id":deposit.get("receipt","")},0,pos,day)
	check(retrieved.ok and copy_stock.available("bread_wheat")==300 and copy_stock.audit().valid,"Exact crop retrieval conserved")

	# Actual education/institute placements with a stable learner registry.
	var edu:=care_setup();var ids:Array=[]
	for i in 6:
		var v_id:String=["BLD-000851","BLD-000852","BLD-000871","BLD-000881","BLD-000921","BLD-000925"][i]
		ids.append(_place_variant(edu,v_id,100+70*i))
	var research:=Research.new();research.bind(edu.owner,catalog,["stone_tools","wood.basic"])
	check(research.gates.get("BLD-000871")==Variants.gate("BLD-000871") and research.gates.get("BLD-000925")==Variants.gate("BLD-000925"),"Exact variant research family")
	check(advance(edu.owner,130,1024,true),"Actual completed education and institute sites")
	for built in ids:check(not str(built).is_empty() and edu.owner.is_operational(built),"Operational education variant")
	check(research.active_tiers(edu.owner,30)=={"starter":true,"elementary":true},"Duplicate variants share exactly two educational clocks")
	check(research.institute_bonus(edu.owner,30)==10,"Only strongest real institute accelerates; no stacking")
	edu.owner.set_research_gates(research.gates)
	var college1:=_place_variant(edu,"PBL-000046",620,130)
	var college2:=_place_variant(edu,"PBL-000047",690,130)
	check(not college1.is_empty() and not college2.is_empty() and advance(edu.owner,260,1024,true) and edu.owner.is_operational(college1) and edu.owner.is_operational(college2),"Actual authorized tertiary campus construction")
	check(research.active_tiers(edu.owner,30)=={"starter":true,"elementary":true,"university":true},"Two new tertiary campuses still share one university clock")
	var registry:=CareerFixture.Registry.new();registry.people=edu.survival.all_residents()
	registry.day=260
	registry.people.append({"entity_id":"child-test","display_name":"Child fixture","birth_day":-6*365,"joined_day":0,"alive":true,"death_day":-1})
	var education:=Education.new(edu.owner)
	var edu_save:Dictionary={"schema":Education.SCHEMA,"start_day":260,"last_day":260,"records":{},"staff":[],"attendance":[]}
	check(education.restore(edu_save,260,registry),"Actual education owner starts prior day")
	var unlocked:=education._schools(["research.education_school","research.education_advanced","research.education_university"],"Industrial")
	check(unlocked.size()==6,"Actual authorized school list includes two schools in each implemented tier")
	check(education._schools([],"Industrial").size()==2,"Unresearched campus services omitted")
	check(advance(edu.owner,261,1024,true),"Completed school day")
	var result:Dictionary=education.advance_day(261,registry,["research.education_school","research.education_advanced","research.education_university"],"Industrial")
	check(result.ok and education.profile("child-test").stages[0].attendance_days==1 and education.teacher_assignments().size()==1,"Actual named teaching from authored starter school")
	# Exercise every newly authorized storage identity, not only a display
	# alias. All lots belong to the same persistent production escrow.
	var all:=care_setup();var storage_rows:Array=[]
	for id in Variants.IDS:
		if not Variants.is_storage(id):continue
		var def:Dictionary=all.owner.definition(id)
		add_materials(all.stock,def,"all-storage:"+id)
		var x:float=float(100+storage_rows.size()*70)/all.world.radius
		var techs:Array=def.techs.duplicate();techs.append("research."+Variants.gate(id))
		var placed:Dictionary=all.owner.place(id,0,x,0,techs,false,def.era)
		check(placed.ok,"Actual specialized store "+id)
		if not placed.ok:continue
		check(all.owner.set_crew(placed.instance.id,2).ok,"Owned store construction labor")
		storage_rows.append({"id":str(placed.instance.id),"definition":id,"x":x})
	check(storage_rows.size()==12 and advance(all.owner,400,1024,true),"All twelve stores complete with actual materials")
	var lots:Array=[];var serial:=1
	for row in storage_rows:
		check(all.owner.is_operational(row.id),"Operational specialized store "+row.definition)
		var allowed:Array=Variants.storage_resources(row.definition)
		var resource:String="acorn" if allowed.is_empty() else str(allowed[0])
		check(all.stock.credit_external(resource,3,"all-store-stock:"+row.definition),"Explicit owned test stock "+resource)
		var before:int=all.stock.available(resource)
		var blocked:Dictionary=all.owner.transfer_local_cache({"api":1,"action":"cache_deposit","instance_id":row.id,"resource_id":"river_pebble","units":1,"serial":serial},0,row.x,400)
		check(not blocked.ok,"Specialization rejects unrelated stone "+row.definition)
		var accepted:Dictionary=all.owner.transfer_local_cache({"api":1,"action":"cache_deposit","instance_id":row.id,"resource_id":resource,"units":3,"serial":serial},0,row.x,400)
		check(accepted.ok and all.stock.available(resource)==before-3,"Actual exact specialized stock escrow "+row.definition)
		if accepted.ok:
			lots.append({"site":row.id,"x":row.x,"resource":resource,"receipt":accepted.receipt})
			serial+=1
		var cache:Dictionary=all.owner.local_cache_view(row.id,0,row.x,400)
		check(cache.capacity==Variants.storage_capacity(row.definition) and cache.used==3,"Actual capacity/lot HUD projection "+row.definition)
	var all_stock=Production.new(catalog);var all_owner=Construction.new()
	check(all_stock.restore(all.stock.snapshot()) and all_owner.configure(all.world,all_stock,def_data,0,2),"All stores save setup")
	all_owner.assign_camp(all.camp.point)
	check(all_owner.restore(all.owner.snapshot()),"All twelve distinct escrow lots restore")
	for lot in lots:
		var before:int=all_stock.available(lot.resource)
		var got:Dictionary=all_owner.transfer_local_cache({"api":1,"action":"cache_retrieve","instance_id":lot.site,"lot_id":lot.receipt},0,lot.x,400)
		check(got.ok and all_stock.available(lot.resource)==before+3,"Actual exact restored specialized retrieval")
	check(all_stock.audit().valid and lots.size()==12,"All specialized storage conserved")
	print("CITY_CIVIC_VARIANTS_QA checks=%d failures=%d variants=%d"%[tested,failed,Variants.IDS.size()]);quit(1 if failed else 0)
