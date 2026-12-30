extends RefCounted
## Read-only bounded cardinal route quote for the independent manual owner.
## Final submission uses ordinary sequential construction commands; nothing here
## creates or reserves stock or invents a transport network.
const Coin=preload("res://game/scripts/city_citizen_money.gd")
const Routes=preload("res://game/scripts/pedestrian_path_catalog.gd")
const MAX_PATH_SEGMENTS:=8
const MAX_ROAD_SEGMENTS:=4
const MAX_ENDPOINT_OFFSET_M:=100.0
static func _fail(reason:String)->Dictionary:return {"ok":false,"reason":reason,"rows":[]}
static func _coord(c:Variant)->bool:
	return c is Array and c.size()==2 and typeof(c[0]) in [TYPE_INT,TYPE_FLOAT] and typeof(c[1]) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(c[0])) and is_finite(float(c[1])) and absf(float(c[0]))<=PI/2 and absf(float(c[1]))<=PI
static func quote(session,request:Dictionary,day:int)->Dictionary:
	if not session.ready or not session.synchronized(day):return _fail("Wait for the workshop calendar to settle.")
	var c=session.construction;var w=session.world;var stock=session.production
	if request.size()!=4 or not request.get("definition_id") is String or not Routes.is_route(request.definition_id) or not c.valid_orientation(request.get("orientation_deg")) or not _coord(request.get("start")) or not _coord(request.get("end")):return _fail("Invalid route endpoints or cardinal orientation.")
	var id:String=request.definition_id;var orientation:=int(request.orientation_deg);var first:Array=request.start;var last:Array=request.end
	request={"definition_id":id,"orientation_deg":orientation,"start":[float(first[0]),float(first[1])],"end":[float(last[0]),float(last[1])]}
	if c.has_method("tile_placement_enabled") and c.tile_placement_enabled():
		var snapped:Dictionary=c.snap_tile_site(id,float(first[0]),float(first[1]),orientation)
		if snapped.is_empty():return _fail("Start footprint extends outside the tile map.")
		first=[snapped.lat,snapped.lon]
	var dims:=Routes.dimensions(id);var length:=float(dims.y);var width:=float(dims.x)
	var axis_east:=orientation in [90,270]
	var offset:Vector2=c._site_offset(float(first[0]),float(first[1]),float(last[0]),float(last[1]))
	if not offset.is_finite():return _fail("Invalid route endpoint.")
	var along:float=offset.x if axis_east else offset.y
	var cross:float=offset.y if axis_east else offset.x
	var maximum:=MAX_ROAD_SEGMENTS if id==Routes.ROAD_ID else MAX_PATH_SEGMENTS
	if absf(cross)>minf(MAX_ENDPOINT_OFFSET_M,length*2.0):return _fail("Move the end closer to the selected straight cardinal direction; no diagonal or bent run.")
	if absf(along)<length*.5:return _fail("Move at least one segment towards the desired endpoint.")
	if absf(along)>length*(float(maximum)-.5):return _fail("Route exceeds the %d-segment cap; choose a nearer end."%maximum)
	var count:=roundi(absf(along)/length)+1
	if count<2 or count>maximum:return _fail("Route length is outside the supported bounds.")
	var direction:=1.0 if along>0.0 else -1.0
	var rows:Array[Dictionary]=[]
	
	var d:Dictionary=c.definition(id)
	if d.is_empty():return _fail("Route blueprint unavailable.")
	var stages:Dictionary={};var work:=0
	for stage in d.stages:
		work+=int(stage.labor_hours)*count
		for k in stage.materials:stages[k]=int(stages.get(k,0))+int(stage.materials[k])*count
	var shortage:Dictionary={};var available:Dictionary={}
	for k in stages:
		available[k]=stock.available(k)
		if int(stages[k])>int(available[k]):shortage[k]=int(stages[k])-int(available[k])
	var first_stage:Dictionary={}
	for k in d.stages[0].materials:first_stage[k]=int(d.stages[0].materials[k])*count
	for i in count:
		var metres:=direction*length*float(i)
		var point:Array=w.geodesic(float(first[0]),float(first[1]),metres if axis_east else 0.0,0.0 if axis_east else metres)
		if not _coord(point):return _fail("Route geometry is outside the planet.")
		var row:Dictionary={"definition_id":id,"lat":float(point[0]),"lon":float(point[1]),"orientation_deg":orientation,"status":"pending","width_m":length if axis_east else width,"depth_m":width if axis_east else length}
		if c.has_method("tile_placement_enabled") and c.tile_placement_enabled():
			var snapped:Dictionary=c.snap_tile_site(id,row.lat,row.lon,orientation)
			if snapped.is_empty():return _fail("Route extends outside the tile map.")
			row.lat=snapped.lat;row.lon=snapped.lon;row["tiles"]=snapped.tiles
		if i>0 and not c._paths_touch(rows[-1],row):return _fail("Curvature prevents exact edge connections at this location; plan individual segments.")
		for previous in rows:
			if c._sites_overlap(previous,row):return _fail("Proposed segments overlap.")
		rows.append(row)
	var base:Dictionary={"ok":false,"pending":false,"reason":"","rows":rows,"count":count,"length_m":length*count,"end_snap_m":float(w.distance_m(float(last[0]),float(last[1]),rows[-1].lat,rows[-1].lon)),"materials":stages,"available":available,"shortage":shortage,"first_stage":first_stage,"labor_hours":work,"conditional":false}
	# Prepare one bounded vegetation-window centered over the exact strip before
	# individual surveys. The per-segment clearance assessor still decides
	# each site; union is cache warmup only, never authorization.
	var entitled:bool=c.ERA_ORDER.find(session.current_era())>=c.ERA_ORDER.find(str(d.era))
	for tech in d.techs:
		if tech not in session.current_techs():entitled=false
	if entitled and session.site_clearance!=null:
		var middle:=direction*length*float(count-1)*.5
		var mid:Array=w.geodesic(float(first[0]),float(first[1]),middle if axis_east else 0.0,0.0 if axis_east else middle)
		var union:Dictionary=session.site_clearance.assess(mid[0],mid[1],length*count+0.2 if axis_east else width+0.2,width+0.2 if axis_east else length*count+0.2,day)
		if not union.get("ok",false):
			base.reason=str(union.get("reason","Vegetation assessment unavailable."))
			base.pending=base.reason.begins_with("Preparing") or base.reason.begins_with("Wait")
			return base
	var legal:=true
	if c.instance_count(true)+count>c.MAX_INSTANCES:legal=false;base.reason="Construction record capacity would be exceeded."
	var money= session.get("money")
	if money!=null and money.purchase_state().get("active",false):
		base["origincoin_price"]=Coin.building_price(d)*count
		base["origincoin_available"]=int(money.purchase_state().get("public_balance",0))
		if not money.can_purchase(int(base.origincoin_price),day):legal=false;base.reason="Insufficient OriginCoin for the full route plan."
	var conditional:=false;var pending:=false
	for i in rows.size():
		var row:Dictionary=rows[i]
		var a:Dictionary=c.assess(id,row.lat,row.lon,day,session.current_techs(),session.current_era(),orientation)
		var blockers:Array=a.get("blockers",[]).duplicate()
		var cautions:Array=a.get("cautions",[]).duplicate()
		var vegetation:Dictionary=a.get("vegetation",{})
		var reason:=str(a.get("reason",""))
		var waiting:bool=reason=="site_clearance_unavailable" and (str(vegetation.get("reason","")).begins_with("Preparing") or str(vegetation.get("reason","")).begins_with("Wait"))
		if session.cultivation!=null:
			var occupied:String=session.cultivation.obstruction(row.lat,row.lon,c._radius(d),day)
			if not occupied.is_empty():blockers.append("Active cultivation plot "+occupied+" overlaps this construction")
		row["slope"]=a.get("slope_degrees",0.0);row["soil"]=str(a.get("soil","unknown"))
		row["blockers"]=blockers;row["cautions"]=cautions
		row["status"]="pending" if waiting else "prohibited" if not a.get("ok",false) or not blockers.is_empty() else str(a.result)
		row["reason"]=reason
		if row.status=="pending":pending=true
		if row.status not in ["suitable","conditional"]:legal=false
		if row.status=="conditional":conditional=true
	base.pending=pending;base.conditional=conditional
	if not legal and str(base.reason).is_empty():base.reason="Wait for all exact site surveys." if pending else "One or more segments are blocked. Change the route or clear obstructions individually."
	base.ok=legal and not pending
	if base.ok:
		base.reason="All exact segments can be planned; materials and work remain required."
		base["token"]=JSON.stringify({"day":day,"seed":str(w.world_seed),"revision":c.path_layout_revision(),"request":request,"rows":rows,"available":available,"conditional":conditional,"origincoin_price":base.get("origincoin_price",0),"origincoin_available":base.get("origincoin_available",0)},"",true,true).sha256_text()
	return base

static func submit(session,raw:Dictionary,day:int)->Dictionary:
	if not raw.get("request") is Dictionary or not raw.get("token") is String or raw.token.length()!=64 or not raw.get("accept_conditional",false) is bool:return _fail("Invalid route confirmation.")
	var q:=quote(session,raw.request,day)
	if not q.ok or q.get("token")!=raw.token:return _fail("Route, stock, survey or day changed. Review again before confirming.")
	if q.conditional and not bool(raw.get("accept_conditional",false)):return _fail("Accept the displayed cautions for all segments first.")
	var accepted:Array[String]=[]
	for row in q.rows:
		# Ordinary versioned session placement repeats ecology, cultivation,
		# terrain, technology and overlap validation at each commit.
		var result:Dictionary=session.command({"api":1,"action":"place","definition_id":row.definition_id,"lat":row.lat,"lon":row.lon,"orientation_deg":row.orientation_deg,"accept_conditional":bool(raw.get("accept_conditional",false))},day)
		if not result.ok:return {"ok":false,"partial":not accepted.is_empty(),"planned_ids":accepted,"reason":"Planned %d of %d; stopped at segment %d: %s"%[accepted.size(),q.count,accepted.size()+1,str(result.get("reason","placement rejected"))]}
		accepted.append(str(result.instance.id))
	return {"ok":true,"planned_ids":accepted,"reason":"Planned %d connected segments. Materials and assigned crew are required for construction."%accepted.size()}
