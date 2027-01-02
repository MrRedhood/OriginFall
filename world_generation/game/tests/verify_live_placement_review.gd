extends SceneTree
## Real construction and production owners with a deterministic terrain fixture
## for precise storm, slope and pointer-motion regressions. No owner bypass.
const Construction=preload("res://game/scripts/building_construction.gd")
const Production=preload("res://production_engine.gd")
const Catalog=preload("res://production_catalog.gd")
const PanelScript=preload("res://game/scripts/construction_panel.gd")
const Footprint=preload("res://game/scripts/site_footprint_preview.gd")
const TYPE="BLD-000001"

class FixtureWorld:
	extends RefCounted
	var world_seed:=42
	var anchor_lat:=0.0
	var anchor_lon:=0.0
	var anchor_height:=12.0
	var radius:=892062058.076
	var storm:=true
	var slope:=2.0
	var water_distance:=100.0
	var moisture:=0.4
	var submerged:=false
	var assessments:=0
	func assess_site(_lat:float,_lon:float,_width:float,_day:int)->Dictionary:
		assessments+=1
		return {"result":"prohibited" if submerged else "conditional" if storm else "suitable","slope_degrees":slope,"submerged":submerged,"soil":"loam","water_distance_m":water_distance,"landform":"plain","hazards":["seasonal wind"] if storm else []}
	func sample(_lat:float,_lon:float,_day:int)->Dictionary:
		return {"height":12.0,"water_height":12.0,"water":"river" if submerged else "none","soil_moisture":moisture,"biome":4,"climate":{}}
	func distance_m(a:float,b:float,c:float,d:float)->float:return sqrt(pow(a-c,2)+pow(b-d,2))*radius
	func local_xy(a:float,b:float)->Array:return [(b-anchor_lon)*radius,-(a-anchor_lat)*radius]
	func geodesic(a:float,b:float,x:float,z:float)->Array:return [a+z/radius,b+x/radius]

var checks:=0
var failed:=0
var ctx:Dictionary={}
var calls:Array=[]
var quote:Dictionary={}
var world:=FixtureWorld.new()
var stock
var owner
var panel
var outline
var clearance_block:=false
var clearance_assessments:=0

func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failed+=1;printerr("FAIL "+msg)
	else:print("PASS "+msg)
func _initialize()->void:call_deferred("run")
func _dispatch(cmd:Dictionary)->Dictionary:
	calls.append(cmd.duplicate(true))
	if cmd.action=="clear_site_obstruction":
		# The actual independent world clearance owner is covered separately by
		# verify_real_site_clearance_ui; this fixture tests only refusal to dispatch
		# a stale UI action. Never synthesize a successful harvest.
		return {"ok":false,"reason":"fixture does not authorize tree removal"}
	return owner.execute_command(cmd)
func _quote_update(q:Dictionary)->void:
	quote=q.duplicate(true)
	if q.is_empty():outline.clear()
	else:ck(outline.show_quote(world,q,int(ctx.day)),"real quote renders")
func _place_button()->void:panel._place.pressed.emit()
func _clearance(_a:float,_b:float,_w:float,_d:float,_day:int)->Dictionary:
	clearance_assessments+=1
	if not clearance_block:return {"ok":true,"clear":true,"status":"clear","reason":"","obstructions":[],"obstruction_count":0,"cache_hit":clearance_assessments%2==0}
	return {"ok":true,"clear":false,"status":"clearance_required","reason":"1 standing tree","obstruction_count":1,"cache_hit":clearance_assessments%2==0,"obstructions":[{"id":"FIXTURE-TREE","asset_id":"PLT-000149","name":"Mapped tree","latitude":0.0,"longitude":0.0,"distance_m":0.0,"stage":"mature","height_m":5.0,"reason":"mapped fixture obstruction","can_attempt_fell":true}]}
func _move(metres:float)->void:ctx.lon=metres/world.radius
func _same_state(a:Dictionary,b:Dictionary)->bool:return owner.snapshot()==a and stock.snapshot()==b
func run()->void:
	var catalog:=Catalog.new();stock=Production.new(catalog);owner=Construction.new()
	var defs:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	ck(owner.configure(world,stock,defs,0,2),"actual construction and stock owner")
	ctx={"lat":0.0,"lon":0.0,"day":0,"techs":[],"era":"Stone Age"}
	outline=Footprint.new();root.add_child(outline)
	panel=PanelScript.new();root.add_child(panel);panel.site_preview_changed.connect(_quote_update)
	ck(panel.bind(owner,stock,func():return ctx,_dispatch),"actual player panel bound")
	ck(panel.select_building_definition(TYPE),"stable building chosen")
	var before:Dictionary=owner.snapshot();var before_stock:Dictionary=stock.snapshot()
	ck(quote.status=="conditional" and panel._site_label.text.contains("seasonal wind") and panel._site_label.text.contains("Total work"),"authoritative caution and real work/material label")
	ck(panel._site_label.text.contains("Build queues the project") and panel._site_label.text.contains("Initial crew: 1") and panel._site_label.text.contains("First-stage work waits"),"shortage is scheduling feedback, not false site prohibition")
	var surveyed:Dictionary=panel._review_assessment.site_survey
	ck(surveyed.slope_deg==2.0 and surveyed.slope_limit_deg==12.0 and is_equal_approx(float(surveyed.area_m2),6.82) and surveyed.tile_count==null and surveyed.freshwater_distance_m==100.0 and surveyed.ground_moisture_index==0.4 and surveyed.elevation_m==12.0 and surveyed.surface_water_crossing==false,"Exact actual legacy site footprint/slope/freshwater/moisture/elevation survey")
	ck(panel._site_label.text.contains("Freshwater estimate: 100.0 m") and panel._site_label.text.contains("Ground moisture index: 40%") and panel._site_label.text.contains("Site rule: drained ground") and panel._site_label.text.contains("not access or potable supply"),"Honest readable survey detail")
	panel._set_review_mode(true);panel.refresh();await process_frame
	var receipt:Dictionary=panel._review_card.current
	ck(str(receipt.survey_brief).contains("3.1×2.2 m") and str(receipt.survey_brief).contains("2.0°/12.0°") and str(receipt.survey_water_note).contains("100.0 m") and str(receipt.survey_issue).contains("seasonal wind") and not receipt.total_materials.is_empty() and receipt.total_materials==panel._review_total and panel._review_card.full_detail.text.contains("Materials (needed / available now)") and panel._review_card.full_detail.text.contains("Total work:") and not panel._review_card.full_detail.text.contains("OriginCoin"),"Compact live survey retains actual caution and exact material/labor bill without currency fee")
	panel._set_review_mode(false);panel.refresh()
	ck(outline.marker.visible and outline.orientation_marker.visible and outline.marker.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()==48 and outline.orientation_marker.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()==9,"real bounded footprint and directional marker")
	_place_button()
	ck(calls.is_empty() and _same_state(before,before_stock) and panel.shown_state().message.contains("cautions"),"conditional without acknowledgment sends no command")
	panel._condition.button_pressed=true
	panel.refresh()
	ck(panel._condition.button_pressed,"identical live review preserves explicit acknowledgment")
	var initial:=world.assessments
	await create_timer(.43).timeout
	ck(world.assessments==initial,"stationary unchanged context does not repeated-assess")
	world.water_distance=125.0
	_place_button()
	ck(calls.is_empty() and _same_state(before,before_stock) and not panel._condition.button_pressed and panel._site_label.text.contains("Freshwater estimate: 125.0 m"),"Changed displayed survey refuses stale acknowledged placement before dispatch")
	world.water_distance=INF;world.slope=INF;panel.refresh()
	ck(panel._review_assessment.site_survey.freshwater_distance_m==null and panel._review_assessment.site_survey.slope_deg==null and panel._site_label.text.contains("Freshwater estimate: unknown") and panel._site_label.text.contains("?°/12.0°") and quote.status=="prohibited","Unavailable distance and slope never presented as measured zero or safe terrain")
	ck(not str(JSON.stringify(panel._review_assessment.site_survey)).contains("inf"),"Survey excludes non-finite values from receipt")
	world.water_distance=100.0;world.slope=2.0;panel.refresh();panel._condition.button_pressed=true
	# Simulate touch camera movement immediately before pressing, faster than the UI poll.
	_move(60)
	_place_button()
	ck(calls.is_empty() and _same_state(before,before_stock) and not panel._condition.button_pressed and quote.lon==ctx.lon,"stale rapid touch confirmation fails closed, correct new quote")
	ck(panel.shown_state().message.contains("Review"),"explicit stale review feedback")
	panel._condition.button_pressed=true
	_move(120)
	await create_timer(.44).timeout
	ck(quote.lon==ctx.lon and not panel._condition.button_pressed and outline.current.lon==ctx.lon,"live map target follows without explicit refresh")
	panel._condition.button_pressed=true
	panel._preview_action.pressed.emit()
	ck(panel._preview_cancelled and quote.is_empty() and not outline.marker.visible and not outline.orientation_marker.visible and panel._place.disabled,"cancel preview removes both ghost meshes")
	_place_button()
	ck(calls.is_empty() and _same_state(before,before_stock),"cancel preview never creates records or reserves stock")
	panel._preview_action.pressed.emit()
	ck(not panel._preview_cancelled and quote.lon==ctx.lon and not panel._condition.button_pressed,"resume preview freshly assesses")
	panel._condition.button_pressed=true
	panel._orientation_picker.select(1);panel._orientation_picker.item_selected.emit(1)
	var def:Dictionary=owner.definition(TYPE)
	ck(quote.orientation_deg==90 and quote.width_m==def.site_depth_m and quote.depth_m==def.site_width_m and not panel._condition.button_pressed,"rotate swaps exact site footprint and invalidates review")
	var tip:Vector3=outline.orientation_marker.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX][8]
	var center:Array=world.local_xy(ctx.lat,ctx.lon)
	ck(tip.x>center[0] and absf(tip.z-center[1])<.001,"cardinal east arrow rotates on actual measured geometry")
	# Same coordinates, changed slope/terrain. Confirm must not dispatch based
	# on the old accepted caution, even before polling or any main-scene dirty bit.
	panel._condition.button_pressed=true;world.slope=89.0
	_place_button()
	ck(calls.is_empty() and panel._place.disabled and quote.status=="prohibited" and panel._site_label.text.contains("slope exceeds"),"fresh authority blocks changed slope")
	world.slope=2.0;world.submerged=true;panel.refresh()
	ck(quote.status=="prohibited" and panel._site_label.text.contains("footprint crosses water"),"exact water blocker")
	world.submerged=false;world.storm=true;panel.refresh()
	panel._condition.button_pressed=true
	world.storm=false
	_place_button()
	ck(calls.is_empty() and quote.status=="suitable" and not panel._condition.button_pressed,"changed condition requires fresh review even if now suitable")
	# Actual stock change updates visible material quote without explicit refresh.
	var first:String=def.stages[0].materials.keys()[0]
	ck(stock.credit_external(first,1,"test:live-placement-stock:"+first),"actual finite resource credit")
	await create_timer(.44).timeout
	ck(int(panel._review_materials[first])==1,"bounded selected-material poll observes changed stock")
	# Explicit clearance fixture has a volatile cache flag; a repeated quote must
	# compare semantic conditions, not generation diagnostics.
	owner.require_site_clearance(_clearance);clearance_block=true;panel.refresh()
	ck(panel._clearance_picker.visible and not panel._clearance_button.disabled,"actual construction owner displays mapped blocker")
	_move(180);panel._clearance_button.pressed.emit()
	ck(calls.is_empty() and quote.lon==ctx.lon,"stale clear-site click never reaches dispatcher")
	clearance_block=false;panel.refresh()
	# Full real construction via the actual button, without injecting any stock
	# to force placement; planning itself is allowed despite first-stage shortage.
	before_stock=stock.snapshot()
	_place_button()
	ck(calls.size()==1 and owner.list_instances().size()==1 and stock.snapshot()==before_stock,"single actual planned record and zero reservation/debit")
	if owner.list_instances().is_empty():quit(1);return
	var b:Dictionary=owner.list_instances()[0]
	ck(b.status=="planned" and b.lon==ctx.lon and b.orientation_deg==90 and b.crew==1 and quote.status=="prohibited" and panel._site_label.text.contains("overlaps existing project") and not panel._site_label.text.contains(b.id),"stable reviewed position/rotation, overlap immediately reported")
	ck(panel._project_progress.value==0 and panel._work_label.text.contains("Remaining construction"),"real zero project progress and crew-hours")
	var totals:Dictionary={}
	for st in def.stages:
		for id in st.materials:totals[id]=int(totals.get(id,0))+int(st.materials[id])
	for id in totals:ck(stock.credit_external(id,int(totals[id]),"test:project-stock:"+id),"actual finite project input "+id)
	panel._switch_tab(1)
	ck(quote.is_empty() and not outline.orientation_marker.visible,"non-build tab cannot display stale ghost")
	panel._crew.value=2;panel._set_crew.pressed.emit()
	ck(owner.get_instance(b.id).crew==2,"actual crew assignment")
	var progress:Dictionary=owner.progress(b.id)
	for day in range(1,11):
		for _i in range(100):
			var r:Dictionary=owner.advance_budget(day,100)
			if not r.ok or not r.pending:break
		ctx.day=owner.current_day()
		if owner.is_operational(b.id):break
	panel.refresh()
	progress=owner.progress(b.id)
	ck(owner.is_operational(b.id) and progress.labor_done==progress.labor_total and panel._project_progress.value==100 and stock.audit().valid,"actual staged work complete and resource ledger conserved")
	panel._switch_tab(0);_move(240);world.storm=true;panel.refresh();panel._condition.button_pressed=true
	panel.hide()
	ck(quote.is_empty() and not outline.marker.visible and not panel._condition.button_pressed,"close clears review, geometry and acknowledgment")
	panel.show()
	ck(quote.lon==ctx.lon and not panel._condition.button_pressed,"reopen assesses fresh site")
	ck(panel.select_building_definition("PBL-000014") and panel._place.disabled and panel._site_label.text.contains("requires Industrial"),"existing Industrial era gate preserved")
	ctx.lat=NAN;panel.refresh()
	ck(quote.is_empty() and panel._place.disabled,"bad coordinate fails closed")
	# A direct owner rebind, without an intermediate stale-view error, must not
	# carry a checked conditional acknowledgement into an identical-looking world.
	ctx.lat=0.0;ctx.day=0;_move(300);world.storm=true
	var other_stock:=Production.new(catalog);var other_owner:=Construction.new()
	ck(other_owner.configure(world,other_stock,defs,0,2),"separate real owner")
	ck(panel.bind(other_owner,other_stock,func():return ctx,func(cmd):return other_owner.execute_command(cmd)),"separate owner bind")
	panel.select_building_definition(TYPE);panel._condition.button_pressed=true
	# Same context/terrain/catalog and another independent owner with equal stock.
	var third_stock:=Production.new(catalog);var third_owner:=Construction.new()
	ck(third_owner.configure(world,third_stock,defs,0,2),"third separate owner")
	ck(panel.bind(third_owner,third_stock,func():return ctx,func(cmd):return third_owner.execute_command(cmd)) and not panel._condition.button_pressed,"direct rebind discards old world's review")
	panel.queue_free();outline.queue_free();await process_frame
	print("LIVE_PLACEMENT_REVIEW checks=",checks," failures=",failed)
	quit(1 if failed else 0)
