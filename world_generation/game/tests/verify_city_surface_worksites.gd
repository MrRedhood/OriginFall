extends SceneTree
const World=preload("res://game/scripts/virtual_world.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Assets=preload("res://game/scripts/city_surface_worksite_catalog.gd")
const Surface=preload("res://game/scripts/city_surface_worksites.gd")
const Catalog=preload("res://production_catalog.gd")
const Stock=preload("res://production_engine.gd")
const Build=preload("res://game/scripts/building_construction.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Survival=preload("res://game/scripts/city_citizen_survival.gd")
const Careers=preload("res://game/scripts/city_citizen_careers.gd")
const Money=preload("res://game/scripts/city_citizen_money.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")
const Art=preload("res://game/ui/colony_art.gd")
const Research=preload("res://game/scripts/settlement_research.gd")
# Exact seeded current V2 source witnesses, found by a bounded QA-only probe.
const WITNESS={
	"limestone":[43808683,87559669,0.000706305009627428,-0.000656295310564067,0.000706340881571213,-0.000656295310564067],
	"cobble":[43811962,87578895,0.000823929113298316,0.0000336658306682531,0.000823929113298316,0.0000337050656067679],
	"basalt":[43811962,87557801,0.000823929113298316,-0.00072301720862796,0.000823929113298316,-0.000722977973689445],
	"obsidian":[43811966,87567608,0.000824072601073533,-0.000371220936400038,0.000824072601073533,-0.000371181701461523],
	"river_sand":[43808685,87596252,0.000706412625458933,0.000655972462980881,0.000706451860397447,0.000655972462980881],
	"alluvial_clay":[43804467,87596256,0.000555094259924789,0.000655785610248531,0.000555122003215872,0.000655757866957448],
	"river_gravel":[43804466,87596256,0.000555068894630231,0.000655810975543236,0.000555096637921315,0.000655783232252153],
}
class Registry:
	var day:=0
	var people:Array[Dictionary]=[]
	func synchronized(d:int)->bool:return d==day
	func all_residents()->Array[Dictionary]:return people
	func workforce_residents()->Array[Dictionary]:
		var out:Array[Dictionary]=[]
		for p in people:
			if p.alive and day-int(p.birth_day)>=18*365:out.append(p)
		return out
var checks:=0
var failures:=0
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",msg)
	return ok
func _initialize()->void:call_deferred("run")
func advance_base(owner,e,loose,day:int,budget:int)->bool:
	for i in 5000:
		if int(e.tick)/Ecology.DAY_TICKS>=day:break
		e.advance_days(day,budget)
	if int(e.tick)/Ecology.DAY_TICKS!=day:return false
	for i in 5000:
		var r:Dictionary=owner.advance_calendar(day,budget)
		if not r.ok:return false
		if not r.pending:break
	for i in 5000:
		var r:Dictionary=loose.advance_budget(day,budget)
		if r.complete:break
	return owner.current_day()==day and loose.clock==day and not loose.pending
func run()->void:
	var world:=World.new();ck(world.configure_virtual(20261230),"Actual seeded current V2 world")
	var catalog:=Catalog.new();ck(catalog.valid,"Actual production catalog")
	var audit:=Assets.summary()
	ck(Assets.IDS.size()==7 and int(audit.audited)==30 and int(audit.mapped)==7 and int(audit.existing)==1 and int(audit.blocked)==22,"Exact source and current terrain capability audit")
	for id in ["BLD-000162","BLD-000163","BLD-000168","BLD-000171","BLD-000172","BLD-001709","BLD-001710"]:
		ck(not Assets.has(id) and Assets.mesh(id)==null,"No unsupported deep quarry or duplicate measured procedural site replacement")
	for resource in WITNESS:
		var p:Array=WITNESS[resource]
		var d:=Loose.geographic_source(world,p[0],p[1])
		ck(d.resource_id==resource and d.interval==0 and d.capacity>0 and world.valid_location(d.lat,d.lon),"Actual current V2 source "+resource)
	var stone_card:=Assets.picture("BLD-000161");var obsidian_card:=Assets.picture("BLD-000164")
	ck(stone_card!=null and obsidian_card!=null and stone_card.get_image().get_data()!=obsidian_card.get_image().get_data(),"Stone and obsidian starter shade camp schematics visually distinct")
	ck(Art.picture("BLD-000161")==stone_card and Art.v1_picture("BLD-000161")==stone_card and Art.picture("BLD-000164")==obsidian_card and Art.v1_picture("BLD-000164")==obsidian_card,"Both UI routes use exact correct camp schematic")
	ck(Assets.resources("BLD-000161")==["basalt","cobble","limestone"] and Assets.resources("BLD-000164")==["obsidian"],"Exact original finite surface source capabilities preserved")
	var session:=Session.new();ck(session.configure(world),"Actual full V2 catalog")
	var defs:Dictionary=session.definitions
	ck(defs.records.size()>=723 and 716 in defs.compatible_prefix_counts,"Exact predecessor 716 prefix")
	for i in Assets.IDS.size():ck(defs.records[716+i].id==Assets.IDS[i],"Exact appended authored identity")
	var old_defs:=defs.duplicate(true);old_defs.records.resize(716);old_defs.compatible_prefix_counts=old_defs.compatible_prefix_counts.filter(func(n):return int(n)<716)
	var old_owner:=Build.new();var new_owner:=Build.new();var old_stock:=Stock.new(catalog)
	ck(old_owner.configure(world,old_stock,old_defs,0,16) and new_owner.configure(world,old_stock,defs,0,16) and new_owner.restore(old_owner.snapshot()),"Exact previous catalog restore")
	var old_research:=Research.new();var new_research:=Research.new()
	old_research.bind(old_owner,catalog,Session.TECHS);new_research.bind(new_owner,catalog,Session.TECHS)
	for g in old_research.gates:ck(old_research.gates[g]==new_research.gates.get(g),"Historical research gate unchanged")
	var buildings:=0;var shifts:=0;var total_units:=0;var max_triangles:=0
	for id in Assets.IDS:
		var d:=Assets.definition(id);var mesh:=Assets.mesh(id);var card:=Assets.picture(id)
		ck(d.role=="surface_collection" and d.procedural_surface_worksite and card!=null and mesh!=null,"Actual authored site definition and bounded card")
		var n:=mesh.surface_get_array_len(0)/3;max_triangles=maxi(max_triangles,n)
		ck(n<=200 and mesh.get_aabb().position.y==0 and mesh.get_aabb().size.x<=d.site_width_m+.001 and mesh.get_aabb().size.z<=d.site_depth_m+.001,"Grounded measured exterior")
		for res in Assets.resources(id):ck(catalog.has_resource(res) and WITNESS.has(res),"Actual current V2 stock witness")
		ck(d.era=="Stone Age" and not new_research.gates.has(id) or d.era=="Neolithic" and new_research.gates.get(id)=="surface_collection","Actual progression gate")
		var resource:String="cobble" if id=="BLD-000161" else str(Assets.resources(id)[0]);var p:Array=WITNESS[resource];var source:=Loose.geographic_source(world,p[0],p[1])
		var stock:=Stock.new(catalog);var owner:=Build.new()
		ck(owner.configure(world,stock,defs,0,16),"Configured actual construction")
		owner.assign_camp([p[4],p[5]])
		var e:=Ecology.new();ck(e.initialize(world,Plants.new(world.world_seed),null,false),"Actual world ecology")
		var loose:=Loose.new(e,stock);var service:=Surface.new()
		ck(loose.valid and service.configure(world,stock,owner,loose),"Exact shared source owner")
		for stage in d.stages:
			for res in stage.materials:ck(stock.credit_external(res,int(stage.materials[res]),"fixture:build:"+str(checks)+":"+res),"Paid construction inputs")
		var placed:=owner.place(id,p[2],p[3],0,d.techs,true,d.era)
		ck(placed.ok,"Actual outdoor worksite placed "+id+" "+str(placed.get("reason","")))
		if not placed.ok:continue
		var inst:String=placed.instance.id
		ck(owner.set_crew(inst,2).ok,"Actual construction labor")
		for day in [1,2]:
			ck(advance_base(owner,e,loose,day,64) and service.advance_day(day,[],d.era,0).ok,"Complete shared day before staffing")
		ck(owner.is_operational(inst),"Actual staged worksite complete")
		if not owner.is_operational(inst):continue
		buildings+=1
		var at:Dictionary=owner.get_instance(inst)
		var view:=service.view(inst,at.lat,at.lon,2,d.era)
		ck(view.ready and view.candidates.size()<=25 and view.candidates.any(func(c):return c.id==source.id and c.stock==source.capacity and c.bind_ready),"Actual source choices bounded and verified")
		var far:=world.geodesic(at.lat,at.lon,400,0)
		ck(not service.bind_source(inst,source.id,far[0],far[1],2,d.era).ok,"Remote assignment rejected")
		ck(not service.bind_source(inst,"SITE:20261230:1:2:"+resource,at.lat,at.lon,2,d.era).ok,"Forged source denied")
		ck(service.bind_source(inst,source.id,at.lat,at.lon,2,d.era).ok and loose.sites.is_empty(),"Binding does not fabricate or reserve stock")
		# Real named career and wage owners. Fixture only activates currency for
		# testing; no claim of normal early-city research/coin unlock.
		var camp:=Camp.new();camp.populate(p[4],p[5])
		var surv:=Survival.new(world,stock,owner,camp)
		var registry:=Registry.new();registry.day=2;registry.people=surv.all_residents()
		var careers:=Careers.new(world,owner);var money:=Money.new(world,owner)
		ck(careers.restore(null,2,registry,null,null,null,null,null,{},null,null,null,service) and money.restore(null,2,registry,careers) and money.sync_currency(["research.currency_cloth"],registry,2),"Explicit finite trade reserve fixture; no prior fictional work")
		ck(careers.snapshot().schema==3 and money.snapshot().schema==Money.TRADE_ONLY_SCHEMA,"Previous save schemas remain exact before actual surface work")
		ck(advance_base(owner,e,loose,3,64),"Actual day without available named labor")
		ck(service.needs_workers(d.era) and service.advance_day(3,[],d.era,0).ok and careers.advance_day(3,registry,null,null,null,null,null,service).ok and money.advance_day(3,registry,careers).ok,"No work or wage without volunteers")
		registry.day=3
		ck(loose.sites.is_empty() and service.daily_assignments(3).is_empty(),"No invented source credit")
		ck(advance_base(owner,e,loose,4,64),"Actual next workday")
		var offers:=careers.surface_candidates(4,[],registry,null,32)
		ck(offers.size()>=2 and offers.all(func(w):return careers.willing(w,"surface_collector")),"Independent willing named adult offers")
		var result:=service.advance_day(4,offers,d.era,0)
		ck(result.ok and result.workers==2 and result.units==mini(4,3 if resource=="obsidian" else int(source.capacity)) and result.serial==2,"Actual bounded local collection and canonical receipt serial")
		if not result.ok or result.workers!=2:continue
		ck(careers.advance_day(4,registry,null,null,null,null,null,service).ok and money.advance_day(4,registry,careers).ok,"Actual named work and paid shift")
		registry.day=4
		shifts+=int(result.workers);total_units+=int(result.units)
		ck(stock.available(resource)==int(result.units) and loose.sites[source.id].remaining==int(source.capacity)-int(result.units) and stock.audit().valid and money.audit().valid,"Exact single-owner source and currency conservation")
		for row in service.daily_assignments(4):
			ck(service.proof(row.entity_id,4)==row and careers.profile(row.entity_id).current_role=="Surface collector" and money.snapshot().accounts[row.entity_id].due.surface_collector==0,"Actual source and role without automatic salary")
		ck(careers.snapshot().schema==5 and money.snapshot().schema==Money.TRADE_ONLY_SCHEMA,"Conditional surface save versions")
		var old:=service.snapshot()
		ck(not service.advance_day(4,offers,d.era,2).ok and service.snapshot()==old,"No duplicate same-day execution")
		var c2:=Careers.new(world,owner);var m2:=Money.new(world,owner);var s2:=Surface.new()
		ck(s2.configure(world,stock,owner,loose,4) and s2.restore(JSON.parse_string(JSON.stringify(old)),4,2),"Exact paired proof restore")
		ck(c2.restore(JSON.parse_string(JSON.stringify(careers.snapshot())),4,registry,null,null,null,null,null,{},null,null,null,s2) and m2.restore(JSON.parse_string(JSON.stringify(money.snapshot())),4,registry,c2),"Exact career and trade-only money restore")
		var tamper:Dictionary=old.duplicate(true);tamper.history[0].units+=1
		ck(not s2.restore(tamper,4,2),"Forged extra material rejected")
		tamper=old.duplicate(true);tamper.history.append(tamper.history[0])
		ck(not s2.restore(tamper,4,2),"Duplicate proof rejected")
		var invalid_career:Dictionary=careers.snapshot();invalid_career.records.erase(service.daily_assignments(4)[0].entity_id)
		ck(not c2.restore(invalid_career,4,registry,null,null,null,null,null,{},null,null,null,s2),"Erased actual worker rejected")
		if id==Assets.IDS[0]:
			var presenter:=Presenter.new();root.add_child(presenter)
			ck(presenter.bind(world,owner) and presenter.refresh(at.lat,at.lon,200).ok and presenter.view_snapshot().meshes.has(inst) and Art.v1_picture(id)!=null,"Actual integrated source exterior and card")
			presenter.free()
		e=null;loose=null;service=null;surv=null
	ck(buildings==7 and shifts==14,"All seven authored sites actually constructed and staffed")
	print("CITY_SURFACE_WORKSITE_QA checks=",checks," failures=",failures," built=",buildings," shifts=",shifts," finite_units=",total_units," max_triangles=",max_triangles)
	quit(1 if failures else 0)
