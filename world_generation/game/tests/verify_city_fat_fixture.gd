extends "res://game/tests/verify_citizen_hunting.gd"
## Exact original site and installed lamp share the actual seeded wild-deer
## specialist carcass stock ledger. Explicit accelerated QA points and
## construction crew fixture; no externally credited deer fat.
const City=preload("res://game/scripts/independent_session.gd")
const Extra=preload("res://game/scripts/city_oil_fixture_extras.gd")
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const Classifier=preload("res://game/scripts/city_playability.gd")
const Lighting=preload("res://game/scripts/city_outdoor_lighting.gd")
const BaseFlat=preload("res://game/tests/verify_city_blueprint_planning.gd")
const LightPanel=preload("res://game/scripts/construction_panel.gd")
func _clear_fixture(_a:float,_b:float,_c:float,_d:float,_day:int)->Dictionary:return {"ok":true,"clear":true,"status":"clear","reason":"QA flat no vegetation","obstruction_count":0,"obstructions":[]}
func _city_step(s,day:int)->bool:
 for i in 500:
  if s.synchronized(day):return true
  var r:Dictionary=s.advance(day,1000)
  if not r.ok:return false
 return false
func _named_fixture_test()->void:
 # Separate genuine named-city construction and public UI proof on explicit
 # flat QA terrain; there is no fat credit and fixture remains dark.
 var w:=BaseFlat.FlatWorld.new();var s:=City.new()
 check(w.configure_virtual(20261231) and s.configure(w),"Actual second V2 named workforce fixture")
 s.construction.require_site_clearance(_clear_fixture)
 var camp:Array=w.from_global_meters(750000,750000)
 check(s.found_camp(camp[0],camp[1]) and s.production.credit_external("hazelnut",12000,"fixture:fat:named-food") and s.production.credit_external("spring_water",12000,"fixture:fat:named-water"),"Thirty actual named citizens and finite survival stock")
 for i in 8:
  add_materials(s.production,s.construction.definition("BLD-000001"),"fat-named-home-"+str(i),3)
  var p:Array=w.from_global_meters(750030+i*9,750030)
  var r:Dictionary=s.command({"api":1,"action":"place","definition_id":"BLD-000001","lat":p[0],"lon":p[1],"accept_conditional":true},0)
  check(r.ok and s.command({"api":1,"action":"set_crew","instance_id":r.instance.id,"workers":1},0).ok,"Actual named housing plan")
  if not r.ok:return
 for day in range(1,21):
  if not _city_step(s,day):check(false,"Named city calendar");return
 check(s.camp.rank>=1 and s.research.restore({"schema":1,"earned":90,"spent":0,"last_day":20,"purchased":{},"legacy":[]},20,s.camp.rank,s.research.starter),"Actual Neolithic milestone before explicit QA research balance")
 # Existing gate method helper expects completed day20.
 check(buy(s.research,"outdoor_lighting",s.camp.rank) and buy(s.research,s.construction.research_family(Extra.FAT_ID),s.camp.rank),"Actual ordered methods")
 add_materials(s.production,s.construction.definition(Extra.FAT_ID),"fat-named-lamp",3)
 var p:Array=w.from_global_meters(750128,750070)
 var placed:Dictionary=s.command({"api":1,"action":"place","definition_id":Extra.FAT_ID,"lat":p[0],"lon":p[1],"accept_conditional":true},20)
 check(placed.ok,"Actual public named historical lamp placement")
 if not placed.ok:return
 var inst:String=placed.instance.id
 check(s.command({"api":1,"action":"set_crew","instance_id":inst,"workers":2},20).ok,"Actual named crew allocation")
 var complete:=0
 for day in range(21,32):
  if not _city_step(s,day):break
  if s.construction.is_operational(inst):complete=day;break
 check(complete>20,"Actual named workers complete paid site")
 if complete<=20:return
 check(s.production.credit_external("limestone",3,"fixture:fat:named-stone") and s.production.credit_external("common_reed_fiber",1,"fixture:fat:named-wick"),"Actual finite owned installation parts")
 var panel:=LightPanel.new();root.add_child(panel)
 check(panel.bind(s.construction,s.production,func():return s.context(p[0],p[1]),func(cmd):return s.command_outdoor_light(cmd,p[0],p[1],complete)),"Actual selected panel")
 panel.set_mobile_touch_style(48,14);panel.show();panel._switch_tab(1)
 check(panel.select_building_instance(inst) and panel._light_toggle.text=="Install fat fixture" and not panel._light_toggle.disabled and panel._light_toggle.custom_minimum_size.y>=48,"Actual 48px fat fixture install action")
 panel._light_toggle.pressed.emit()
 check(s.lighting.state(inst).commissioned and not s.lighting.state(inst).lit and s.production.available("deer_fat")==0,"Paid explicit UI installation, no free fuel")
 panel.free()

func buy(research,id:String,rank:int)->bool:
 if id.is_empty() or research.purchased.has(id):return true
 var n:Dictionary=research.nodes.get(id,{})
 if n.is_empty() or not buy(research,str(n.prior),rank):return false
 var r:Dictionary=research.buy(id,rank,20)
 if not r.ok:printerr("GATE ",id," ",r)
 return r.ok
func place_exact(w,owner,stock,camp,research,id:String)->String:
 var d:Dictionary=owner.definition(id);add_materials(stock,d,"fat-"+id,8)
 for distance in [30.0,50.0,80.0,105.0,130.0,160.0]:
  for bearing in 24:
   var angle:=float(bearing)*TAU/24.0
   var p:Array=w.geodesic(camp.point[0],camp.point[1],distance*cos(angle),distance*sin(angle))
   var q:Dictionary=owner.assess(id,p[0],p[1],20,research.techs(),"Neolithic",0)
   if not q.ok or q.result=="prohibited":continue
   var r:Dictionary=owner.place(id,p[0],p[1],20,research.techs(),true,"Neolithic",0)
   if not r.ok:continue
   check(owner.set_crew(r.instance.id,8).ok,"Explicit actual construction crew fixture")
   return str(r.instance.id)
 return ""
func run()->void:
 catalog=Catalog.new()
 var w:=V.new();check(w.configure_virtual(2026122947) and catalog.valid,"Actual deterministic world")
 var e:=Eco.new();check(e.initialize(w,Plants.new(w.world_seed),null,false),"Actual seeded ecology")
 e.tick=60*Eco.DAY_TICKS
 var selected:=seeded_game(w,e,60,"FAU-000030")
 check(not selected.is_empty(),"Actual reachable adult native deer")
 if selected.is_empty():quit(1);return
 var city:=City.new();check(city.configure(w),"Actual complete V2 catalog")
 def_data=city.definitions
 var camp:=Camp.new();camp.populate(selected.point[0],selected.point[1])
 var stock:=Production.new(catalog);check(advance_stock(stock,20),"Completed QA calendar before placement");var owner=make(w,stock,20,2);owner.assign_camp(camp.point)
 var research:=Research.new();research.bind(owner,catalog,["stone_tools"])
 check(research.restore({"schema":1,"earned":90,"spent":0,"last_day":20,"purchased":{},"legacy":[]},20,1,["stone_tools"]),"Explicit QA research points, ordinary costs")
 check(buy(research,"animal_processing",1) and buy(research,"outdoor_lighting",1) and buy(research,owner.research_family(Extra.FAT_ID),1) and buy(research,owner.research_family(Hunt.FAT_STATION),1),"Actual specialist and fixture methods")
 var station:=place_exact(w,owner,stock,camp,research,Hunt.FAT_STATION)
 var fixture:=place_exact(w,owner,stock,camp,research,Extra.FAT_ID)
 check(not fixture.is_empty() and not station.is_empty(),"Actual original lamp and curing hut placed in validated terrain")
 if fixture.is_empty() or station.is_empty():quit(1);return
 var source:=Supply.new(catalog)
 check(source.describe("deer_fat",owner,null,{"flora_revision":15,"city_v2":true}).source_chain_witness,"Exact native deer fat source witness")
 check(Classifier.building(owner.definition(Extra.FAT_ID),catalog,owner).effects==["paid_fuelled_fat_fixture"],"Exact historical playable classification")
 check(advance(owner,60,1000,true) and advance_stock(stock,60) and owner.is_operational(fixture) and owner.is_operational(station),"Actual paid staged sites complete")
 var row:Dictionary=owner.get_instance(fixture);var d:Dictionary=owner.definition(Extra.FAT_ID)
 for i in d.stages.size():check(stock.reservation("build:"+fixture+":stage:"+str(i)).status=="consumed","All historical stages paid")
 var lamps:=Lighting.new();check(lamps.configure(owner,stock,60),"Actual shared light owner");owner.set_outdoor_lighting(lamps)
 check(stock.credit_external("limestone",3,"fixture:fat:stone") and stock.credit_external("common_reed_fiber",1,"fixture:fat:wick") and stock.available("deer_fat")==0,"Finite owned install parts, no fat grant")
 check(lamps.commission_oil(fixture,research.techs(),"Neolithic").ok and stock.reservation(lamps.install_receipt(fixture)).requirements==Extra.bill(Extra.FAT_ID) and not lamps.state(fixture).lit,"Actual paid fixture, zero free light")
 check(stock.credit_external("flint",1,"fixture:fat:owned-tool"),"Explicit owned specialist tool")
 var hunt:Dictionary=e.advance_citizen_hunt(camp,owner,stock,research.techs(),"Neolithic",60)
 check(hunt.ok and hunt.advanced and hunt.resources.get("deer_fat",0)==2 and stock.available("deer_fat")==2,"Actual seeded carcass yields two exact deer fat units")
 if not hunt.ok or stock.available("deer_fat")!=2:printerr(hunt);quit(1);return
 for day in [61,62]:
  check(advance(owner,day,1000,true) and advance_stock(stock,day) and lamps.advance_day(day).ok and lamps.state(fixture).lit and stock.available("deer_fat")==62-day,"One actual deer fat stock unit per lit night")
 check(advance(owner,63,1000,true) and advance_stock(stock,63) and lamps.advance_day(63).ok and not lamps.state(fixture).lit,"Actual two-unit stock exhausted")
 check(stock.audit().valid,"Actual combined carcass and fixture stock conserved")
 for near in [true,false]:
  for lit in [true,false]:
   var mesh:=Extra.mesh(Extra.FAT_ID,lit,near)
   check(mesh!=null and mesh.get_aabb().position.y>=-.001 and mesh.get_aabb().position.y<=.002,"Exact authored mesh with real grounded pedestal")
 var saved:Dictionary=lamps.snapshot()
 check(saved.schema==3 and saved.fuel_receipts.size()==2 and saved.oil_installs.size()==1,"Two actual fat receipts, one installation")
 var clone_stock:=Production.new(catalog);var clone=make(w,clone_stock,0,2);clone.assign_camp(camp.point);clone.set_research_gates(research.gates)
 var restored:=Lighting.new()
 check(clone_stock.restore(JSON.parse_string(JSON.stringify(stock.snapshot()))) and clone.restore(JSON.parse_string(JSON.stringify(owner.snapshot()))) and restored.configure(clone,clone_stock,63) and restored.restore(JSON.parse_string(JSON.stringify(saved)),63) and restored.snapshot()==saved and restored.validate_extra_research(research.purchased),"Exact paid source/installed lighting save roundtrip")
 _named_fixture_test()
 print("CITY_FAT_FIXTURE_QA checks=",tested," failures=",failed," actual_hunt_fat=2 consumed=2")
 quit(1 if failed else 0)
