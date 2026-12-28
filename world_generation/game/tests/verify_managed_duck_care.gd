extends "res://game/tests/verify_floating_stock_flora_revision7.gd"
const CareView=preload("res://game/scripts/living_view_source.gd")
func run()->void:
 var w=World.new()
 ck(w.new_world(1234567,8),"Actual generated rev8 world")
 var e=Ecology.new();var p=Plants.new(w.world_seed);var s=Session.new()
 ck(e.initialize(w,p) and s.configure(w) and s.ensure_gathering(e),"Actual empty ordinary independent owner")
 var shore:Array=[.606538434215469,-.329926230908300]
 var actor:Array=[]
 for distance in [8.0,16.0,32.0,64.0,128.0,256.0]:
  for i in range(8):
   var point:Array=w.geodesic(shore[0],shore[1],distance*sin(i*TAU/8),distance*cos(i*TAU/8))
   if e._hand_feed_route(point[0],point[1],point[0],point[1],0):actor=point;break
  if not actor.is_empty():break
 ck(not actor.is_empty(),"Actual eligible dry land care location")
 if actor.is_empty():quit(1);return
 print("CARE_SITE ",actor," shore ",shore," distance ",w.distance_m(actor[0],actor[1],shore[0],shore[1])," slope ",w.assess_site(actor[0],actor[1],2.0,180).slope_degrees)
 var source_id:="PLANT:1234567:121394857:128799186"
 var sources:=by_id(rows_at(w,shore[0],shore[1]))
 ck(sources.has(source_id),"Genuine floating source")
 if not sources.has(source_id):quit(1);return
 var row:Dictionary=sources[source_id]
 ck(e.managed_receipts.is_empty() and e.hand_feed_receipts.is_empty() and not s.feed_managed_animal(e,"nonexistent",actor[0],actor[1]).ok,"Ordinary world has no owned animals or fake stock")
 # Only the pre-existing explicit managed adapter admits animals in this fixture.
 var ids:Array=e.admit_managed("qa:real_adapter_ducks","PAN-000007",actor[0],actor[1],3,0)
 ck(ids.size()==3,"Explicit validated adapter receipt")
 if ids.size()!=3:quit(1);return
 var id:String=ids[0]
 print("CARE_INITIAL ",ids.map(func(k):return [k,e.entities[k].hunger,e.entities[k].life_stage,e.entities[k].represented_count]))
 for k in ids:
  if e.entities[k].hunger>320:id=k;break
 ck(e.entities[id].hunger>320,"Actual seeded hungry individual")
 ck(not s.feed_managed_animal(e,id,actor[0],actor[1]).ok,"No acquired feed rejected")
 var gathered:Dictionary=s.gather_plant(e,row,"edible",shore[0],shore[1])
 ck(gathered.ok and gathered.resource_id==Ecology.HAND_FEED_RESOURCE and gathered.units==10 and s.production.available(Ecology.HAND_FEED_RESOURCE)==10,"Genuine finite collected biomass")
 if not gathered.ok:quit(1);return
 var far:Array=w.geodesic(actor[0],actor[1],40,0)
 ck(not s.feed_managed_animal(e,id,far[0],far[1]).ok and not s.feed_managed_animal(e,"nonexistent",actor[0],actor[1]).ok,"Remote and unknown target refused")
 ck(not s.feed_managed_animal(e,id,row.lat,row.lon).ok,"Water actor refused")
 var obs:Dictionary={}
 for a in e.visible_snapshots(actor[0],actor[1],100,64,true):
  if a.id==id:obs=CareView.animal_observed(a)
 ck(obs.get("Managed duck feed eligible")==true,"Actual managed-only public observation")
 var hunger:int=e.entities[id].hunger
 var delivered:Dictionary=s.feed_managed_animal(e,id,actor[0],actor[1])
 print("CARE_DELIVERY ",delivered)
 ck(delivered.ok and e.entities[id].hunger==hunger and s.production.available(Ecology.HAND_FEED_RESOURCE)==9 and e.managed_feed["qa:real_adapter_ducks"]==0,"Single owned unit consumed with pending local serving, no instant health action")
 if not delivered.ok:quit(1);return
 var receipt:String=delivered.receipt_id
 ck(not s.feed_managed_animal(e,id,actor[0],actor[1]).ok and e.hand_feed_active.size()==1,"Second delivery denied while pending")
 var path:="user://managed_duck_pending.json";remove_file(path);remove_file(path+".prev")
 var saved_ok:bool=s.save(e,path,{"lat":actor[0],"lon":actor[1],"zoom":35.0})
 ck(saved_ok and s.production.audit().valid,"Actual pending save and conservation")
 if not saved_ok:
  print("CARE_SAVE_FAILURE ",s.save_status," audit ",s.production.audit())
  var raw:Dictionary=Session._read_verified_payload(path+".tmp").get("data",{})
  if not raw.is_empty():
   var p2=Plants.new(w.world_seed);var e2=Ecology.new();e2.initialize(w,p2)
   print("CARE_COMPONENTS shape ",s._ecology_shape_ok(raw.ecology)," care ",e2._validate_hand_feeds(raw.ecology,e2.archive,int(raw.ecology.tick))," ecology ",e2.restore(raw.ecology)," cross ",s._cross_owner_valid(raw,raw.water_service,s.cultivation))
  quit(1);return
 var saved:Dictionary=Session._read_verified_payload(path).data
 var forged:=saved.duplicate(true);forged.ecology.hand_feed_receipts[receipt].owner="forged"
 ck(s.load_snapshot(forged).is_empty(),"Wrong owner rejected")
 forged=saved.duplicate(true);forged.ecology.hand_feed_receipts[receipt].units=2
 ck(s.load_snapshot(forged).is_empty(),"Invalid units rejected")
 forged=saved.duplicate(true);forged.ecology.hand_feed_receipts[receipt].site_lat=e._float_hex(1.0)
 ck(s.load_snapshot(forged).is_empty(),"Invalid historical hand reach rejected")
 forged=saved.duplicate(true);forged.ecology.erase("hand_feed_receipts");forged.ecology.erase("hand_feed_schema")
 ck(s.load_snapshot(forged).is_empty(),"Orphan stock debit rejected")
 var restored:Dictionary=s.restore_file(path)
 ck(not restored.is_empty(),"Pending save restores")
 if restored.is_empty():quit(1);return
 e=restored.ecology
 ck(e.hand_feed_active[id]==receipt and e.hand_feed_receipts[receipt].state=="pending" and s.production.available(Ecology.HAND_FEED_RESOURCE)==9,"Exact one pending serving after restore")
 var previous:int=e.entities[id].hunger
 while e.tick<1:e.advance_to(1,1000)
 ck(e.hand_feed_receipts[receipt].state=="consumed" and not e.hand_feed_active.has(id) and e.entities[id].hunger<previous and s.production.available(Ecology.HAND_FEED_RESOURCE)==9,"Actual detailed actor eats its local serving and only once")
 ck(e.managed_feed["qa:real_adapter_ducks"]==0,"Legacy group stock remains unchanged")
 var another:String=ids[1] if id==ids[0] else ids[0]
 var a:Dictionary=e.entities[another]
 # Second actual command followed by accelerated elapsed game day.
 var next:Dictionary=s.feed_managed_animal(e,another,a.lat,a.lon)
 ck(next.ok,"Second independently targeted local serving")
 if not next.ok:quit(1);return
 day_to(e,s,1)
 ck(e.hand_feed_receipts[next.receipt_id].state=="consumed" and e.hand_feed_active.is_empty() and s.production.available(Ecology.HAND_FEED_RESOURCE)==8 and s.production.audit().valid,"Actual day advancement resolves serving without refund or duplication")
 var final:=s.snapshot(e)
 var rfinal:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(final,"",true,true)))
 ck(not rfinal.is_empty() and rfinal.ecology.hand_feed_receipts==e.hand_feed_receipts and s.production.available(Ecology.HAND_FEED_RESOURCE)==8,"Resolved ledger and stock persist exactly")
 if rfinal.is_empty():quit(1);return
 e=rfinal.ecology
 # Explicit terminal-event fixture tests loss without pretending it is an
 # organic mortality outcome. Stock was actually acquired, not injected.
 var extra:Array=e.admit_managed("qa:terminal_managed_duck","PAN-000013",actor[0],actor[1],1,0)
 ck(extra.size()==1,"Explicit existing managed drake adapter")
 if extra.size()!=1:quit(1);return
 var lost:Dictionary=s.feed_managed_animal(e,extra[0],actor[0],actor[1])
 ck(lost.ok,"Actual finite third serving")
 if not lost.ok:quit(1);return
 e._kill(e.entities[extra[0]],"qa terminal event fixture")
 ck(e.hand_feed_receipts[lost.receipt_id].state=="lost" and not e.hand_feed_active.has(extra[0]) and s.production.available(Ecology.HAND_FEED_RESOURCE)==7 and s.production.audit().valid,"Authoritative terminal event loses pending serving without refund")
 ck(not s.feed_managed_animal(e,extra[0],actor[0],actor[1]).ok,"Deceased animal cannot receive feed")
 var terminal_saved:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true)))
 ck(not terminal_saved.is_empty() and terminal_saved.ecology.hand_feed_receipts[lost.receipt_id].state=="lost" and s.production.available(Ecology.HAND_FEED_RESOURCE)==7,"Terminal care receipt persistence")
 print("MANAGED_DUCK_CARE actual checks=",checks," failures=",failures," records=",e.hand_feed_receipts)
 remove_file(path);remove_file(path+".prev");s.close_site_clearance()
 quit(1 if failures else 0)
