extends "res://game/tests/verify_city_civic_services.gd"
const Facilities=preload("res://game/scripts/city_hygiene_catalog.gd")
const Hygiene=preload("res://game/scripts/city_hygiene_care.gd")
const Careers=preload("res://game/scripts/city_citizen_careers.gd")
const Research=preload("res://game/scripts/settlement_research.gd")
const Money=preload("res://game/scripts/city_citizen_money.gd")

func _build(a:Dictionary,id:String,position:int)->String:
	var d:Dictionary=a.owner.definition(id)
	add_materials(a.stock,d,"comfort:"+id,8)
	var techs:Array=d.techs.duplicate();techs.append("research."+Facilities.gate(id))
	var placed:Dictionary=a.owner.place(id,0,float(position)/a.world.radius,0,techs,false,d.era)
	check(placed.ok,"Actual authored comfort facility "+id+" "+str(placed.get("reason","")))
	if not placed.ok:return ""
	check(a.owner.set_crew(placed.instance.id,5).ok,"Actual construction labor")
	return str(placed.instance.id)

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	def_data=Campus.expand(def_data);def_data=CivicCatalog.expand(def_data)
	var count:int=def_data.records.size();def_data=Facilities.expand(def_data)
	catalog=Catalog.new()
	check(catalog.valid and def_data.records.size()==count+3 and def_data.compatible_prefix_counts.back()==count,"Three exact append-only authored identities")
	var recipe:Dictionary=catalog.recipe(Facilities.RECIPE)
	check(not recipe.is_empty() and recipe.workstation==Facilities.SUPPLY and recipe.tech=="medical.herbal_supply" and recipe.outputs.size()==1 and int(recipe.outputs.get("herbal_poultice",0))==4 and recipe.inputs.size()==2 and int(recipe.inputs.get("plantain_leaf",0))==4 and int(recipe.inputs.get("linen_cloth",0))==2 and int(recipe.loss_units)==2,"Actual finite abstract kit production recipe")
	if recipe.is_empty():quit(1);return
	var a:=care_setup()
	var control:=care_setup(false)
	for id in Facilities.IDS:
		var d:Dictionary=a.owner.definition(id);var mesh:=Facilities.mesh(id);var dims:Vector3=Facilities.ROWS[id][3]
		check(d==Facilities.definition(id) and d.source_mesh_sha256==Facilities.ROWS[id][7],"Exact definition and source QA hash")
		check(mesh!=null and mesh.get_faces().size()/3<=200 and mesh.get_aabb().size.x<=float(d.site_width_m)+.001 and mesh.get_aabb().size.z<=float(d.site_depth_m)+.001 and mesh.get_aabb().end.y<=dims.z+.001 and mesh.get_aabb().position.y>=-.001 and Facilities.picture(id)!=null,"Actual compact measured exterior")
		for stage in d.stages:
			for input in stage.materials:check(catalog.has_resource(input),"Existing exact construction material")
	var bath:=_build(a,Facilities.BATH,30);var center:=_build(a,Facilities.CENTER,65);var supply:=_build(a,Facilities.SUPPLY,105)
	if bath.is_empty() or center.is_empty() or supply.is_empty():quit(1);return
	var research:=Research.new();research.bind(a.owner,catalog,["stone_tools","wood.basic"])
	for id in Facilities.IDS:check(research.gates.get(id)==Facilities.gate(id),"Actual exact research family "+id)
	var h:=Hygiene.new(a.world,a.stock,a.owner,a.camp)
	var techs:=["research.family_5_civic","research.medicine_intermediate","medical.herbal_supply","masonry"]
	var saw_wash:=false;var day:=0;var improved:=false
	while day<60:
		day+=1
		check(advance(a.owner,day,1024,true) and advance(control.owner,day,1024,true),"Actual completed construction and stock boundary")
		var earlier:int=a.stock.available("rainwater")
		var visit:Dictionary=h.advance_day(day,a.survival,techs,"Medieval")
		check(visit.ok,"Actual named comfort work")
		var v:Dictionary=h.view()
		check(earlier-int(a.stock.available("rainwater"))==int(v.today.wash)*2 and v.today.herbal==0,"Exact raw wash water, no absent kits or fictitious relief")
		if v.today.wash>0:
			saw_wash=true;check(a.stock.reservation("hygiene-care:763:"+str(day)).status=="consumed","Actual finite comfort receipt")
		check(a.survival.advance_day(day,80,h.benefits()).ok and control.survival.advance_day(day,80).ok,"Real wellbeing applied through survival")
		if a.survival.mean_wellbeing()>control.survival.mean_wellbeing():improved=true
		if a.owner.is_operational(bath) and a.owner.is_operational(center) and a.owner.is_operational(supply) and saw_wash:break
	check(saw_wash and improved and a.owner.is_operational(center) and a.owner.is_operational(supply),"Actual all buildings and measurable wash comfort")
	check(a.stock.available("potable_water")==0 and a.survival.total_food==control.survival.total_food and a.survival.total_water==control.survival.total_water,"No potability claim or essential ration change")
	# Real abstract kit manufacturing, actual finite input escrow, elapsed work.
	var herb:int=a.stock.available("plantain_leaf");var cloth:int=a.stock.available("linen_cloth")
	var job:Dictionary=a.owner.start_recipe(supply,Facilities.RECIPE,techs,"Medieval",2)
	check(job.ok,"Actual paid herbal supply production "+str(job.get("reason","")))
	if not job.ok:quit(1);return
	check(a.stock.available("herbal_poultice")==0 and a.stock.available("plantain_leaf")==herb-4 and a.stock.available("linen_cloth")==cloth-2,"Exact production inputs reserved without instant output")
	var career:=Careers.new(a.world,a.owner)
	check(career.restore({},day,a.survival),"Actual named career ledger from prior day")
	var money:=Money.new(a.world,a.owner)
	check(money.restore({},day,a.survival,career) and money.sync_currency(["research.currency_cloth"],a.survival,day),"Actual finite trade authority")
	day+=1
	check(advance(a.owner,day,1024,true),"Actual kit factory elapsed work day")
	check(a.stock.job(job.job_id).status=="completed" and a.stock.available("herbal_poultice")==4,"Four real owned game kit units")
	var first_water:int=a.stock.available("rainwater")
	check(a.stock.reserve_inputs({"rainwater":first_water-a.survival.living_count()-1},"fixture:reserved-ration-water"),"Constrain available stock while preserving survival ration")
	var before_kit:int=a.stock.available("herbal_poultice");var held_water:int=a.stock.available("rainwater")
	var result:=h.advance_day(day,a.survival,techs,"Medieval",[],[],career)
	check(result.ok and h.view().today.wash==0 and h.view().today.herbal>0,"Ration reserve blocks wash; actual kit comfort continues")
	check(a.stock.available("rainwater")==held_water and before_kit-a.stock.available("herbal_poultice")==h.view().today.herbal,"Exact kit use; essential water not diverted")
	var used:Array=[]
	for r in h.staff_assignments():used.append(r.entity_id)
	for r in h.view().visits:check(r.entity_id not in used and r.worker_id in used,"No self-visit or simultaneous labor and visit")
	check(career.advance_day(day,a.survival,null,null,null,null,h).ok,"Actual hygiene staff reaches career placement")
	check(money.advance_day(day,a.survival,career,null).ok and money.audit().valid,"Actual care role and coin conservation")
	for id in used:check(career.profile(id).current_role=="Care worker" and money.profile(id).last_income==0,"Actual care roles remain independent of coin grants")
	var snapshot:Dictionary=h.snapshot()
	var loaded:=Hygiene.new(a.world,a.stock,a.owner,a.camp)
	check(loaded.restore(JSON.parse_string(JSON.stringify(snapshot)),day,a.survival,JSON.parse_string(JSON.stringify(a.stock.snapshot()))) and loaded.snapshot()==snapshot,"Exact pending named service JSON restore and consumed receipt")
	var duplicate:=snapshot.duplicate(true);duplicate.visits.append(duplicate.visits[0])
	check(not loaded.restore(duplicate,day,a.survival,a.stock.snapshot()) and not loaded.restore({},day,a.survival,a.stock.snapshot()),"Duplicate or missing service authority rejected")
	var c2:=Careers.new(a.world,a.owner)
	check(c2.restore(career.snapshot(),day,a.survival,null,null,null,a.stock,null,{},null,null,h),"Career restores named hygiene staff exactly")
	check(not c2.restore(career.snapshot(),day,a.survival,null,null,null,a.stock,null,{},null,null,null),"Omitting actual comfort staff fails career cross-check")
	check(a.survival.advance_day(day,80,h.benefits()).ok and a.stock.release_reservation("fixture:reserved-ration-water"),"Actual survival and release test reserve")
	check(a.stock.audit().valid and h.report_since(day-1)[0].text.length()<=240,"Conserved finite supplies and bounded actual journal")
	check(h.validate_research({"family_5_civic":0,"medicine_intermediate":0}) and not h.validate_research({"family_5_civic":0}) and not h.validate_research({"family_5_civic":0,"medicine_intermediate":day+1}),"Historical comfort receipts require actual prior gate chronology")
	day+=1;check(advance(a.owner,day,1024,true),"Next actual day")
	var blocked:Array=[]
	for p in a.survival.all_residents():blocked.append(p.entity_id)
	check(h.advance_day(day,a.survival,techs,"Medieval",blocked,[],career).ok and h.benefits().is_empty() and h.staff_assignments().is_empty(),"No unavailable identity or forced labor")
	check(a.survival.advance_day(day,80,h.benefits()).ok and a.stock.audit().valid,"No free effects after unavailable shifts")
	day+=1;check(advance(a.owner,day,1024,true),"Actual next available day")
	var prior_care:Array=[];var prior_workers:Array=[]
	for p in a.survival.all_residents().slice(0,10):prior_care.append(p.entity_id)
	for p in a.survival.all_residents().slice(10,15):prior_workers.append(p.entity_id)
	check(h.advance_day(day,a.survival,techs,"Medieval",prior_workers,prior_care,career).ok,"Actual comfort with existing care and work exclusions")
	for r in h.staff_assignments():check(r.entity_id not in prior_workers and r.entity_id not in prior_care,"Named paid staff never duplicates existing care or work")
	for r in h.view().visits:check(r.entity_id not in prior_workers and r.entity_id not in prior_care,"Named visit never duplicates existing care or work")
	check(h.benefits().size()+prior_care.size()<=48 and a.survival.advance_day(day,80,h.benefits()).ok and a.stock.audit().valid,"Combined daily benefit cap and real finite supply")
	print("CITY_HYGIENE_CARE_QA checks=",tested," failures=",failed)
	quit(1 if failed else 0)
