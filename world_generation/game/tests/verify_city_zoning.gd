extends "res://game/tests/verify_city_blueprint_planning.gd"
const Zone=preload("res://game/scripts/city_zoning_registry.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const Footprint=preload("res://game/scripts/site_footprint_preview.gd")
class ZoneTerrain extends FlatWorld:
	var steep_x:=-1.0
	func sample(lat:float,lon:float,day:int=0)->Dictionary:
		var q:Dictionary=super.sample(lat,lon,day)
		if steep_x>=0.0 and absf(float(global_meters(lat,lon)[0])-steep_x)<.25:q.height+=3.0
		return q
func run()->void:
	var w:=ZoneTerrain.new();check(w.configure_virtual(2026123155),"Deterministic bounded flat virtual tile fixture")
	var s:=PlotSession.new();check(s.configure(w),"Real construction and communal stock owners")
	if not s.ready:quit(1);return
	s.construction.require_site_clearance(_clear)
	var c=s.construction
	var camp:Array=w.from_global_meters(750100,750100)
	check(s.found_camp(camp[0],camp[1]),"Actual fixed thirty-person settlement")
	s.research.earned=30
	var gate:String=s.research.gates.get(Routes.ROAD_ID,"")
	check(not gate.is_empty() and _fixture_buy(s.research,gate,1),"Test-only explicit entitlement purchases real ordered transport research")
	check(s.production.credit_external("hazelnut",1200,"test:zoning-food") and s.production.credit_external("rainwater",1200,"test:zoning-water"),"Finite labeled reserve for actual crew")
	var zone:=Zone.new()
	var road:Dictionary=place(s,Routes.ROAD_ID,750000,750000)
	check(road.ok,"Actual advanced-era test-only road authorization "+str(road))
	if not road.ok:quit(1);return
	var t:Dictionary=road.instance.tiles
	var rect:Dictionary={"x":t.x+t.width,"z":t.z+2,"width":4,"depth":4}
	check(not zone.quote(w,c,0,"residential",rect).ok,"Planned road creates no zoning frontage")
	for stage in c.placement_definition(Routes.ROAD_ID).stages:
		for id in stage.materials:
			check(s.production.credit_external(str(id),int(stage.materials[id]),"test:zoning:"+str(stage.name)+":"+str(id)),"Finite actual road stage supplies")
	check(s.command({"api":1,"action":"set_crew","instance_id":road.instance.id,"workers":5},0).ok,"Actual road crew request")
	for d in range(1,26):
		if not _advance(s,d):break
		if c.is_operational(road.instance.id):break
	check(c.is_operational(road.instance.id),"Paid finite construction completes real maintained road")
	if not c.is_operational(road.instance.id):quit(1);return
	var day:int=c.current_day()
	var before:=_state(s)
	var a:Array=w.from_global_meters(float(rect.x)+.1,float(rect.z)+.1)
	var b:Array=w.from_global_meters(float(rect.x+3)+.9,float(rect.z+3)+.9)
	check(Zone.rect_points(w,a,b)==rect and Zone.rect_points(w,b,a)==rect,"Exact inclusive 1m corners, either drag direction")
	check(Zone.rect_points(w,a,w.from_global_meters(rect.x+33,rect.z+1)).is_empty(),"Over-limit rectangles rejected instead of silently clamped")
	var corner:Dictionary={"x":t.x+t.width,"z":t.z+t.depth,"width":2,"depth":2}
	check(not zone.quote(w,c,day,"residential",corner).ok,"Corner-only contact cannot authorize road frontage")
	check(not zone.quote(w,c,day,"residential",t).ok,"Road's own occupied tiles cannot be zoned")
	w.flooded=true
	check(not zone.quote(w,c,day,"residential",rect).ok,"Actual tile survey rejects wet ground")
	w.flooded=false
	w.steep_x=float(rect.x)+1.0
	var grade_block:Dictionary=zone.quote(w,c,day,"residential",rect)
	check(not grade_block.ok and float(grade_block.get("max_slope",0))>12.0,"Actual one-metre grade survey rejects a steep ridge inside zone")
	w.steep_x=-1.0
	check(not zone.quote(w,c,day+1,"residential",rect).ok,"Future unsynchronized site review rejected")
	var q:=zone.quote(w,c,day,"residential",rect)
	check(q.ok and q.frontage_m==4 and q.road_id==road.instance.id and q.max_slope==0.0,"Exact real positive road edge and surveyed grade")
	check(zone.commit(w,c,day,q).ok and zone.rows().size()==1,"Commit real reviewed residential annotation")
	check(not zone.commit(w,c,day,q).ok and not zone.quote(w,c,day,"office",rect).ok,"Duplicate and overlapping zoning rejected")
	for i in range(1,Zone.TYPES.size()):
		var r:Dictionary={"x":rect.x,"z":int(rect.z)+i*5,"width":4,"depth":4}
		var quote:=zone.quote(w,c,day,Zone.TYPES[i],r)
		check(quote.ok and zone.commit(w,c,day,quote).ok,"Actual distinct validated "+Zone.TYPES[i]+" zone")
	var selected:Dictionary=zone.at_point(w,a)
	check(selected.id==1 and selected.kind=="residential","Select actual exact rectangle at camera")
	var replacement:Dictionary={"x":rect.x,"z":rect.z,"width":6,"depth":4}
	q=zone.quote(w,c,day,"commercial",replacement,1)
	check(q.ok and zone.commit(w,c,day,q).ok and zone.record(1).tiles==replacement and zone.record(1).kind=="commercial","Edit category and rectangle under same stable identity")
	check(zone.nearby(w,a).size()==5 and zone.nearby(w,a)[0].zone_kind=="commercial","Nearby color-coded exact annotations")
	check(_state(s)==before and s.production.audit().valid,"Zone review and edits never mutate construction or stock")
	var saved:Dictionary=JSON.parse_string(JSON.stringify(zone.snapshot(w),"",true,true))
	var restored:=Zone.new();check(restored.restore(w,saved,day) and restored.snapshot(w)==zone.snapshot(w),"Exact round-trip persistent bounded annotations")
	var bad:Dictionary=saved.duplicate(true);bad.rows[1].tiles=bad.rows[0].tiles.duplicate(true)
	check(not restored.restore(w,bad,day) and restored.snapshot(w)==zone.snapshot(w),"Overlapping imported zone rejected atomically")
	bad=saved.duplicate(true);bad.rows[0].kind="tax_hub"
	check(not restored.restore(w,bad,day),"Unknown zone category rejected")
	bad=saved.duplicate(true);bad.rows[0].day=day+1
	check(not restored.restore(w,bad,day),"Future zone edit rejected")
	bad=saved.duplicate(true);bad.rows[0].tiles.x=w.side_length_m
	check(not restored.restore(w,bad,day),"Out-of-world imported footprint rejected")
	check(restored.erase(1) and not restored.erase(1) and restored.rows().size()==4 and _state(s)==before,"Remove only annotation; no demolition or material refund")
	var cap:Dictionary={"schema":1,"seed":str(w.world_seed),"next":129,"rows":[]}
	for i in 128:cap.rows.append({"id":i+1,"kind":"residential","day":day,"tiles":{"x":750000+i,"z":750100,"width":1,"depth":1}})
	check(Zone.valid_snapshot(w,cap,day),"Exactly 128 sparse nonoverlapping annotations fit save cap")
	cap.next=130;cap.rows.append({"id":129,"kind":"office","day":day,"tiles":{"x":750128,"z":750100,"width":1,"depth":1}})
	check(not Zone.valid_snapshot(w,cap,day),"129th annotation rejected by bounded save validation")
	# Actual UI controls wired to the identical registry and construction owner.
	var panel:=PlanningPanel.new();root.add_child(panel)
	var point_holder:={"p":a}
	panel.configure(func():return s,func():return point_holder.p)
	panel.configure_zoning(func():return zone)
	panel.layout_for_viewport(Vector2(640,320));panel.open_for_world()
	await process_frame;await process_frame
	var tabs:TabContainer=panel.find_child("PlanningTabs",true,false)
	tabs.current_tab=2;await process_frame
	var choose:Button=panel.find_child("ZoneSelect",true,false)
	choose.pressed.emit()
	check(panel._zone_selected==1 and panel._zone_kind.selected==Zone.TYPES.find("commercial"),"Actual existing Plan tab selects real zone")
	panel._zone_kind.select(Zone.TYPES.find("industrial"));panel._zone_kind.item_selected.emit(2)
	panel.find_child("ZoneReview",true,false).pressed.emit()
	check(not panel._zone_confirm.disabled and panel._zone_status.text.contains("Annotation only"),"Actual edit review bound to maintained road and tiles")
	panel._zone_confirm.pressed.emit()
	check(zone.record(1).kind=="industrial" and _state(s)==before,"Real zone UI commits edit without building or resource mutation")
	panel._zone_delete.pressed.emit()
	check(zone.record(1).is_empty() and zone.rows().size()==4,"Actual UI removes selected independent annotation")
	var ghost:=Footprint.new();root.add_child(ghost);await process_frame
	var rows:Array=zone.nearby(w,a)
	w.set_anchor(a[0],a[1])
	check(ghost.show_blueprint(w,rows,day) and ghost._strip_markers.size()==4 and not ghost._strip_markers[0].orientation_marker.visible,"Terrain-following colored local zone outlines without directional building arrows")
	ghost.queue_free();panel.queue_free();s.close_site_clearance();await process_frame
	print("CITY_ZONING_QA checks=",checks," failures=",failures)
	quit(1 if failures else 0)
