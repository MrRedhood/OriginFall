extends "res://game/tests/verify_berry_cultivation_ui.gd"
const Shed=preload("res://game/scripts/wildlife_shed_stock.gd")
const Session=preload("res://game/scripts/independent_session.gd")
func find_button(n:Node,label:String)->Button:
 if n is Button and (n.text==label or n.name=="WorldHUDGather"):return n
 for c in n.get_children():
  var b:=find_button(c,label)
  if b!=null:return b
 return null
func wait_focus(scene,lat:float,lon:float)->bool:
 var end:=Time.get_ticks_msec()+150000
 while Time.get_ticks_msec()<end:
  if scene.living!=null and scene.living.ready_for_life and scene.living.focus_job==null and scene.living.requested.is_empty() and scene.world.distance_m(scene.living.focus_lat,scene.living.focus_lon,lat,lon)<2 and scene.workshop.synchronized(scene._current_game_day()):return true
  await create_timer(.05).timeout
 return false

func run()->void:
 var scene=load("res://planet_preview.tscn").instantiate();root.add_child(scene)
 ck(await boundary(scene),"Actual ordinary reference world")
 if scene.workshop==null or not scene.workshop.ready:scene.queue_free();quit(1);return
 scene.living.game_speed=0
 var e=scene.living.ecology;var s=scene.workshop;var w=scene.world
 ck(e.shed_stock.active.is_empty() and e.shed_stock.claims.is_empty() and s.production.available(Shed.RESOURCE)==0,"No shed stock on arrival or automatic grant")
 # Find an existing ordinary wild cohort in an eligible real terrain,
 # without spawning any synthetic/managed actor. Focus actual world there.
 var chosen:Array=[]
 for i in range(w.environment.provinces.size()):
  if int(w.environment.provinces[i]) not in [1,2,4,6,21,22,23]:continue
  var pt:Array=w.center(Vector2i(i%w.WIDTH,i/w.WIDTH))
  var t:Vector2i=e.tile(pt[0],pt[1])
  if not e.shed_stock._season(e,pt[0],pt[1],Shed.FIRST_DAY):continue
  var planned:Array=e._planned_native_cohort(t,e.key(t))
  for row in planned:
   if row.get("species_key") in ["wild_61","wild_63","wild_66"] and e.shed_stock._season(e,row.lat,row.lon,Shed.FIRST_DAY):
    chosen=[row.lat,row.lon];break
  if not chosen.is_empty():break
 ck(not chosen.is_empty(),"Actual deterministic ordinary woodland bird cohort")
 if chosen.is_empty():scene.queue_free();quit(1);return
 scene._jump(chosen[0],chosen[1]);scene.zoom=35.0;scene._update_camera();await process_frame
 ck(await wait_focus(scene,chosen[0],chosen[1]),"Actual ordinary cohort focus")
 print("SHED_CHOSEN ",chosen," actual focus ",[scene.living.focus_lat,scene.living.focus_lon])
 if scene.living.focus_job!=null or not scene.living.requested.is_empty():scene.queue_free();quit(1);return
 var bird_count:=0
 for a in e.entities.values():
  if e.shed_stock._bird(e,a):
   bird_count+=1
   print("SHED_INITIAL_BIRD ",a.id," ",a.species_id," age ",a.age_days," climate ",w.sample(a.lat,a.lon,180+Shed.FIRST_DAY).get("climate",{}).get("season_slot")," health ",a.health)
 ck(bird_count>0 and e.managed_receipts.is_empty(),"Actual materialized wild birds, no synthetic stock")
 var day:int=scene._current_game_day();var site:Dictionary={};var second:Dictionary={}
 while day<40:
  day+=1
  if not await advance_actual(scene,day):ck(false,"Actual elapsed simulation budget");break
  if day==Shed.FIRST_DAY-1:ck(e.shed_stock.active.is_empty() and e.shed_stock.totals.emitted==0,"No passive stock before elapsed gate")
  for a in e.shed_stock.active.values():
   if e.shed_stock._route(e,e._float_from_hex(a.lat),e._float_from_hex(a.lon),e._float_from_hex(a.lat),e._float_from_hex(a.lon),day):
    if site.is_empty():site=a.duplicate(true)
    elif a.source_id!=site.source_id:second=a.duplicate(true)
  if not site.is_empty():break
  var live_birds:int=e.entities.values().filter(func(a):return a.alive and e.shed_stock._bird(e,a)).size()
  if day%3==0:print("SHED_DAY ",day," emitted ",e.shed_stock.totals," living_birds ",live_birds)
  if live_birds==0:break
 ck(not site.is_empty(),"Genuine seasonal shed event from actual living bird after elapsed time")
 if site.is_empty():scene.queue_free();quit(1);return
 var id:String=site.source_id;var actor:Dictionary=e.entities[site.actor_id]
 var lat:float=e._float_from_hex(site.lat);var lon:float=e._float_from_hex(site.lon)
 ck(int(site.day)>=Shed.FIRST_DAY and actor.alive and actor.shed_feather_count==1 and s.production.available(Shed.RESOURCE)==0 and w.distance_m(actor.lat,actor.lon,lat,lon)<.001,"Actual source position belongs to bird at emission, no inventory grant")
 var far:Array=w.geodesic(lat,lon,80,0)
 ck(not s.gather_loose(id,far[0],far[1],day).ok and e.shed_stock.active.has(id),"Remote pickup refused without debit")
 var path:="user://qa_wild_shed_pending.json";DirAccess.remove_absolute(ProjectSettings.globalize_path(path));DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".prev"))
 ck(s.save(e,path,{"lat":lat,"lon":lon,"zoom":35.0}),"Actual pending passive source save")
 var raw:Dictionary=Session._read_verified_payload(path).get("data",{})
 if raw.is_empty():print("SHED_SAVE_FAILURE ",s.save_status);scene.queue_free();quit(1);return
 var bad:=raw.duplicate(true);bad.ecology.shed_feathers.active[id].actor_id="W:forged"
 ck(s.load_snapshot(bad).is_empty(),"Forged actor source refused")
 bad=raw.duplicate(true);bad.ecology.shed_feathers.totals.emitted+=1
 ck(s.load_snapshot(bad).is_empty(),"Forged creation total refused")
 bad=raw.duplicate(true);bad.ecology.entities[site.actor_id].erase("shed_feather_last_day")
 ck(s.load_snapshot(bad).is_empty(),"Missing per-animal annual marker refused")
 bad=raw.duplicate(true);bad.ecology.shed_feathers.active[id].day=0
 ck(s.load_snapshot(bad).is_empty(),"Instant forged source chronology refused")
 # Independent real elapsed fork: leave the passive source untouched.
 var expiry_owner=Session.new();ck(expiry_owner.configure(w),"Separate actual persistence fork")
 var expiry_loaded:Dictionary=expiry_owner.load_snapshot(raw)
 ck(not expiry_loaded.is_empty(),"Exact uncollected fork restore")
 if expiry_loaded.is_empty():scene.queue_free();quit(1);return
 var expiry_ecology=expiry_loaded.ecology
 var expiry_day:int=int(site.day)+Shed.WINDOW_DAYS
 while int(expiry_ecology.tick)/expiry_ecology.DAY_TICKS<expiry_day:
  var d:int=int(expiry_ecology.tick)/expiry_ecology.DAY_TICKS+1
  var attempts:=0
  while int(expiry_ecology.tick)/expiry_ecology.DAY_TICKS<d and attempts<2000:expiry_ecology.advance_days(d,10000);attempts+=1
  if attempts>=2000:break
  attempts=0
  while not expiry_owner.synchronized(d) and attempts<2000:expiry_owner.advance(d,1000);attempts+=1
  if attempts>=2000:break
 ck(int(expiry_ecology.tick)/expiry_ecology.DAY_TICKS==expiry_day and not expiry_ecology.shed_stock.active.has(id) and expiry_ecology.shed_stock.totals.expired>0 and expiry_owner.production.available(Shed.RESOURCE)==0 and expiry_owner.production.audit().valid,"Actual uncollected material expires after exact elapsed window, no stock grant")
 var exp_actor:Dictionary=expiry_ecology.entity_record(site.actor_id)
 ck(not exp_actor.is_empty() and int(exp_actor.shed_feather_count)==1 and int(exp_actor.shed_feather_last_day)==int(site.day),"Same bird cannot reemit within its game year")
 var exp_snapshot:Dictionary=expiry_owner.snapshot(expiry_ecology)
 var exp_restored:Dictionary=expiry_owner.load_snapshot(JSON.parse_string(JSON.stringify(exp_snapshot,"",true,true)))
 ck(not exp_restored.is_empty() and exp_restored.ecology.shed_stock.totals==expiry_ecology.shed_stock.totals,"Expired conservation ledger persists")
 expiry_owner.close_site_clearance()
 var restored:Dictionary=s.restore_file(path)
 ck(not restored.is_empty() and restored.ecology.shed_stock.active.has(id) and restored.ecology.shed_stock.snapshot()==e.shed_stock.snapshot(),"Exact pending site restoration")
 if restored.is_empty():scene.queue_free();quit(1);return
 ck(scene.living.apply_independent_restore(restored),"Actual restored ecology bound")
 e=restored.ecology
 var before_detailed:Dictionary=e.shed_stock.snapshot()
 var next_tick:int=int(e.tick)+1
 while int(e.tick)<next_tick:e.advance_to(next_tick,10000)
 ck(e.shed_stock.snapshot()==before_detailed,"Detailed tick after accelerated day does not double-emit")
 scene._jump(lat,lon);await process_frame;ck(await wait_focus(scene,lat,lon),"Actual recorded shed location focus")
 var nearby:=find_button(scene,"Gather nearby")
 ck(nearby!=null,"Actual nearby collection toolbar")
 if nearby==null:scene.queue_free();quit(1);return
 scene.gather_panel.request_resource(Shed.RESOURCE);nearby.pressed.emit()
 var end:=Time.get_ticks_msec()+30000
 while Time.get_ticks_msec()<end and (scene.pending_discovery or not scene.gather_panel.visible):await process_frame
 var panel=scene.gather_panel
 var selected:=-1
 for i in range(panel.shown.size()):
  if panel.shown[i].id==id:selected=i;break
 ck(panel.visible and selected>=0,"Actual displayed finite nearby feather source")
 if selected<0:scene.queue_free();quit(1);return
 panel.list.select(selected);panel.list.item_selected.emit(selected)
 ck(panel.collect.text=="Collect one shed feather" and panel.detail.text.contains("Naturally shed") and panel.detail.text.contains("not renewed at this site"),"Actual explicit passive pickup explanation")
 var has_icon:bool=panel.visuals.resource_visual(Shed.RESOURCE).get("asset_id")=="PRS-000203" and panel.visuals.resource_icon(Shed.RESOURCE)!=null
 ck(panel.icon.visible==has_icon,"No substitute icon; exact bound resource art only when present")
 panel.collect.pressed.emit()
 end=Time.get_ticks_msec()+30000
 while Time.get_ticks_msec()<end and (scene.pending_loose!="" or scene.pending_discovery):await process_frame
 ck(s.production.available(Shed.RESOURCE)==1 and not e.shed_stock.active.has(id) and e.shed_stock.claims.size()==1 and s.production.audit().valid,"Exactly one actual external stock credit and site depletion")
 ck(not s.gather_loose(id,lat,lon,day).ok and s.production.available(Shed.RESOURCE)==1,"Consumed site cannot duplicate")
 var claims:Dictionary=e.shed_stock.claims.duplicate(true)
 var final:Dictionary=s.snapshot(e)
 bad=final.duplicate(true);bad.ecology.shed_feathers.claims.clear();bad.ecology.shed_feathers.totals.claimed=0;bad.ecology.shed_feathers.totals.expired+=1
 ck(s.load_snapshot(bad).is_empty(),"Orphan production external credit rejected")
 var final_restore:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(final,"",true,true)))
 ck(not final_restore.is_empty() and final_restore.ecology.shed_stock.claims==claims and s.production.available(Shed.RESOURCE)==1 and s.production.audit().valid,"Exact claimed site and inventory persisted")
 print("WILDLIFE_SHED_FEATHER checks=",checks," failures=",failures," day=",day," model=",site.model_id," source=",id," totals=",e.shed_stock.totals," icon=",has_icon," stock=",s.production.available(Shed.RESOURCE))
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path));DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".prev"))
 scene.queue_free();await process_frame;await process_frame;quit(1 if failures else 0)
