extends RefCounted
## Bounded independent city wastewater-network owner. No potable-water,
## sludge inventory, health, or environmental benefit is credited. Existing
## bathhouse supply and visit receipts retain their original authority.
const Hygiene=preload("res://game/scripts/city_hygiene_catalog.gd")
const LIFT:="PBL-000179"
const YARD:="PBL-000180"
const TYPES:=[Hygiene.BATH,LIFT,YARD]
const PIPE:="ceramic_pipe"
const LEG_M:=256.0
const LIFT_CAP:=16
const YARD_CAP:=24
const FINISHED_CAP:=12
const TRANSFER:=8
const TREAT:=6
const OUTFLOW:=4
const MAX_DAYS:=2048
const SCHEMA:=1
var world
var owner
var stock
var hygiene
var route:Dictionary={}
var history:Array=[]
var last_day:=-1
var drain_day:=-1
# After normal history reaches its cap, intake closes permanently. Each
# sparse progress row must actually reduce mass; blocked days need no row.
const MAX_DRAIN_PROGRESS:=LIFT_CAP+YARD_CAP+FINISHED_CAP
var drain_progress:Array=[]
# Old exhausted owners stopped entirely. Preserve their inactive interval
# rather than retroactively inventing drainage when loading that old shape.
var legacy_pause_until:=-1
var buffers:=[0,0,0]
# Provisional first-pass IDs permit construction's historical record
# validation before hygiene and sewer have been restored. Never used to
# permit a live demolition or to substitute for full paid-history replay.
var _prepared_demolitions:Dictionary={}
var _prepared_retired_day:=-1
const MAX_CALENDAR_DAY:=40000000

func _init(w,c,p,h)->void:
	world=w;owner=c;stock=p;hygiene=h

static func _whole(v:Variant,lo:int,hi:int)->bool:
	return (v is int or v is float) and is_finite(float(v)) and float(v)==floorf(float(v)) and v>=lo and v<=hi

static func _point(b:Dictionary)->Array:return [float(b.lat),float(b.lon)]
static func _leg(w,a:Array,b:Array,day:int)->Dictionary:
	if not w.has_method("virtual_contract") or w.virtual_contract() not in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] or not w.valid_location(a[0],a[1]) or not w.valid_location(b[0],b[1]):return {"ok":false,"reason":"Local terrestrial route only"}
	var dist:float=w.distance_m(a[0],a[1],b[0],b[1])
	if not is_finite(dist) or dist<1.0 or dist>LEG_M:return {"ok":false,"reason":"Each pipe leg must be between 1 and 256 m"}
	var steps:=ceili(dist/8.0);var points:Array=[]
	for i in range(steps+1):
		var t:=float(i)/steps;var p:=[lerpf(a[0],b[0],t),lerpf(a[1],b[1],t)]
		var terrain:Dictionary=w.sample(p[0],p[1],180+day)
		var cost:=float(terrain.get("travel_cost",INF))
		if terrain.get("water","unknown")!="none" or not is_finite(cost) or cost>4.0 or "steep terrain" in terrain.get("hazards",[]) or "flood exposure" in terrain.get("hazards",[]):return {"ok":false,"reason":"Pipe route crosses water or unsuitable ground"}
		points.append(p)
	return {"ok":true,"length_m":dist,"pipe_units":ceili(dist/4.0),"points":points}

static func quote(w,c,source:String,lift:String,yard:String,day:int)->Dictionary:
	if w==null or c==null or c.current_day()!=day or c.pending_work():return {"ok":false,"reason":"Wait for settled construction day"}
	var ids:=[source,lift,yard];var records:Array=[]
	for i in 3:
		var b:Dictionary=c.get_instance(ids[i])
		if b.is_empty() or b.get("definition_id")!=TYPES[i] or not c.structurally_ready(ids[i]):return {"ok":false,"reason":"Requires a completed, structurally ready bathhouse, sewer lift station and wastewater yard"}
		records.append(b)
	var a:=_leg(w,_point(records[0]),_point(records[1]),day)
	if not a.ok:return a
	var b:=_leg(w,_point(records[1]),_point(records[2]),day)
	if not b.ok:return b
	return {"ok":true,"source":source,"lift":lift,"yard":yard,"pipe_units":int(a.pipe_units)+int(b.pipe_units),"distance_m":float(a.length_m)+float(b.length_m),"legs":[a.points,b.points],"scope":"Local route proposal; no claim of physical engineering or installed pipes"}

# Historical read-only planning survey, retained for older tools. Direct
# facility review is separate; nearest rows are tightly bounded.
static func planning_view(session,point:Array,day:int)->Dictionary:
	if session==null or session.world==null or session.construction==null or point.size()!=2:return {}
	var c=session.construction;var nearest:Dictionary={};var ids:Array=[]
	for type in TYPES:
		var rows:Array=c.building_view_nearest(float(point[0]),float(point[1]),LEG_M*2.0,8,[type])
		var selected:=""
		for row in rows:
			if c.structurally_ready(str(row.id)):selected=str(row.id);break
		ids.append(selected);nearest[type]={"nearby":rows.size(),"completed":not selected.is_empty(),"instance_id":selected}
	var q:=quote(session.world,c,ids[0],ids[1],ids[2],day) if ids.all(func(id):return not id.is_empty()) else {"ok":false,"reason":"Completed local service endpoints not all present"}
	return {"scope":"Wastewater route survey","nearby":nearest,"route":q,"pipe_stock":session.production.available(PIPE) if session.production!=null else 0,"lift_capacity":LIFT_CAP,"yard_capacity":YARD_CAP,"finished_capacity":FINISHED_CAP,"daily_transfer":TRANSFER,"daily_treatment":TREAT,"daily_outflow":OUTFLOW,"available_stock_credit":0}

# Direct facility review. Do not quote every frame or search the whole city.
# The selected lift is always the route midpoint. Consider at most eight
# nearest candidates of each exact type; test their actual terrain legs.
func quote_for_lift(lift:String,day:int,techs:Array)->Dictionary:
	if not _boundary(day) or not route.is_empty():return {"ok":false,"reason":"One lifetime route, at a completed city day."}
	if not owner.tile_placement_enabled() or not owner.research_active():return {"ok":false,"reason":"Requires researched city sanitation."}
	for id in TYPES:
		var family:String=owner.research_family(id)
		if family.is_empty() or "research."+family not in techs:return {"ok":false,"reason":"Research the bathhouse, sewer lift and wastewater yard first."}
		for tech in owner.definition(id).techs:
			if tech not in techs:return {"ok":false,"reason":"Research all required sanitation methods first."}
	var middle:Dictionary=owner.get_instance(lift)
	if middle.get("definition_id")!=LIFT or not owner.structurally_ready(lift):return {"ok":false,"reason":"Select a completed, maintained sewer lift station."}
	var endpoints:Array=[]
	for type in [Hygiene.BATH,YARD]:
		var chosen:=""
		for b in owner.building_view_nearest(middle.lat,middle.lon,LEG_M,8,[type]):
			if owner.structurally_ready(str(b.id)) and _leg(world,_point(middle),_point(b),day).ok:
				chosen=str(b.id);break
		if chosen.is_empty():return {"ok":false,"reason":"Complete a bathhouse and wastewater yard within 256 m, on suitable dry routes."}
		endpoints.append(chosen)
	var q:=quote(world,owner,endpoints[0],lift,endpoints[1],day)
	if not q.ok:return q
	var available:int=stock.available(PIPE)
	q["day"]=day;q["available"]=available;q["missing"]=maxi(0,int(q.pipe_units)-available)
	q["ok"]=q.missing==0
	q["reason"]="Review the one-time ceramic pipe bill. Closing intake is permanent; pipes are not refunded." if q.ok else "Insufficient available ceramic pipes."
	q["token"]=JSON.stringify([q.source,q.lift,q.yard,day,int(q.pipe_units),stock.economy_revision()],"",true,true).sha256_text()
	return q

func install_reviewed(raw:Dictionary,day:int,techs:Array)->Dictionary:
	if raw.size()!=7 or raw.get("api")!=1 or raw.get("action")!="install_sewer_reviewed" or not raw.get("source") is String or not raw.get("lift") is String or not raw.get("yard") is String or not raw.get("token") is String or not _whole(raw.get("day"),day,day):return {"ok":false,"reason":"Invalid or stale wastewater review."}
	var q:=quote_for_lift(raw.lift,day,techs)
	if not q.ok:return q
	if q.source!=raw.source or q.yard!=raw.yard or q.token!=raw.token:return {"ok":false,"reason":"Route or inventory changed; review the actual bill again."}
	return install(q.source,q.lift,q.yard,day)

func view_for_site(site:String)->Dictionary:
	if owner==null or not owner.tile_placement_enabled():return {}
	var type:String=owner.get_instance(site).get("definition_id","")
	if type not in TYPES:return {}
	var out:=view()
	out["linked"]=not route.is_empty() and site in [route.source,route.lift,route.yard]
	out["is_lift"]=type==LIFT
	out["state"]="Available" if route.is_empty() else ("Retired" if retired() else "Draining" if drain_day>=0 else "Connected")
	out["can_close"]=out.linked and out.is_lift and drain_day<0 and _boundary(owner.current_day()) and settled(owner.current_day())
	return out

func _boundary(day:int)->bool:
	return owner!=null and stock!=null and owner.current_day()==day and not owner.pending_work() and stock.clock==day*24 and not stock.is_tick_pending()
func _receipt(q:Dictionary)->String:return "sewer-pipe:%s:%s:%s:%s"%[str(world.world_seed),q.source,q.lift,q.yard]

# One paid route per settlement, retained for audit after retirement.
# Explicit material consumption: no fictitious pipe purchase or charge.
func install(source:String,lift:String,yard:String,day:int)->Dictionary:
	if not route.is_empty() or not _boundary(day):return {"ok":false,"reason":"One lifetime route per settlement, at a settled day"}
	var q:=quote(world,owner,source,lift,yard,day)
	if not q.ok:return q
	var receipt:=_receipt(q);var req:Dictionary={PIPE:int(q.pipe_units)}
	if not stock.reserve_inputs(req,receipt):return {"ok":false,"reason":"Insufficient actual unreserved pipe stock"}
	if not stock.consume_reservation(receipt):stock.release_reservation(receipt);return {"ok":false,"reason":"Pipe reservation could not settle"}
	route={"source":source,"lift":lift,"yard":yard,"pipe_units":int(q.pipe_units),"installed_day":day}
	last_day=day
	if hygiene!=null:hygiene.witness_washes(true)
	return {"ok":true,"receipt":receipt,"pipe_units":route.pipe_units}

# Actual named bathhouse completed visits are the only inflow. Latrine and
# herbal visits are not wastewater capture. Existing hygiene stock is never
# debited again. The prior ledger's exact consumed receipt is mandatory.
func _wash_inflow(day:int,source:String)->int:
	if hygiene==null or not hygiene.synchronized(day):return -1
	var view:Dictionary=hygiene.view();var today:Dictionary=view.today;var wash:=int(today.get("wash",0));var count:=0;var total:=0;var seen:Dictionary={}
	for v in view.visits:
		if v.definition_id!=Hygiene.BATH:continue
		if seen.has(v.entity_id):return -1
		seen[v.entity_id]=true;total+=1
		if v.station==source:count+=1
	if total!=wash:return -1
	if wash>0 and int(today.get("wash_sites",{}).get(source,0))!=count:return -1
	if wash==0:return 0
	var receipt:Dictionary=stock.reservation(hygiene._receipt(day,today))
	if receipt.get("status")!="consumed" or int(receipt.get("hour",-1))!=day*24 or receipt.get("requirements",{})!=view.supplies_used_today or int(view.supplies_used_today.get("rainwater",0))<wash*2:return -1
	return count*2

static func _step(opening:Array,inflow:int,ready:bool)->Dictionary:
	var captured:=mini(inflow,LIFT_CAP-int(opening[0])) if ready else 0
	var lift:=int(opening[0])+captured
	var transfer:=mini(TRANSFER,mini(lift,YARD_CAP-int(opening[1]))) if ready else 0
	var raw:=int(opening[1])+transfer
	var treated:=mini(TREAT,mini(raw,FINISHED_CAP-int(opening[2]))) if ready else 0
	var finished:=int(opening[2])+treated
	var out:=mini(OUTFLOW,finished) if ready else 0
	return {"opening":opening.duplicate(),"inflow":inflow,"captured":captured,"uncaptured":inflow-captured,"transfer":transfer,"treated":treated,"outflow":out,"closing":[lift-transfer,raw-treated,finished-out],"ready":ready}

func eligible(research,day:int)->bool:
	if research==null or not owner.research_active():return false
	for id in TYPES:
		var family:String=owner.research_family(id)
		if family.is_empty() or not research.purchased.has(family) or int(research.purchased[family])>day:return false
		for tech in owner.definition(id).techs:
			if tech not in research.techs():return false
	return true

func retired()->bool:
	return drain_day>=0 and buffers==[0,0,0]

func _route_type(id:String,record:Dictionary)->String:
	var keys:=["source","lift","yard"]
	for i in keys.size():
		if record.get(keys[i])==id:return TYPES[i]
	return ""

func endpoint_demolition_allowed(id:String,day:int)->bool:
	if route.is_empty() or not retired() or not _boundary(day) or hygiene==null or not hygiene.synchronized(day) or last_day<drain_day or day<last_day:return false
	var expected:=_route_type(id,route)
	var building:Dictionary=owner.get_instance(id)
	if expected.is_empty() or building.get("definition_id")!=expected or building.get("status")!="complete":return false
	var paid:Dictionary=stock.reservation(_receipt(route))
	return paid.get("status")=="consumed" and int(paid.get("hour",-1))==int(route.installed_day)*24 and paid.get("requirements",{})=={PIPE:int(route.pipe_units)}

func prepare_restore(raw:Variant)->bool:
	if not route.is_empty() or not raw is Dictionary or owner==null or not owner.has_method("instance_count") or owner.current_day()!=0 or owner.instance_count(true)!=0:return false
	_prepared_demolitions={};_prepared_retired_day=-1
	if raw.is_empty():return true
	# Active, draining and old unclosed capped saves cannot authorize a
	# demolition. Their full shape is validated later in ordinary restore.
	if not _whole(raw.get("day"),0,MAX_CALENDAR_DAY) or not _whole(raw.get("drain_day"),-1,int(raw.day)) or not raw.get("route") is Dictionary:return false
	if int(raw.drain_day)<0 or not _exact_array(raw.get("buffers"),[0,0,0]):return true
	var ids:=["source","lift","yard"];var candidate:Dictionary={}
	for i in ids.size():
		var id:Variant=raw.route.get(ids[i])
		if not id is String or str(id).is_empty() or candidate.has(id):return false
		candidate[id]=TYPES[i]
	_prepared_demolitions=candidate;_prepared_retired_day=int(raw.day)
	return true

func can_restore_endpoint_demolition(record:Dictionary)->bool:
	return _prepared_retired_day>=0 and _prepared_demolitions.get(record.get("id"),"")==record.get("definition_id") and record.get("demolition") is Dictionary and _whole(record.demolition.get("day"),_prepared_retired_day,MAX_CALENDAR_DAY)

func history_limit()->int:return MAX_DAYS

func exhausted()->bool:
	return history.size()>=history_limit()

func settled(day:int)->bool:
	return route.is_empty() or retired() or last_day==day

func close_intake(day:int)->Dictionary:
	if route.is_empty() or drain_day>=0 or not _boundary(day) or last_day!=day:
		return {"ok":false,"reason":"Select an active settled route."}
	drain_day=day
	if hygiene!=null:hygiene.witness_washes(false)
	return {"ok":true,"reason":"Intake closed. Remaining wastewater drains before permanent retirement. Only these retired endpoints then permit ordinary paid-stage demolition. No pipe refund."}

func advance_day(day:int)->Dictionary:
	if retired() or route.is_empty() or not _boundary(day) or day!=last_day+1 or hygiene==null or not hygiene.synchronized(day):return {"ok":false,"reason":"No installed route or unsettled/skipped day"}
	var capped:=exhausted()
	if capped and drain_day<0:return {"ok":false,"reason":"Capped route requires closed intake"}
	var inflow:=0 if drain_day>=0 else _wash_inflow(day,route.source)
	if inflow<0:return {"ok":false,"reason":"No matching settled hygiene receipt"}
	var ready:=bool(quote(world,owner,route.source,route.lift,route.yard,day).ok)
	var row:=_step(buffers,inflow,ready);row.day=day
	if capped:
		if int(row.outflow)>0:
			# With no new intake, every positive row consumes >=1 of the
			# original <=52 retained units; reaching this guard is invalid.
			if drain_progress.size()>=MAX_DRAIN_PROGRESS:return {"ok":false,"reason":"Invalid retained-mass progress bound"}
			drain_progress.append(row)
		elif row.closing!=buffers:return {"ok":false,"reason":"Invalid non-draining tail change"}
	else:history.append(row)
	buffers=row.closing.duplicate();last_day=day
	if exhausted():
		if drain_day<0:drain_day=day
		if hygiene!=null:hygiene.witness_washes(false)
	return {"ok":true,"day":day,"record":row.duplicate(true)}

func _latest_record()->Dictionary:
	var last:Dictionary=drain_progress.back() if not drain_progress.is_empty() else history.back() if not history.is_empty() else {}
	if last.is_empty():return {}
	if int(last.day)==last_day:return last.duplicate(true)
	# A sparse gap is an observed no-progress day, not yesterday's outflow.
	# A legacy migration skip is explicitly distinguished in the view.
	if legacy_pause_until==last_day:return {}
	var row:=_step(buffers,0,false);row.day=last_day
	return row

func view()->Dictionary:
	return {"installed":not route.is_empty(),"day":last_day,"route":route.duplicate(true),"buffers":{"lift":buffers[0],"yard":buffers[1],"finished":buffers[2]},"capacities":{"lift":LIFT_CAP,"yard":YARD_CAP,"finished":FINISHED_CAP},"last":_latest_record(),"remaining_history_days":history_limit()-history.size(),"drain_progress_rows":drain_progress.size(),"legacy_pause_until":legacy_pause_until,"scope":"Treatment accounting; no potable water, sludge stock, or environmental certification"}

static func _exact_array(raw:Variant,expected:Array)->bool:
	if not raw is Array or raw.size()!=expected.size():return false
	for i in expected.size():
		if not _whole(raw[i],int(expected[i]),int(expected[i])):return false
	return true

static func _exact_row(raw:Dictionary,expected:Dictionary)->bool:
	if raw.size()!=expected.size():return false
	for k in expected:
		if not raw.has(k):return false
		if expected[k] is Array:
			if not _exact_array(raw[k],expected[k]):return false
		elif expected[k] is bool:
			if not raw[k] is bool or raw[k]!=expected[k]:return false
		elif not _whole(raw[k],int(expected[k]),int(expected[k])):return false
	return true

func snapshot()->Dictionary:
	if route.is_empty():return {}
	var out:Dictionary={"schema":SCHEMA,"drain_day":drain_day,"route":route.duplicate(true),"history":history.duplicate(true),"day":last_day,"buffers":buffers.duplicate()}
	# Preserve exact schema-1 keys before the cap. Explicit tail keys on
	# capped saves distinguish new drainage from old permanently paused saves.
	if exhausted():
		out["drain_progress"]=drain_progress.duplicate(true)
		out["legacy_pause_until"]=legacy_pause_until
	return out

func restore(raw:Variant)->bool:
	if not route.is_empty() or not raw is Dictionary:return false
	# Construction has already completed its candidate pass. No successful
	# or failed full sewer restore leaves a reusable provisional permission.
	_prepared_demolitions={};_prepared_retired_day=-1
	if raw.is_empty():return true
	var tail_shape:bool=raw.has("drain_progress") or raw.has("legacy_pause_until")
	if raw.size()!=(8 if tail_shape else 6) or raw.get("schema")!=SCHEMA or not raw.get("route") is Dictionary or not raw.get("history") is Array or raw.history.size()>history_limit() or not raw.get("buffers") is Array:return false
	var r:Dictionary=raw.route
	if r.size()!=5 or not _whole(r.get("installed_day"),0,owner.current_day()) or not _whole(r.get("pipe_units"),2,128) or not _whole(raw.get("day"),int(r.installed_day),owner.current_day()):return false
	var dense_end:int=int(r.installed_day)+raw.history.size()
	if raw.history.size()!=mini(int(raw.day)-int(r.installed_day),history_limit()) or (not tail_shape and dense_end!=int(raw.day)):return false
	var full:bool=raw.history.size()==history_limit()
	if tail_shape and (not full or not raw.get("drain_progress") is Array or raw.drain_progress.size()>MAX_DRAIN_PROGRESS or not _whole(raw.get("legacy_pause_until"),-1,int(raw.day))):return false
	if not _whole(raw.get("drain_day"),-1,dense_end):return false
	var cutoff:=int(raw.drain_day)
	if cutoff!=-1 and cutoff<int(r.installed_day):return false
	if tail_shape and cutoff<0:return false
	var paused_until:=int(raw.get("legacy_pause_until",-1))
	if paused_until>=0 and (not tail_shape or paused_until<dense_end):return false
	var ids:Array=[r.get("source"),r.get("lift"),r.get("yard")];var records:Array=[]
	for i in 3:
		if not ids[i] is String:return false
		var b:Dictionary=owner.get_instance(ids[i])
		if b.is_empty() or b.get("definition_id")!=TYPES[i] or int(b.created_day)>int(r.installed_day):return false
		var def:Dictionary=owner.definition(TYPES[i]);var completion:Dictionary=stock.reservation("build:"+ids[i]+":stage:"+str(def.stages.size()-1))
		if completion.get("status")!="consumed" or int(completion.get("hour",MAX_DAYS*24))>int(r.installed_day)*24:return false
		if b.status not in ["complete","repairing"] and not (cutoff>=0 and b.has("demolition") and _exact_array(raw.buffers,[0,0,0])):return false
		records.append(b)
	var expected_pipes:=0
	for i in 2:
		var a:Array=_point(records[i]);var z:Array=_point(records[i+1]);var meters:float=world.distance_m(a[0],a[1],z[0],z[1])
		if not is_finite(meters) or meters<1.0 or meters>LEG_M:return false
		var leg:=_leg(world,a,z,int(r.installed_day))
		if not leg.ok:return false
		expected_pipes+=int(leg.pipe_units)
	if int(r.pipe_units)!=expected_pipes:return false
	var receipt:Dictionary=stock.reservation(_receipt(r))
	if receipt.get("status")!="consumed" or int(receipt.get("hour",-1))!=int(r.installed_day)*24 or receipt.get("requirements",{})!={PIPE:int(r.pipe_units)}:return false
	var current:=[0,0,0];var validated:Array=[];var day:=int(r.installed_day)
	for row in raw.history:
		day+=1
		if not row is Dictionary or not _whole(row.get("day"),day,day) or not row.get("ready") is bool or not _whole(row.get("inflow"),0,64) or int(row.inflow)%2!=0:return false
		## For new live connected days, exact site counts are bound into the
		# paid hygiene receipt ID. Prior unconnected saves have no site rows.
		var h:Dictionary=hygiene._history.get(str(day),{}) if hygiene!=null else {}
		if (cutoff<0 or day<=cutoff) and (int(h.get("wash",0))>0 and not h.has("wash_sites") or int(row.inflow)!=int(h.get("wash_sites",{}).get(ids[0],0))*2):return false
		if int(row.inflow)>0:
			var paid:Dictionary=stock.reservation(hygiene._receipt(day,h))
			if paid.get("status")!="consumed" or int(paid.get("hour",-1))!=day*24 or paid.get("requirements",{})!=hygiene._requirements(h) or int(paid.get("requirements",{}).get("rainwater",0))<int(row.inflow):return false
		if cutoff>=0 and day>cutoff:
			if int(row.inflow)!=0 or current==[0,0,0]:return false
		elif hygiene!=null and hygiene.synchronized(day) and _wash_inflow(day,ids[0])!=int(row.inflow):return false
		# A historical ready flag cannot authorize processing across terrain
		# that deterministic sampling shows was unsuitable on that day.
		# Past structural condition/repairs are not fully reconstructed.
		if row.ready and (not _leg(world,_point(records[0]),_point(records[1]),day).ok or not _leg(world,_point(records[1]),_point(records[2]),day).ok):return false
		var expected:=_step(current,int(row.inflow),row.ready);expected.day=day
		if not _exact_row(row,expected):return false
		validated.append(expected);current=expected.closing
	var progress:Array=[]
	var final_day:=int(raw.day)
	if tail_shape:
		var previous:=maxi(dense_end,paused_until)
		if current==[0,0,0] and previous!=dense_end:return false
		for row in raw.drain_progress:
			if current==[0,0,0] or not row is Dictionary or not _whole(row.get("day"),previous+1,final_day) or row.get("ready")!=true:return false
			var progress_day:=int(row.day)
			# Sparse positive progression requires the historical deterministic
			# route terrain to permit both legs, not guessed dry ground.
			if not _leg(world,_point(records[0]),_point(records[1]),progress_day).ok or not _leg(world,_point(records[1]),_point(records[2]),progress_day).ok:return false
			var expected:=_step(current,0,true);expected.day=progress_day
			if int(expected.outflow)<=0 or not _exact_row(row,expected):return false
			progress.append(expected);current=expected.closing;previous=progress_day
		# Once fully drained, the exact completion day is final; no later
		# empty tail days can be appended. Active latest no-op days must
		# match current closure when the settled terrain/structure are known.
		if current==[0,0,0] and final_day!=previous:return false
		if current!=[0,0,0] and final_day>previous and final_day==owner.current_day() and not owner.pending_work() and quote(world,owner,ids[0],ids[1],ids[2],final_day).ok:return false
	if not _exact_array(raw.buffers,current):return false
	if full and not tail_shape:
		# Legacy cap shape stopped at dense_end, even if the city advanced.
		# Migrate only that exact exhausted representation: retain all
		# mass/rows and close intake, resuming from current hygiene authority.
		if cutoff<0:cutoff=dense_end
		if current!=[0,0,0]:
			if hygiene==null or int(hygiene.last_day)<dense_end or int(hygiene.last_day)<owner.current_day()-1 or int(hygiene.last_day)>owner.current_day():return false
			final_day=int(hygiene.last_day)
			if final_day>dense_end:paused_until=final_day
	# A demolished paid endpoint remains an auditable historical record,
	# but no demolition may precede the actual final drain/retirement day.
	for record in records:
		if record.has("demolition") and (cutoff<0 or current!=[0,0,0] or not _whole(record.demolition.get("day"),final_day,owner.current_day())):return false
	if not (cutoff>=0 and current==[0,0,0]):
		# Construction can settle one day before the hygiene owner during a save.
		if hygiene==null or not hygiene.synchronized(final_day) or final_day<owner.current_day()-1:return false
	drain_day=cutoff
	route={"source":ids[0],"lift":ids[1],"yard":ids[2],"pipe_units":int(r.pipe_units),"installed_day":int(r.installed_day)}
	history=validated;buffers=current;last_day=final_day;drain_progress=progress;legacy_pause_until=paused_until
	_prepared_demolitions={};_prepared_retired_day=-1
	if hygiene!=null:hygiene.witness_washes(drain_day<0 and not exhausted())
	return true
