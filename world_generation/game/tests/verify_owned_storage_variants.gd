extends "res://game/tests/verify_tailor_workshop_session.gd"
## Real owner, normal research purchases, exact paid named constructions,
## live player cache panel and bounded receipts; no fabricated output.
const Variant=preload("res://game/scripts/city_owned_storage_variants.gd")
const CacheAuthority=preload("res://game/scripts/local_basket_storage.gd")
const ORIGINAL_IDS=["PBL-000075","PBL-000078","PBL-000081","PBL-000083","PBL-000084","PBL-000085","PBL-000087","PBL-000089","PBL-000170"]
const Freight=preload("res://game/scripts/city_haul_catalog.gd")
const CachePanel=preload("res://game/scripts/local_basket_panel.gd")
func run()->void:
 if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
 root.size=Vector2i(640,320);await frames()
 w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
 if not need(w.configure_virtual(20270101) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual ordinary V2 game owners"):quit(1);return
 s.construction.require_site_clearance(_clear)
 # The original mixed-store/cargo fixture intentionally covers its exact
 # nine roles; crop/animal food custody owns a separate 26-site session.
 var ids:Array=ORIGINAL_IDS.duplicate()
 check(ids.size()==9 and ids.all(func(id):return id in Variant.ids()),"All original mixed stores remain in actual expanded owner roster")
 var unique:Dictionary={}
 var scope:={"city_v2":true,"flora_revision":Binding.LATEST_REVISION}
 var supply:=Supply.new(s.catalog)
 var profiles:=Profiles.new(s.catalog);profiles.construction_catalog=s.construction;profiles.bind_gameplay_scope(w,e,s.production)
 for id in ids:
  var d:Dictionary=s.construction.definition(id)
  var info:Dictionary=profiles.inspect(id)
  check(Shops.aux_matches(d) and Exteriors.matches(d) and d.role=="exterior" and Shops.aux_gate(id)==s.research.gates[id] and Classifier.building(d,s.catalog,s.construction).effects==["owned_storage","local_cargo_transfer"],"Exact historical site and actual finite custody effect/gate "+id)
  check(info.gameplay_connection.kind=="build" and info.construction_requirements.capacity==Shops.aux_capacity(id) and info.use.contains(Shops.aux_notes(id)),"Actual guide reports real custody only "+id)
  var forged:=d.duplicate(true);forged.site_width_m+=1
  check(not Shops.aux_matches(forged) and Classifier.building(forged,s.catalog,s.construction).status==Classifier.REFERENCE,"Altered footprint cannot acquire operation "+id)
  for rid in Shops.aux_resources(id):
   check(s.catalog.has_resource(rid),"Exact approved stock "+id+"/"+rid)
   unique[rid]=true
 for rid in unique:
  check(supply.describe(rid,s.construction,s.production,scope).source_chain_witness,"Existing genuine acquisition chain "+rid)
 for other in ["PBL-000079","PBL-000061","BLD-000641","BLD-000782","BLD-001826","BLD-006586"]:
  check(not Shops.aux_has(other) and Classifier.building(s.construction.definition(other),s.catalog,s.construction).status==Classifier.REFERENCE,"No unsupported retail, refrigeration, freight, salt or energy claim "+other)
 check(not Shops.aux_has("BLD-001441") and Trade.supports("BLD-001441") and Classifier.building(s.construction.definition("BLD-001441"),s.catalog,s.construction).effects==["finite_player_material_trade"],"New dry-shore merchant has exact paid trade role, not custody or cargo")
 var camp:Array=w.from_global_meters(750000,750000)
 if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"storage-homes") and s.production.credit_external("hazelnut",34000,"fixture:stores:food") and s.production.credit_external("spring_water",34000,"fixture:stores:water"),"Actual original founders and explicit finite input fixture"):quit(1);return
 var container:=Control.new();root.add_child(container);container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var desk:=Desk.new();container.add_child(desk)
 if not need(desk.bind(s.construction,s.production,func():return s.context(camp[0],camp[1])),"Actual ordinary construction panel"):quit(1);return
 desk.hide()
 var browser:=BuildMenu.new();browser.configure(container,desk);desk.catalog=browser
 browser.configure_research_shortcut(func(id):return s.research.locked_playable_building_family(id),func(id,family):return s.research.locked_playable_building_family(id)==family)
 if not need(browser.set_v1_mode(ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1"),"Real build catalog tier"):quit(1);return
 browser.open();browser.all_plans.set_pressed_no_signal(true);browser._refresh_access(true)
 for id in ids:
  browser.group="Stores";browser.search.text=id;browser._populate();await frames()
  var index:int=browser.matches.map(func(row):return row.id).find(id)
  if not need(index>=0,"Actual Stores card "+id):quit(1);return
  browser._select(index);await frames()
  check(browser.preview.disabled and browser.research_shortcut.visible and browser._shortcut_family==Shops.aux_gate(id) and browser.info.text.contains(Shops.aux_notes(id)),"Locked card identifies true custody and historical gate "+id)
 var homes:Array=[]
 for i in 24:
  var home:=request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.)*9)
  if not need(not home.is_empty(),"Actual paid initial home"):quit(1);return
  homes.append(home)
 if not need(step_with_ecology(20) and homes.all(func(id):return paid(id)),"Real named-worker housing"):quit(1);return
 if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit inherited research-point fixture"):quit(1);return
 if not need(step_with_ecology(210) and s.current_era()=="Modern" and s.living_population()>0,"Actual elapsed Modern milestone"):quit(1);return
 for id in ids:
  if not need(buy_gate(Shops.aux_gate(id)) and seed_bill(id,1,"storage:"+id),"Paid ordered original research and finite site bill "+id):quit(1);return
 browser.all_plans.set_pressed_no_signal(false);browser._refresh_access(true)
 for id in ids:
  browser.group="Stores";browser.search.text=id;browser._populate();await frames()
  var index:int=browser.matches.map(func(row):return row.id).find(id)
  if not need(index>=0,"Exact unlocked store card "+id):quit(1);return
  browser._select(index);await frames()
  check(not browser.preview.disabled and not browser.research_shortcut.visible,"Only actual paid gate unlocks "+id)
 container.queue_free();await frames()
 var sites:Dictionary={};var ordinal:=0
 for id in ids:
  var inst:=request(id,750110+(ordinal%3)*23,750100+floori(float(ordinal)/3.)*23,2)
  if not need(not inst.is_empty(),"Actual normal paid site "+id):quit(1);return
  sites[id]=inst;ordinal+=1
  var r:Dictionary=s.construction.get_instance(inst)
  check(not s.construction.local_cache_view(inst,r.lat,r.lon,day).get("ready",false),"Unfinished store never grants custody "+id)
 if not need(step_with_ecology(255) and sites.values().all(func(id):return s.construction.is_operational(id) and paid(id)),"Actual complete paid construction with named citizen workers"):quit(1);return
 var before_empty:=checkpoint()
 var shell:=before_empty.duplicate(true)
 var first_id:String=ids[0];var first_site:String=sites[first_id]
 for row in shell.construction.buildings:
  if row.id==first_site:row.accepted_techs.erase("research."+Shops.aux_gate(first_id))
 var old:Dictionary=s.load_snapshot(shell)
 if not need(not old.is_empty(),"Historical empty shell with no proven purchase preserved"):quit(1);return
 e=old.ecology
 var first:Dictionary=s.construction.get_instance(first_site)
 check(not s.construction.local_cache_view(first_site,first.lat,first.lon,day).get("ready",false) and s.haul._site(first_site,false).is_empty(),"Historical unproven shell stays inert in custody and cargo")
 var reload:Dictionary=s.load_snapshot(before_empty)
 if not need(not reload.is_empty(),"Restore original verified sites"):quit(1);return
 e=reload.ecology
 var deposits:Dictionary={}
 for id in ids:
  var inst:String=sites[id];var location:Dictionary=s.construction.get_instance(inst)
  var resource:String=Shops.aux_resources(id)[0]
  var qty:=5
  if not need(s.production.credit_external(resource,qty,"fixture:stores:actual-owned:"+id),"Explicit owned QA lot for normal transfer "+id):quit(1);return
  var stock_before:int=s.production.available(resource)
  var v:Dictionary=s.construction.local_cache_view(inst,location.lat,location.lon,day)
  if not need(v.ready and v.capacity==Shops.aux_capacity(id) and v.used==0,"Exact finite empty owner capacity "+id):quit(1);return
  var cmd:={"api":1,"action":"cache_deposit","instance_id":inst,"resource_id":resource,"units":qty,"serial":v.next_serial}
  var bad:=cmd.duplicate(true);bad.resource_id="acorn"
  check(not s.command_local_cache(bad,location.lat,location.lon,day).ok,"Reject unrelated resource "+id)
  bad=cmd.duplicate(true);bad.units=Shops.aux_lot(id)+1
  check(not s.command_local_cache(bad,location.lat,location.lon,day).ok,"Reject over-limit lot "+id)
  var panel:=CachePanel.new();root.add_child(panel)
  var replies:Array=[]
  panel.configure(func(raw:Dictionary):
   raw["api"]=1
   replies.append(s.command_local_cache(raw,location.lat,location.lon,day))
   panel.update_view(s.construction.local_cache_view(inst,location.lat,location.lon,day)))
  panel.position=Vector2.ZERO;panel.size=Vector2(400,300);panel.set_mobile_touch_style(48,14)
  panel.update_view(v);await frames()
  var found:=-1
  for i in panel.stock_picker.item_count:
   if panel.stock_picker.get_item_metadata(i)==resource:found=i;break
  if not need(found>=0,"Actual stock picker includes exact owned allowed goods "+id):quit(1);return
  panel.stock_picker.select(found);panel.amount.value=qty;panel._controls()
  panel.deposit.pressed.emit();await frames()
  if not need(replies.size()==1 and replies[0].ok and s.production.available(resource)==stock_before-qty,"Actual player cache control moves owned goods into finite custody "+id+" "+str(replies)):quit(1);return
  var receipt:String=replies[0].receipt
  deposits[id]=receipt
  var after:Dictionary=s.construction.local_cache_view(inst,location.lat,location.lon,day)
  check(after.used==qty and after.lots.size()==1 and after.lots[0].resource==resource and s.production.audit().valid,"Real exact visible stock and conserved ledger "+id)
  panel.queue_free();await frames()
 var saved:=checkpoint()
 var peer:Dictionary=s.load_snapshot(saved)
 if not need(not peer.is_empty(),"Exact full save and active store receipts roundtrip"):quit(1);return
 e=peer.ecology
 check(checkpoint()==saved,"Exact full receipt owner checkpoint replay")
 var forged_save:=saved.duplicate(true)
 for record in forged_save.construction.buildings:
  if record.id==first_site:record.accepted_techs.erase("research."+Shops.aux_gate(first_id))
 check(s.load_snapshot(forged_save).is_empty(),"Save with unproven historical shell and actual custody reservation rejected")
 for id in ids:
  var inst:String=sites[id];var loc:Dictionary=s.construction.get_instance(inst)
  var resource:String=Shops.aux_resources(id)[0];var old_amount:int=s.production.available(resource)
  var v:Dictionary=s.construction.local_cache_view(inst,loc.lat,loc.lon,day)
  check(v.used==5 and s.command_local_cache({"api":1,"action":"cache_retrieve","instance_id":inst,"lot_id":deposits[id]},loc.lat,loc.lon,day).ok and s.production.available(resource)==old_amount+5 and s.production.audit().valid,"Actual exact retrieval after save "+id)
 var cargo:=verify_cargo(sites)
 if not need(cargo,"Actual paid local logistics and filtered delivery"):quit(1);return
 print("OWNED_STORAGE_VARIANTS_QA checks=",checks," failures=",failures," sites=",sites.size()," witnessed_resources=",unique.size()," moved_units=",5*deposits.size()," cargo_units=11 cargo_sites=9 tier=",ProjectSettings.get_setting("application/config/v1_content_tier","legacy"))
 quit(1 if failures else 0)

func verify_cargo(sites:Dictionary)->bool:
 # Rebind the stated flat fixture after load, which creates a fresh owner.
 s.construction.require_site_clearance(_clear)
 if not need(buy_gate(str(s.research.gates.get(Freight.LOADING,""))) and seed_bill(Freight.LOADING,1,"stores:loading"),"Actual researched carrier depot bill"):return false
 var depot:=request(Freight.LOADING,750185,750078,3)
 if not need(not depot.is_empty() and step_with_ecology(day+12) and paid(depot) and s.construction.is_operational(depot),"Actual completed depot"):return false
 var dp:Dictionary=s.construction.get_instance(depot)
 var spec:=Freight.vehicle(Freight.SLEDGE)
 for resource in spec.materials:
  if not need(s.production.credit_external(resource,int(spec.materials[resource]),"fixture:stores:carrier:"+resource),"Exact owned carrier assembly input"):return false
 var carrier:Dictionary=s.command_haul({"api":1,"action":"haul_assemble","depot":depot,"type":Freight.SLEDGE,"serial":s.haul.vehicle_serial+1},dp.lat,dp.lon,day)
 if not need(carrier.ok and step_with_ecology(day+2),"Actual ordinary carrier assembly and named worker"):return false
 var vid:String=carrier.vehicle.id
 var owner_view:Dictionary=s.haul_view(dp.lat,dp.lon,day)
 # The expanded exact logistics catalog must exceed the public arbitrary
 # filter cap without hiding any actual admitted nearest endpoint.
 var exact_ids:Array=CacheAuthority.LOCAL_HAUL_ADDITIONS
 check(exact_ids.size()>32 and s.construction.building_view_nearest(dp.lat,dp.lon,320.0,48,exact_ids).is_empty(),"Public arbitrary type filter remains bounded")
 var actual_local:Array=s.construction.haul_building_view_nearest(dp.lat,dp.lon,320.0,48)
 check(actual_local.size()==sites.size() and actual_local.all(func(row):return row.id in sites.values()),"Trusted exact expanded local query returns precisely nine actual paid stores, no unrelated houses")
 check(s.construction.haul_building_view_nearest(dp.lat,dp.lon,320.0,49).is_empty() and s.construction.haul_building_view_nearest(dp.lat,dp.lon,INF,48).is_empty(),"Trusted logistics query preserves exact row and spatial bounds")
 for id in sites.values():
  check(owner_view.endpoints.any(func(row):return row.id==id and row.ready),"Real local haul UI endpoint "+str(id))
 var field:String=sites["PBL-000075"];var travel:String=sites["PBL-000087"]
 var near_general:Dictionary=s.construction.get_instance(field);var near_travel:Dictionary=s.construction.get_instance(travel)
 if not need(s.production.credit_external("dry_firewood",6,"fixture:stores:owned-cargo-firewood"),"Explicit finite owned cargo fixture"):return false
 var src:Dictionary=s.construction.local_cache_view(depot,dp.lat,dp.lon,day)
 var lot:Dictionary=s.command_local_cache({"api":1,"action":"cache_deposit","instance_id":depot,"resource_id":"dry_firewood","units":6,"serial":src.next_serial},dp.lat,dp.lon,day)
 if not need(lot.ok,"Actual owned cargo escrow at source"):return false
 var cmd:={"api":1,"action":"haul_request","source":depot,"destination":travel,"lot_id":lot.receipt,"vehicle_id":vid,"serial":s.haul.job_serial+1}
 check(not s.command_haul(cmd,dp.lat,dp.lon,day).ok,"Product-specific destination rejects unrelated fuel")
 cmd.destination=field
 var job:Dictionary=s.command_haul(cmd,dp.lat,dp.lon,day)
 if not need(job.ok and step_with_ecology(day+1),"Actual local route accepts valid owned lot"):return false
 var jid:String=job.job.id
 if not need(s.haul.jobs[jid].status=="outbound" and s.haul.jobs[jid].progress_m==60,"Actual named walking cargo, no teleport"):return false
 var in_flight:=checkpoint()
 var forged:=in_flight.duplicate(true)
 for row in forged.construction.buildings:
  if row.id==field:row.accepted_techs.erase("research."+Shops.aux_gate("PBL-000075"))
 check(s.load_snapshot(forged).is_empty(),"Unproven historical retail site with in-flight cargo invalidates save")
 var loaded:Dictionary=s.load_snapshot(in_flight)
 if not need(not loaded.is_empty(),"Actual in-flight paid cargo save roundtrip"):return false
 e=loaded.ecology
 if not need(step_with_ecology(day+2) and s.haul.jobs[jid].status=="delivered","Actual completed local cargo"):return false
 var received:Dictionary=s.construction.local_cache_view(field,near_general.lat,near_general.lon,day)
 check(received.used==6 and received.lots[0].resource=="dry_firewood" and s.production.audit().valid,"Exactly six units delivered, shared stock ledger conserved")
 if not need(s.production.credit_external("hemp_rope",5,"fixture:stores:owned-cargo-rope"),"Owned exact restocking stock"):return false
 lot=s.command_local_cache({"api":1,"action":"cache_deposit","instance_id":field,"resource_id":"hemp_rope","units":5,"serial":received.next_serial},near_general.lat,near_general.lon,day)
 if not need(lot.ok,"Actual general-store owned rope lot"):return false
 var rule:Dictionary=s.command_haul({"api":1,"action":"haul_replenish_set","source":field,"destination":travel,"resource":"hemp_rope","target":5,"retain":0},near_general.lat,near_general.lon,day)
 if not need(rule.ok and step_with_ecology(day+4),"Actual bounded local replenishment policy"):return false
 var done:Dictionary=s.construction.local_cache_view(travel,near_travel.lat,near_travel.lon,day)
 check(done.used==5 and done.lots.size()==1 and done.lots[0].resource=="hemp_rope" and s.haul.jobs.values().filter(func(row):return row.status=="delivered").size()==2,"Actual five exact goods auto-restocked to travel shop through finite named route")
 check(s.haul.worker_history.filter(func(row):return row.action=="haul cargo" and not str(row.entity_id).is_empty()).size()>=3 and s.production.audit().valid,"Actual named worker assignments and conserved cargo")
 var saved:=checkpoint()
 loaded=s.load_snapshot(saved)
 if not need(not loaded.is_empty(),"Actual completed cargo and policy full save"):return false
 e=loaded.ecology
 check(checkpoint()==saved,"Exact post-cargo state roundtrip")
 return true
