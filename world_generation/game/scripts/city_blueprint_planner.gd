extends RefCounted
## Bounded, construction-only district clipboard. Never copies owners, occupants,
## stock, receipts, buildings' progress, research, jobs or simulation clocks.
## All placements use the ordinary session command boundary; an unexpected
## late rejection stops explicitly, retaining only valid accepted plans.
const Tile=preload("res://game/scripts/construction_tiles.gd")
const Coin=preload("res://game/scripts/city_citizen_money.gd")
const Playability=preload("res://game/scripts/city_playability.gd")
const Plots=preload("res://game/scripts/livestock_plot_catalog.gd")
const MAX_SIDE:=240
const MAX_PLANS:=24
const MAX_COST_IDS:=256
const SCHEMA:=1
static func fail(reason:String)->Dictionary:return {"ok":false,"reason":reason,"rows":[],"pending":false}
static func _whole(v:Variant,lo:int,hi:int)->bool:return (v is int or v is float) and is_finite(float(v)) and float(v)==floorf(float(v)) and v>=lo and v<=hi
static func _coord(v:Variant)->bool:return v is Array and v.size()==2 and (v[0] is int or v[0] is float) and (v[1] is int or v[1] is float) and is_finite(float(v[0])) and is_finite(float(v[1])) and absf(float(v[0]))<=PI/2 and absf(float(v[1]))<=PI
static func _session(session,day:int)->bool:return session!=null and session.ready and not session.extinct() and session.synchronized(day) and Tile.enabled(session.world)
static func _contained(a:Dictionary,b:Dictionary)->bool:return a.x>=b.x and a.z>=b.z and a.x+a.width<=b.x+b.width and a.z+a.depth<=b.z+b.depth
static func _rect(world,a:Array,b:Array)->Dictionary:
	var p:Array=world.global_meters(float(a[0]),float(a[1]));var q:Array=world.global_meters(float(b[0]),float(b[1]))
	if p.size()!=2 or q.size()!=2 or not is_finite(p[0]) or not is_finite(p[1]) or not is_finite(q[0]) or not is_finite(q[1]):return {}
	var x:=floori(minf(p[0],q[0]));var z:=floori(minf(p[1],q[1]));var w:=floori(maxf(p[0],q[0]))-x+1;var d:=floori(maxf(p[1],q[1]))-z+1
	if x<0 or z<0 or w<1 or d<1 or w>MAX_SIDE or d>MAX_SIDE or x+w>world.side_length_m or z+d>world.side_length_m:return {}
	return {"x":x,"z":z,"width":w,"depth":d}
static func copy(session,a:Variant,b:Variant,day:int)->Dictionary:
	if not _session(session,day):return fail("Use a synchronized independent tile-map settlement.")
	if not _coord(a) or not _coord(b):return fail("Select two valid map corners.")
	var bounds:=_rect(session.world,a,b)
	if bounds.is_empty():return fail("Select a rectangle inside the map, at most %d × %d tiles."%[MAX_SIDE,MAX_SIDE])
	var selected:Dictionary=session.construction.blueprint_selection(bounds,MAX_PLANS)
	if not selected.ok:return fail(str(selected.reason))
	var rows:Array=selected.rows
	if rows.is_empty():return fail("No complete construction footprints in the selection.")
	var layout:Dictionary={"schema":SCHEMA,"width":bounds.width,"depth":bounds.depth,"rows":rows}
	var invalid:=_validate_layout(session,layout)
	if not invalid.is_empty():return fail(invalid)
	return {"ok":true,"reason":"Copied %d building blueprints; no materials, citizens or built structures copied."%rows.size(),"layout":layout,"source_bounds":bounds,"count":rows.size()}
static func _validate_layout(session,layout:Variant)->String:
	if not layout is Dictionary or layout.size()!=4 or layout.get("schema")!=SCHEMA or not _whole(layout.get("width"),1,MAX_SIDE) or not _whole(layout.get("depth"),1,MAX_SIDE) or not layout.get("rows") is Array or layout.rows.is_empty() or layout.rows.size()>MAX_PLANS:return "Invalid or oversized clipboard."
	var whole:Dictionary={"x":0,"z":0,"width":int(layout.width),"depth":int(layout.depth)}
	var seen:Array=[];var playable:Dictionary={};var c=session.construction
	for raw in layout.rows:
		if not raw is Dictionary or raw.size()!=9 or not raw.get("definition_id") is String or raw.definition_id.length()>64 or not raw.get("material_plan") is String or raw.material_plan.length()>64 or not c.valid_orientation(raw.get("orientation_deg")):return "Invalid blueprint row."
		var r:Dictionary=raw
		if not _whole(r.get("x"),0,MAX_SIDE-1) or not _whole(r.get("z"),0,MAX_SIDE-1) or not _whole(r.get("width"),1,MAX_SIDE) or not _whole(r.get("depth"),1,MAX_SIDE) or not _whole(r.get("plot_width"),0,200) or not _whole(r.get("plot_depth"),0,200):return "Invalid footprint or plot size."
		var rect:Dictionary={"x":int(r.x),"z":int(r.z),"width":int(r.width),"depth":int(r.depth)}
		if not _contained(rect,whole):return "A footprint extends beyond its clipboard."
		if not Plots.is_plot(r.definition_id) and (r.plot_width!=0 or r.plot_depth!=0):return "Fixed building cannot carry a custom plot size."
		var d:Dictionary=c.placement_definition(r.definition_id,r.plot_width,r.plot_depth)
		if d.is_empty() or Tile.dimensions(d,int(r.orientation_deg))!=Vector2i(rect.width,rect.depth):return "A blueprint footprint is no longer compatible with the catalog: "+r.definition_id
		if session.research!=null:
			# Operational classification is immutable for a validated definition
			# ID. Repeated house archetypes need not re-scan recipe bindings.
			if not playable.has(r.definition_id):playable[r.definition_id]=Playability.building(d,session.production.catalog,c).status==Playability.PLAYABLE
			if not playable[r.definition_id]:return "Reference-only design cannot be pasted as an operating building: "+r.definition_id
		for prior in seen:
			if Tile.overlaps(rect,prior):return "Clipboard contains overlapping footprints."
		seen.append(rect)
	return ""
static func _rotate(r:Dictionary,w:int,d:int,rotation:int)->Dictionary:
	match rotation:
		90:return {"x":d-int(r.z)-int(r.depth),"z":int(r.x),"width":int(r.depth),"depth":int(r.width)}
		180:return {"x":w-int(r.x)-int(r.width),"z":d-int(r.z)-int(r.depth),"width":int(r.width),"depth":int(r.depth)}
		270:return {"x":int(r.z),"z":w-int(r.x)-int(r.width),"width":int(r.depth),"depth":int(r.width)}
	return {"x":int(r.x),"z":int(r.z),"width":int(r.width),"depth":int(r.depth)}
static func _add_materials(total:Dictionary,value:Dictionary)->void:
	for id in value:total[id]=int(total.get(id,0))+int(value[id])
static func quote(session,request:Variant,day:int)->Dictionary:
	if not _session(session,day):return fail("Wait for the independent tile-map settlement calendar.")
	var c=session.construction;var w=session.world;var stock=session.production
	if not request is Dictionary or request.size()!=3 or not _coord(request.get("anchor")) or not c.valid_orientation(request.get("rotation")):return fail("Invalid target center or cardinal rotation.")
	var layout:Variant=request.get("layout")
	var invalid:=_validate_layout(session,layout)
	if not invalid.is_empty():return fail(invalid)
	var rotation:=int(request.rotation);var quarter:=rotation in [90,270]
	var width:=int(layout.depth if quarter else layout.width);var depth:=int(layout.width if quarter else layout.depth)
	var p:Array=w.global_meters(float(request.anchor[0]),float(request.anchor[1]))
	if p.size()!=2 or not is_finite(p[0]) or not is_finite(p[1]):return fail("Invalid target center.")
	var x:=roundi(float(p[0])-width*.5);var z:=roundi(float(p[1])-depth*.5)
	if x<0 or z<0 or x+width>w.side_length_m or z+depth>w.side_length_m:return fail("Pasted district extends outside the map.")
	var rows:Array=[];var materials:Dictionary={};var first_stage:Dictionary={};var labor:=0;var price:=0
	var techs:Array=session.current_techs();var era:String=session.current_era();var money=session.money
	var currency:bool=money!=null and bool(money.purchase_state().get("active",false))
	for r in layout.rows:
		var rect:=_rotate(r,int(layout.width),int(layout.depth),rotation);rect.x+=x;rect.z+=z
		var point:Array=w.from_global_meters(rect.x+rect.width*.5,rect.z+rect.depth*.5)
		var ori: int=posmod(int(r.orientation_deg)+rotation,360)
		var d:Dictionary=c.placement_definition(r.definition_id,r.plot_width,r.plot_depth)
		var effective:Dictionary=c.upgraded_placement_definition(r.definition_id,r.plot_width,r.plot_depth,techs,r.material_plan)
		if effective.is_empty():return fail("Unsupported material plan for "+str(r.definition_id))
		for i in effective.stages.size():
			var stage:Dictionary=effective.stages[i];labor+=int(stage.labor_hours);_add_materials(materials,stage.materials)
			if i==0:_add_materials(first_stage,stage.materials)
		var row_price:int=Coin.building_price(d) if currency else 0
		if currency and row_price<=0:return fail("Invalid OriginCoin price for "+str(r.definition_id))
		price+=row_price
		rows.append({"definition_id":str(r.definition_id),"name":str(d.name),"lat":float(point[0]),"lon":float(point[1]),"width_m":float(rect.width),"depth_m":float(rect.depth),"orientation_deg":ori,"material_plan":str(r.material_plan),"plot_width":int(r.plot_width),"plot_depth":int(r.plot_depth),"tiles":rect,"status":"pending","origincoin_price":row_price})
	if materials.size()>MAX_COST_IDS:return fail("District material bill exceeds its bounded review capacity.")
	var available:Dictionary={};var shortage:Dictionary={}
	for id in materials:
		available[id]=stock.available(id)
		if int(materials[id])>int(available[id]):shortage[id]=int(materials[id])-int(available[id])
	var base:Dictionary={"ok":false,"reason":"","rows":rows,"pending":false,"conditional":false,"count":rows.size(),"width":width,"depth":depth,"materials":materials,"first_stage":first_stage,"available":available,"shortage":shortage,"labor_hours":labor,"origincoin_price":price,"origincoin_available":int(money.purchase_state().get("public_balance",0)) if currency else 0}
	# One bounded union prepares the exact vegetation cache. The gap area's
	# vegetation is not an obstruction; each real footprint is checked below.
	if session.site_clearance!=null:
		var midpoint:Array=w.from_global_meters(x+width*.5,z+depth*.5)
		var union:Dictionary=session.site_clearance.assess(midpoint[0],midpoint[1],float(width)+.2,float(depth)+.2,day)
		if not union.get("ok",false):
			base.reason=str(union.get("reason","Site survey unavailable."));base.pending=base.reason.begins_with("Preparing") or base.reason.begins_with("Wait");return base
	var legal:=true
	if c.instance_count(true)+rows.size()>c.MAX_INSTANCES:legal=false;base.reason="Construction record capacity would be exceeded."
	if currency and not money.can_purchase(price,day):legal=false;base.reason="Insufficient OriginCoin for the full district quote."
	for row in rows:
		var a:Dictionary=c.assess(row.definition_id,row.lat,row.lon,day,techs,era,row.orientation_deg,row.material_plan,row.plot_width,row.plot_depth)
		var blockers:Array=a.get("blockers",[]).duplicate();var cautions:Array=a.get("cautions",[]).duplicate()
		if session.research!=null:
			var lock:String=session.research.locked_building(row.definition_id)
			if not lock.is_empty():blockers.append("Research required: "+lock)
		if a.get("tiles",{})!=row.tiles:blockers.append("Exact footprint changed; review the clipboard.")
		if session.cultivation!=null:
			var radius:=sqrt(float(row.tiles.width)*float(row.tiles.width)+float(row.tiles.depth)*float(row.tiles.depth))*.5
			var occupied:String=session.cultivation.obstruction(row.lat,row.lon,radius,day)
			if not occupied.is_empty():blockers.append("Active cultivation plot "+occupied+" overlaps.")
		var waiting:bool=str(a.get("reason",""))=="site_clearance_unavailable" and (str(a.get("vegetation",{}).get("reason","")).begins_with("Preparing") or str(a.get("vegetation",{}).get("reason","")).begins_with("Wait"))
		row["blockers"]=blockers;row["cautions"]=cautions;row["reason"]=str(a.get("reason",""))
		row.status="pending" if waiting else "prohibited" if not a.get("ok",false) or not blockers.is_empty() else str(a.get("result","prohibited"))
		if row.status=="pending":base.pending=true
		if row.status not in ["suitable","conditional"]:legal=false
		if row.status=="conditional":base.conditional=true
	base.ok=legal and not base.pending
	if not base.ok and base.reason.is_empty():base.reason="Wait for exact site surveys." if base.pending else "One or more footprints are blocked; no existing building will be overwritten."
	if base.ok:
		base.reason="All footprints may be planned. Existing resources, crew and labor still required; missing materials delay construction."
		base["token"]=JSON.stringify({"day":day,"seed":str(w.world_seed),"catalog":c.catalog_fingerprint(),"request":request,"rows":rows,"materials":materials,"available":available,"techs":techs,"era":era,"conditional":base.conditional,"price":price,"balance":base.origincoin_available},"",true,true).sha256_text()
	return base
static func submit(session,raw:Dictionary,day:int)->Dictionary:
	if not raw.get("request") is Dictionary or not raw.get("token") is String or raw.token.length()!=64 or not raw.get("accept_conditional",false) is bool:return fail("Invalid clipboard confirmation.")
	var q:=quote(session,raw.request,day)
	if not q.ok or q.get("token")!=raw.token:return fail("District, site, day, research, stock or price changed. Review again before confirming.")
	if q.conditional and not raw.get("accept_conditional",false):return fail("Accept the displayed cautions first.")
	var accepted:Array[String]=[];var paid:=0
	for row in q.rows:
		var result:Dictionary=session.command({"api":1,"action":"place","definition_id":row.definition_id,"lat":row.lat,"lon":row.lon,"orientation_deg":row.orientation_deg,"material_plan":row.material_plan,"plot_width":row.plot_width,"plot_depth":row.plot_depth,"accept_conditional":raw.get("accept_conditional",false)},day)
		if not result.ok:return {"ok":false,"partial":not accepted.is_empty(),"planned_ids":accepted,"origincoin_paid":paid,"reason":"Planned %d of %d; stopped at %s: %s. Existing structures remain untouched."%[accepted.size(),q.count,str(row.name),str(result.get("reason","placement rejected"))]}
		accepted.append(str(result.instance.id));paid+=int(result.get("origincoin_paid",0))
	return {"ok":true,"partial":false,"planned_ids":accepted,"origincoin_paid":paid,"reason":"Planned %d district sites. Materials and assigned crew are still required."%accepted.size()}
