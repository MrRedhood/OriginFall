extends "res://game/tests/verify_finite_metal_import_modern.gd"
## Actual paid city stages, ordered oil research, exact original root sources,
## separately paid stationary fixture hardware and real sesame press fuel.
const Oil=preload("res://game/scripts/city_oil_fixture_extras.gd")
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const LightPanel=preload("res://game/scripts/construction_panel.gd")
const LightPresenter=preload("res://game/scripts/building_presenter.gd")
const LightArt=preload("res://game/ui/colony_art.gd")
func faces(mesh:Mesh)->int:
 var total:=0
 for i in mesh.get_surface_count():
  @warning_ignore("integer_division")
  total+=mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX].size()/3
 return total
func run()->void:
 for id in Oil.IDS:
  for near in [true,false]:
   for lit in [true,false]:
    var m:=Oil.mesh(id,lit,near)
    if not need(m!=null,"Original authored "+id):quit(1);return
    var index:int=(0 if near else 2)+int(lit)
    check(faces(m)==int(Oil.SPECS[id].tri[index])+(12 if id==Oil.IDS[0] else 0),"Exact original faces plus separately paid 12-triangle pedestal only")
    var emit:=0
    for j in m.get_surface_count():
     if (m.surface_get_material(j) as StandardMaterial3D).emission_enabled:emit+=1
    check(emit==int(lit),"Authored emission only in lit mesh")
    check(m.get_aabb().position.y>=-.001 and m.get_aabb().position.y<=.002,"Lamps physically grounded; pedestal contacts lamp base")
  check(LightArt.v1_picture(id)!=null,"Real original asset card "+id)
 w=FlatWorld.new();s=Session.new()
 if not need(w.configure_virtual(20261231) and s.configure(w),"Actual V2 city"):quit(1);return
 s.construction.require_site_clearance(_clear)
 var camp:Array=w.from_global_meters(750000,750000)
 if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"oil-housing") and s.production.credit_external("hazelnut",35000,"fixture:oil:food") and s.production.credit_external("spring_water",35000,"fixture:oil:water"),"Actual founder settlement with finite labelled inputs"):quit(1);return
 for i in 24:
  if not need(not request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8)*9).is_empty(),"Actual paid housing"):quit(1);return
 if not need(step_until(80) and s.camp.rank>=s.construction.ERA_ORDER.find("Classical"),"Actual elapsed Classical milestone"):quit(1);return
 if not need(s.research.restore({"schema":1,"earned":180,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit accelerated QA points"):quit(1);return
 var source:=Supply.new(s.catalog)
 for item in ["sesame_oil","clay_pot","common_reed_fiber","limestone"]:
  var route:=source.describe(item,s.construction,null,{"flora_revision":15,"city_v2":true})
  check(route.source_chain_witness,"Exact build-time source route "+item)
 var ids:Array=[];var coords:Array=[]
 for i in Oil.IDS.size():
  var id:String=Oil.IDS[i];var d:Dictionary=s.construction.definition(id)
  var evidence:Dictionary=Classifier.building(d,s.catalog,s.construction)
  check(Oil.matches(d,s.construction) and evidence.status==Classifier.PLAYABLE and evidence.effects==["paid_fuelled_oil_fixture"] and s.construction.research_family(id)==Oil.SPECS[id].gate,"Original canonical shell/gate and actual playable classification")
  check(buy_gate(str(Oil.SPECS[id].gate)) and seed_bill(id,1,"oil-"+id),"Original material entitlement")
  var inst:=request(id,750145+i*9,750120,4)
  if not need(not inst.is_empty(),"Actual original exterior placed"):quit(1);return
  ids.append(inst);coords.append(w.from_global_meters(750145+i*9,750120))
 # Build actual oil-press and pottery stations with original accepted roles.
 for def in ["BLD-000076","BLD-000040"]:
  check(buy_gate(s.construction.research_family(def)) and seed_bill(def,1,"oil-station-"+def),"Actual producer gate and original finite construction")
 var press:=request("BLD-000076",750160,750140,4)
 var kiln:=request("BLD-000040",750180,750140,4)
 if not need(not press.is_empty() and not kiln.is_empty() and step_until(day+14),"Actual named paid fixture and workshop construction"):quit(1);return
 for inst in ids+[press,kiln]:
  if not need(s.construction.is_operational(inst) and paid(inst),"Every actual stage paid and complete "+inst):quit(1);return
 for i in ids.size():
  var state:Dictionary=s.lighting.state(ids[i]);check(state.oil_extra and not state.commissioned and not state.lit and s.lighting.snapshot().schema==1,"Old shell is dark before researched installation")
  var action:Dictionary={"api":1,"action":"commission_oil_fixture","instance_id":ids[i]}
  check(not s.command_outdoor_light(action,coords[i][0],coords[i][1],day).ok,"Unresearched install blocked")
 check(buy_gate(Oil.GATE),"Actual sequential Bronze oil research")
 # Exact ordinary recipe inputs are explicit test stock; outputs are not.
 check(s.production.credit_external("sesame_seed",10,"fixture:oil:seed") and s.production.credit_external("alluvial_clay",8,"fixture:oil:clay") and s.production.credit_external("dry_firewood",2,"fixture:oil:wood"),"Explicit raw-material QA fixture")
 for gate in s.research.nodes:
  # Only exact actual recipe gates are purchased, no generic free recipe flags.
  var node:Dictionary=s.research.nodes[gate]
  if node.get("recipes",[]).any(func(r):return r.id in ["press_sesame_seed","clay_pot"]):check(buy_gate(gate),"Actual exact recipe gate")
 var oil_job:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":press,"recipe_id":"press_sesame_seed","workers":2},day)
 var pot_job:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":kiln,"recipe_id":"clay_pot","workers":2},day)
 if not need(oil_job.ok and pot_job.ok,"Actual named workshops produce fuel and ceramic hardware "+str([oil_job,pot_job])):quit(1);return
 if not need(step_until(day+3) and s.production.available("sesame_oil")==3 and s.production.available("clay_pot")>=6,"Actual recipe outputs from owned inputs"):quit(1);return
 check(s.production.credit_external("limestone",2,"fixture:oil:pedestal") and s.production.credit_external("common_reed_fiber",2,"fixture:oil:wick"),"Finite owned pedestal and wick parts")
 var panel:=LightPanel.new();root.add_child(panel)
 check(panel.bind(s.construction,s.production,func():return s.context(coords[0][0],coords[0][1]),func(cmd):return s.command_outdoor_light(cmd,coords[0][0],coords[0][1],day)),"Actual local construction panel")
 panel.set_mobile_touch_style(48,14);panel.show();panel._switch_tab(1)
 check(panel.select_building_instance(ids[0]) and panel._light_toggle.text=="Install oil fixture" and not panel._light_toggle.disabled and panel._light_toggle.custom_minimum_size.y>=48,"Real explicit installation button")
 panel._light_toggle.pressed.emit()
 var action:Dictionary={"api":1,"action":"commission_oil_fixture","instance_id":ids[1]}
 var far:Array=w.geodesic(coords[1][0],coords[1][1],200,0)
 check(not s.command_outdoor_light(action,far[0],far[1],day).ok,"Distance controls installation")
 check(s.command_outdoor_light(action,coords[1][0],coords[1][1],day).ok,"Actual second fixture installation")
 for i in ids.size():
  var inst:String=ids[i]
  check(s.lighting.state(inst).commissioned and not s.lighting.state(inst).lit,"Paid installed fixture still dark until next day")
  var receipt:Dictionary=s.production.reservation(s.lighting.install_receipt(inst))
  check(receipt.status=="consumed" and receipt.requirements==Oil.bill(Oil.IDS[i]),"Exact paid once-only hardware")
  action.instance_id=inst
  check(not s.command_outdoor_light(action,coords[i][0],coords[i][1],day).ok,"Duplicate installation denied")
  check(not s.construction.demolition_quote(inst,s.current_techs()).ok,"Persistent installed fixture history protected")
 check(s.lighting.snapshot().schema==3 and s.production.available("sesame_oil")==3,"No fuel debit or free light at install")
 check(step_until(day+1) and ids.all(func(id):return s.lighting.state(id).lit) and s.production.available("sesame_oil")==1,"Two paid nightly fuel receipts consume two actual press units")
 var presenter:=LightPresenter.new();root.add_child(presenter)
 if need(presenter.bind(w,s.construction),"Actual integrated building renderer"):
  presenter.bind_lighting(s.lighting)
  check(presenter.refresh(coords[0][0],coords[0][1],200).ok and ids.all(func(id):return "_off_" in str(presenter.view_snapshot().meshes.get(id,{}).get("mesh",""))),"Daylight renders original dark fixtures")
  presenter.set_lighting_night(true)
  check(presenter.refresh(coords[0][0],coords[0][1],200).ok and ids.all(func(id):return "_lit_" in str(presenter.view_snapshot().meshes.get(id,{}).get("mesh",""))),"Night shows actual funded authored mesh")
 presenter.free();panel.free()
 check(step_until(day+1) and s.production.available("sesame_oil")==0 and s.lighting.state(ids[0]).lit and not s.lighting.state(ids[1]).lit,"Third and final press unit funds exactly one fixture")
 check(step_until(day+1) and ids.all(func(id):return not s.lighting.state(id).lit),"Fuel shortage extinguishes both; no free oil")
 var save:Dictionary=normalized(s.lighting.snapshot());var stock:=preload("res://production_engine.gd").new(s.catalog);var owner:=Owner.new()
 check(stock.restore(normalized(s.production.snapshot())) and owner.configure(w,stock,s.definitions,0,2),"Actual paired stock and construction restore configured")
 owner.assign_camp(s.camp.point);owner.set_research_gates(s.research.gates)
 var clone:=Session.OutdoorLighting.new()
 check(owner.restore(normalized(s.construction.snapshot())) and clone.configure(owner,stock,day) and clone.restore(save,day) and clone.snapshot()==s.lighting.snapshot() and clone.validate_extra_research(s.research.purchased),"Exact schema3 installation and fuel restoration")
 var forged:=save.duplicate(true);forged.oil_installs.erase(ids[0])
 check(not clone.restore(forged,day),"Erasing paid installation proof rejected")
 forged=save.duplicate(true);forged.oil_installs[ids[0]]=day
 check(not clone.restore(forged,day),"Forged installation chronology rejected")
 check(s.production.audit().valid,"Actual conservation audit")
 print("CITY_OIL_FIXTURE_EXTRAS_QA checks=",checks," failures=",failures," fixtures=2 paid_installations=",save.oil_installs.size()," fuel_receipts=",save.fuel_receipts.size()," named_press_outputs=3")
 quit(1 if failures else 0)
