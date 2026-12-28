extends "res://tests/verify_cultivation.gd"
const CULT=preload("res://game/scripts/cultivation.gd")
const LOCS={"PLT-000005":[45429356,21792877,"raspberry",1608],"PLT-000008":[45429358,21792888,"wild_strawberry",205]}
func source_for(w,row:int,col:int,asset:String)->Dictionary:
 var p:=point(w,row,col);var view=w.render_snapshot();view.set_anchor(p[0],p[1])
 var id:="PLANT:%s:%s:%s"%[w.world_seed,row,col]
 for z in range(-1,1):
  for x in range(-1,1):
   for item in view.natural_instances(Vector2i(x,z),180):
    if item.id==id and item.asset==asset:return item
 return {}
func crop_index(panel,asset:String)->int:
 for i in range(panel.crop_options.size()):
  if panel.crop_options[i].asset==asset:return i
 return -1
func bind_current(preview,panel,w,s,e,site:Array)->void:
 preview.world=w;preview.workshop=s;preview.living.world=w;preview.living.ecology=e;preview.living.plants=e.plants;preview.living.ready_for_life=true
 w.set_anchor(site[0],site[1]);preview.target=Vector3.ZERO
 panel.refresh()
func remove_save(path:String)->void:
 for p in [path,path+".prev",path+".tmp",path+".prev.tmp"]:
  if FileAccess.file_exists(p):DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
func run()->void:
 var w:=World.new();ck(w.new_world(SEED,World.FLORA_CURRENT),"Actual current seeded world")
 var s:=Session.new();var e:=Ecology.new()
 ck(s.configure(w) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.ensure_gathering(e) and s.cultivation.berry_valid,"Actual independent crop owner initialized")
 var sources:Dictionary={};var sites:Dictionary={}
 for asset in LOCS:
  var spec:Array=LOCS[asset];var source:=source_for(w,spec[0],spec[1],asset)
  ck(not source.is_empty(),"Actual canonical seed-bearing wild source "+asset)
  if source.is_empty():quit(1);return
  sources[asset]=source
  var site:Array=w.geodesic(source.lat,source.lon,8,0);sites[asset]=site
  ck(s.cultivation._berry_site(asset,site[0],site[1],105).is_empty() and not s.cultivation._natural_obstruction(site[0],site[1]),"Actual clear eligible sowing site")
  var q:Dictionary=s.command_cultivation(e,{"api":1,"action":"plant_crop","asset":asset},site[0],site[1],0)
  ck(not q.ok and s.production.available(spec[2])==0,"No owned fruit no propagation")
  var receipt:Dictionary=s.gather_plant(e,source,"edible",source.lat,source.lon)
  ck(receipt.ok and receipt.resource_id==spec[2] and receipt.units==10 and s.production.audit().valid,"Actually gathered finite whole raw stock")
  ck(not s.command_cultivation(e,{"api":1,"action":"plant_crop","asset":asset},site[0],site[1],0).ok and s.production.available(spec[2])==10,"Actual unsuitable winter planting rejected")
  var base:Dictionary=s.cultivation._weather_base(site[0],site[1])
  for d in range(365):
   ck(s.cultivation._weather(site[0],site[1],d,base)==w.sample(site[0],site[1],180+d).climate,"Exact cheap replay equals full actual daily climate")
 ck(not s.command_cultivation(e,{"api":1,"action":"plant_crop","asset":"PLT-000075"},sites["PLT-000008"][0],sites["PLT-000008"][1],0).ok,"Unapproved Neolithic rice route cannot be unlocked")
 # Actual original hazel row included in same owner: unchanged nested schema1
 # before a new species exists; mixed schema2 retains exact original fields.
 var hazel:=source_for(w,45429355,21792877,"PLT-000027")
 ck(not hazel.is_empty() and s.gather_plant(e,hazel,"edible",hazel.lat,hazel.lon).ok,"Actual old raw hazel stock")
 var hazel_site:Array=w.geodesic(hazel.lat,hazel.lon,8,0)
 ck(s.command_cultivation(e,{"api":1,"action":"plant_hazel"},hazel_site[0],hazel_site[1],0).ok,"Original unchanged hazel plot")
 var old=s.snapshot(e)
 ck(old.cultivation.schema==CULT.SCHEMA and old.cultivation.rows["PLOT-00001"].size()==5,"Only legacy row writes exact old nested schema")
 var legacy_row:Dictionary=old.cultivation.rows["PLOT-00001"].duplicate(true)
 var restored:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(old,"",true,true)))
 ck(not restored.is_empty() and s.cultivation.snapshot()==old.cultivation,"Old hazel-only snapshot restored without migration")
 if restored.is_empty():quit(1);return
 e=restored.ecology
 ck(advance(e,s,105),"Real game calendar through winter")
 var preview:=Preview.new();preview.living=Living.new();preview.add_child(preview.living)
 var panel:=FarmPanel.new();root.add_child(panel)
 preview.world=w;preview.workshop=s;preview.living.world=w;preview.living.ecology=e;preview.living.plants=e.plants;preview.living.ready_for_life=true
 panel.bind(preview._cultivation_view,preview._workshop_command)
 var ids:Dictionary={}
 for asset in LOCS:
  var site:Array=sites[asset];bind_current(preview,panel,w,s,e,site)
  var index:=crop_index(panel,asset)
  ck(index>=0,"Actual crop choice exposed")
  if index<0:quit(1);return
  panel.crop_choices.select(index);panel.crop_choices.item_selected.emit(index)
  ck(not panel.plant_button.disabled and panel.overview.text.contains("suitable in-game days") and panel.overview.text.contains("No separate seed grant"),"Actual selected crop guide and owned stock")
  panel.plant_button.pressed.emit()
  var id:="PLOT-%05d"%s.cultivation.rows.size();ids[asset]=id
  ck(s.cultivation.rows[id].asset==asset and s.production.available(LOCS[asset][2])==9 and s.production.audit().valid,"Actual UI commits exactly one owned raw fruit")
  ck(not preview._workshop_command({"api":1,"action":"plant_crop","asset":asset,"lat":0,"lon":0}).ok and s.production.available(LOCS[asset][2])==9,"Overlap and forged coordinates cannot spend another stock unit")
  ck(not preview._workshop_command({"api":1,"action":"harvest_plot","id":id}).ok,"No instant growth harvest")
  ck(not s.command({"api":1,"action":"place","definition_id":"BLD-000001","lat":site[0],"lon":site[1],"accept_conditional":true},105).ok,"Crop footprint prevents construction overlap")
 var mixed=s.snapshot(e)
 ck(mixed.cultivation.schema==CULT.MULTI_SCHEMA and mixed.cultivation.policy==CULT.BERRY_POLICY and mixed.cultivation.rows["PLOT-00001"]==legacy_row,"Mixed schema keeps exact original hazel row")
 # Real interrupted one-day crop processing at one-unit budget.
 while int(e.tick)/Ecology.DAY_TICKS<106 or e.fast_day>0:
  var work:Dictionary=e.advance_days(106,10000)
  if work.work==0:break
 var partial:=false
 for i in range(1000):
  var q:Dictionary=s.advance(106,1)
  if not q.ok:break
  var left:int=s.cultivation.rows[ids["PLT-000005"]].checked_day;var right:int=s.cultivation.rows[ids["PLT-000008"]].checked_day
  if left!=right:
   partial=true;break
  if s.synchronized(106):break
 ck(partial and not s.synchronized(106),"One-budget actual partial crop work pending")
 var save:="user://berry_cultivation_qa.json";remove_save(save)
 var pending:Dictionary=s.snapshot(e)
 ck(s.save(e,save,{"lat":sites["PLT-000008"][0],"lon":sites["PLT-000008"][1],"zoom":150}),"Actual partially completed crop-day disk save")
 restored=s.restore_file(save)
 ck(not restored.is_empty() and s.cultivation.snapshot()==pending.cultivation and not s.synchronized(106),"Actual pending crop work restored exactly")
 if restored.is_empty():quit(1);return
 e=restored.ecology
 ck(advance(e,s,106),"Resume pending crop-day without duplicate work")
 for asset in LOCS:ck(s.cultivation.rows[ids[asset]].growth_days==1 and s.cultivation.rows[ids[asset]].checked_day==106,"Exactly one suitable day counted per plot")
 var current=s.snapshot(e)
 var fake:Dictionary=current.duplicate(true);fake.cultivation.rows[ids["PLT-000005"]].growth_days=7
 ck(s.load_snapshot(fake).is_empty(),"Forged otherwise valid climate-progress counter rejected")
 fake=current.duplicate(true);fake.cultivation.rows[ids["PLT-000008"]].asset="PLT-000075"
 ck(s.load_snapshot(fake).is_empty(),"Substitution to unavailable crop rejected")
 ck(advance(e,s,204),"Authoritative calendar before actual strawberry maturity")
 var strawberry:String=ids["PLT-000008"];var berry_site:Array=sites["PLT-000008"]
 ck(s.cultivation.rows[strawberry].growth_days==99 and not s.command_cultivation(e,{"api":1,"action":"harvest_plot","id":strawberry},berry_site[0],berry_site[1],204).ok,"Last actual growing day before maturity")
 ck(advance(e,s,205),"Actual day 205")
 bind_current(preview,panel,w,s,e,berry_site)
 panel.selected=strawberry;panel.refresh()
 ck(not panel.harvest_button.disabled and s.cultivation.rows[strawberry].mature_day==205,"Actual ripe strawberry visible in crop picker")
 var distant:Array=w.geodesic(berry_site[0],berry_site[1],500,0)
 ck(not s.command_cultivation(e,{"api":1,"action":"harvest_plot","id":strawberry},distant[0],distant[1],205).ok,"Remote harvest rejected")
 panel.harvest_button.pressed.emit()
 ck(s.production.available("wild_strawberry")==21 and s.production.audit().valid and panel.harvest_button.disabled,"Actual profile harvest 12 stock exactly once")
 ck(not preview._workshop_command({"api":1,"action":"harvest_plot","id":strawberry}).ok,"No repeated crop harvest")
 ck(advance(e,s,835),"Actual game days through year two")
 var raspberry:String=ids["PLT-000005"];var rs:Array=sites["PLT-000005"]
 ck(s.cultivation.rows[raspberry].growth_days<730 and s.cultivation.rows[raspberry].mature_day==-1 and not s.command_cultivation(e,{"api":1,"action":"harvest_plot","id":raspberry},rs[0],rs[1],835).ok,"Calendar duration alone cannot bypass paused weather growth")
 ck(s.save(e,save,{"lat":rs[0],"lon":rs[1],"zoom":150}) and s.production.audit().valid,"Actual mixed progressed crop save")
 restored=s.restore_file(save)
 ck(not restored.is_empty() and s.cultivation.rows[raspberry].mature_day==-1,"Exact dormant-season saved progress")
 if restored.is_empty():quit(1);return
 e=restored.ecology
 ck(advance(e,s,1607),"Actual calendar to last pre-maturity day")
 ck(s.cultivation.rows[raspberry].growth_days==729 and not s.command_cultivation(e,{"api":1,"action":"harvest_plot","id":raspberry},rs[0],rs[1],1607).ok,"730 suitable days exact not compressed")
 ck(advance(e,s,1608),"Actual final suitable growth day")
 bind_current(preview,panel,w,s,e,rs);panel.selected=raspberry;panel.refresh()
 ck(not panel.harvest_button.disabled and s.cultivation.rows[raspberry].mature_day==1608,"Mature raspberry real picker after 773 paused days")
 panel.harvest_button.pressed.emit()
 ck(s.production.available("raspberry")==21 and s.production.audit().valid,"Exact finite raspberry harvest")
 ck(not s.command_cultivation(e,{"api":1,"action":"harvest_plot","id":raspberry},rs[0],rs[1],1608).ok,"No duplicate raspberry harvest")
 var final=s.snapshot(e);fake=final.duplicate(true);fake.cultivation.rows[raspberry].mature_day=1607
 ck(s.load_snapshot(fake).is_empty(),"Forged mature chronology rejected even with conserved stock")
 ck(s.save(e,save,{"lat":rs[0],"lon":rs[1],"zoom":150}),"Actual final conservation save")
 restored=s.restore_file(save)
 ck(not restored.is_empty() and s.production.available("wild_strawberry")==21 and s.production.available("raspberry")==21 and s.cultivation.snapshot()==final.cultivation,"Exact final save/restore")
 panel.queue_free();preview.free();s.close_site_clearance()
 print("BERRY_CULTIVATION_QA checks=",checks," failures=",failures," strawberry_ready=205 raspberry_ready=1608 paused=773 final_stock=",s.production.inventory_snapshot())
 quit(1 if failures else 0)
