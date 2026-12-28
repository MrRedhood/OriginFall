extends SceneTree
const World=preload("res://planet_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Preview=preload("res://planet_preview.gd")
const Living=preload("res://game/scripts/living_world.gd")
const FarmPanel=preload("res://game/scripts/cultivation_panel.gd")
const SEED:=1234567
const ANCHORS=[[45429334,21792889],[44190214,21330888],[43242795,19989449],[34937845,121102983]]
var checks:=0
var failures:=0
func ck(value:bool,message:String)->void:
	checks+=1
	if not value:failures+=1;push_error(message)
func _initialize()->void:call_deferred("run")

func point(w,row:int,col:int)->Array[float]:
	var step:float=16.0/w.RADIUS_M
	var center:float=-PI/2+(row+.5)*step
	var columns:=maxi(1,roundi(TAU*w.RADIUS_M*cos(center)/16.0))
	return [-PI/2+(row+.15+.7*w.plant_noise(row,col,0,31))*step,(col+.15+.7*w.plant_noise(row,col,0,32))*TAU/columns-PI]

func find_hazel(w)->Dictionary:
	var tries:=0
	for coord in ANCHORS:
		var p:=point(w,coord[0],coord[1])
		var view=w.render_snapshot();view.set_anchor(p[0],p[1])
		for z in range(-3,4):
			for x in range(-3,4):
				for row in view.natural_instances(Vector2i(x,z),180):
					if row.asset=="PLT-000027":return row
	for i in range(w.environment.provinces.size()):
		if w.environment.provinces[i]!=6:continue
		var c:=Vector2i(i%World.WIDTH,i/World.WIDTH)
		var pos:Array=w.center(c)
		if not 27 in w.habitat.supplemental_flora_eligible(w.sample(pos[0],pos[1],180),pos[0],2):continue
		var view=w.render_snapshot();view.set_anchor(pos[0],pos[1])
		for z in range(-2,3):
			for x in range(-2,3):
				for row in view.natural_instances(Vector2i(x,z),180):
					if row.asset=="PLT-000027":return row
		tries+=1
		if tries>=80:break
	return {}

func advance(e,s,day:int)->bool:
	while int(e.tick)/Ecology.DAY_TICKS<day or e.fast_day>0:
		var a:Dictionary=e.advance_days(day,10000)
		if a.work==0:return false
	while not s.synchronized(day):
		var a:Dictionary=s.advance(day,10000)
		if not a.ok:return false
	return true

func run()->void:
	var w:=World.new()
	ck(w.new_world(SEED,2),"Real seed revision2 world")
	var s:=Session.new()
	var e:=Ecology.new()
	ck(s.configure(w) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.ensure_gathering(e),"Real independent session")
	var fruit:=find_hazel(w)
	ck(not fruit.is_empty(),"Actual authored hazelnut source generated")
	if fruit.is_empty():quit(1);return
	print("CULTIVATION_QA source=",fruit.id," lat=",fruit.lat," lon=",fruit.lon)
	var site:Array[float]=[]
	for offset in range(8,100,4):
		for direction in range(0,8):
			var angle:=direction*TAU/8.0
			var pos:Array[float]=w.geodesic(fruit.lat,fruit.lon,offset*cos(angle),offset*sin(angle))
			if s.cultivation._physical_site(pos[0],pos[1],0).is_empty() and not s.cultivation._natural_obstruction(pos[0],pos[1],e):
				site=pos;break
		if not site.is_empty():break
	ck(not site.is_empty(),"Real clear suitable site")
	if site.is_empty():quit(1);return
	var plant_cmd:Dictionary={"api":1,"action":"plant_hazel"}
	var old=s.snapshot(e)
	ck(old.schema==Session.SUPPLEMENTAL_SCHEMA and not old.has("cultivation"),"Unchanged pre-cultivation save schema")
	var old_session:=Session.new()
	ck(old_session.configure(w) and not old_session.load_snapshot(JSON.parse_string(JSON.stringify(old,"",true,true))).is_empty() and old_session.cultivation.rows.is_empty(),"Published pre-cultivation schema remains readable")
	old_session.close_site_clearance()
	ck(not s.command_cultivation(e,plant_cmd,site[0],site[1],0).ok,"Empty stock cannot invent a seed")
	var collected:=s.gather_plant(e,fruit,"edible",fruit.lat,fruit.lon)
	ck(collected.ok and collected.resource_id=="hazelnut" and int(collected.units)>1,"Actual finite canonical wild seed gathered")
	var owned:int=s.production.available("hazelnut")
	# Real UI dispatch: one button click spends exactly one actual owned seed.
	# Connect the actual preview context and command dispatcher used by the
	# player. No scene is fabricated to supply inventory or growth.
	var preview:=Preview.new()
	preview.world=w;preview.workshop=s
	preview.living=Living.new()
	preview.add_child(preview.living)
	preview.living.world=w;preview.living.ecology=e;preview.living.plants=e.plants;preview.living.ready_for_life=true
	w.set_anchor(site[0],site[1]);preview.target=Vector3.ZERO
	var panel:=FarmPanel.new();root.add_child(panel)
	panel.bind(preview._cultivation_view,preview._workshop_command)
	ck(not panel.plant_button.disabled,"Actual UI enables planting from owned seed")
	panel.plant_button.pressed.emit()
	ck(s.cultivation.rows.size()==1 and s.production.available("hazelnut")==owned-1 and s.production.audit().valid,"UI plants one exact canonical unit")
	var id:="PLOT-00001"
	ck(not s.command_cultivation(e,plant_cmd,site[0],site[1],0).ok and s.production.available("hazelnut")==owned-1,"Occupied plot; no repeated seed spend")
	ck(not s.command({"api":1,"action":"place","definition_id":"BLD-000001","lat":site[0],"lon":site[1],"accept_conditional":true},0).ok,"Construction overlap refused")
	var harvest_cmd:={"api":1,"action":"harvest_hazel","id":id}
	ck(not s.command_cultivation(e,harvest_cmd,site[0],site[1],0).ok and panel.harvest_button.disabled,"Immediate harvest refused")
	var planted_save=s.snapshot(e)
	ck(planted_save.schema==Session.CULTIVATION_SCHEMA,"New versioned payload records planted owner")
	var forged:Dictionary=planted_save.duplicate(true)
	forged.cultivation.rows[id].planted_day=-1
	ck(s.load_snapshot(forged).is_empty(),"Forged planting chronology rejected")
	forged=planted_save.duplicate(true)
	forged.cultivation.rows[id].lat=99
	ck(s.load_snapshot(forged).is_empty(),"Forged location rejected")
	forged=planted_save.duplicate(true);forged.schema=Session.SUPPLEMENTAL_SCHEMA;forged.erase("cultivation")
	ck(s.load_snapshot(forged).is_empty(),"Orphan cultivation seed receipt rejected")
	ck(advance(e,s,729),"Real accelerated 729-day ecology/workshop calendar")
	panel.refresh()
	ck(panel.harvest_button.disabled and not s.command_cultivation(e,harvest_cmd,site[0],site[1],729).ok,"One day before first crop still blocked")
	var path:="user://cultivation_qa_%d.json"%Time.get_ticks_usec()
	ck(s.save(e,path,{"lat":site[0],"lon":site[1],"zoom":150}),"Actual staged disk save at day 729")
	var restored:=s.restore_file(path)
	ck(not restored.is_empty(),"Actual validated disk restore")
	if restored.is_empty():quit(1);return
	e=restored.ecology;preview.living.ecology=e;preview.living.plants=e.plants
	ck(s.production.available("hazelnut")==owned-1 and s.cultivation.rows.size()==1,"Exact owner and stock survived restore")
	ck(advance(e,s,730),"Real day 730")
	panel.refresh()
	ck(not panel.harvest_button.disabled and panel.current_rows[0].state=="ready","Actual UI displays mature finite harvest")
	var far:=w.geodesic(site[0],site[1],500,0)
	ck(not s.command_cultivation(e,harvest_cmd,far[0],far[1],730).ok,"Distance-limited harvest")
	preview.target=Vector3(500,0,0)
	var forged_context:Dictionary=harvest_cmd.duplicate(true);forged_context["lat"]=site[0];forged_context["lon"]=site[1]
	ck(not preview._workshop_command(forged_context).ok,"Forged submitted actor location cannot bypass actual viewpoint")
	preview.target=Vector3.ZERO
	panel.harvest_button.pressed.emit()
	ck(s.production.available("hazelnut")==owned-1+18 and panel.harvest_button.disabled and s.production.audit().valid,"Actual UI yields 18 units once, exact debit/credit ledger")
	ck(not s.command_cultivation(e,harvest_cmd,site[0],site[1],730).ok,"No duplicate harvest")
	var harvested:=s.snapshot(e)
	forged=harvested.duplicate(true);forged.cultivation.rows[id].harvest_day=729
	ck(s.load_snapshot(forged).is_empty(),"Harvest chronology tampering refused")
	forged=harvested.duplicate(true)
	forged.production.external[s.cultivation._harvest_receipt(id)].quantity=19
	forged.production.inventory.hazelnut+=1
	ck(s.load_snapshot(forged).is_empty(),"Forged conserved but over-capacity harvest rejected")
	ck(s.save(e,path,{"lat":site[0],"lon":site[1],"zoom":150}),"Actual final disk save")
	restored=s.restore_file(path)
	ck(not restored.is_empty(),"Actual final disk restore")
	if not restored.is_empty():
		e=restored.ecology;preview.living.ecology=e;preview.living.plants=e.plants
		ck(not s.command_cultivation(e,harvest_cmd,site[0],site[1],730).ok and s.production.available("hazelnut")==owned+17,"No post-reload duplicate credit")
		ck(s.command_cultivation(e,plant_cmd,site[0],site[1],730).ok,"Finished plot permits a new crop with a new seed debit")
		ck(advance(e,s,1825),"Full real second harvest window elapsed")
		ck(not s.command_cultivation(e,{"api":1,"action":"harvest_hazel","id":"PLOT-00002"},site[0],site[1],1825).ok and s.production.available("hazelnut")==owned+16,"Expired crop cannot create free stock")
	for file in [path,path+".prev",path+".tmp",path+".prev.tmp"]:
		if FileAccess.file_exists(file):DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	panel.queue_free()
	preview.free()
	s.close_site_clearance()
	print("CULTIVATION_QA checks=",checks," failures=",failures," gathered=",owned," finite_yield=18 maturity_day=730 site=",site)
	quit(1 if failures else 0)
