extends RefCounted
## Player-authored district annotations on the authoritative 1m tile grid.
## No land reservation, automatic building, economy, population or tax owner.
const Tiles=preload("res://game/scripts/construction_tiles.gd")
const MAX_SIDE:=32
const MAX_ZONES:=128
const MAX_SERIAL:=1000000000
const TYPES: Array[String]=["residential","commercial","industrial","office","municipal"]
var _rows:Array[Dictionary]=[]
var _next:=1

static func _whole(value:Variant,min_value:int,max_value:int)->bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)==floorf(float(value)) and value>=min_value and value<=max_value
static func _rect_ok(world,rect:Variant)->bool:
	return Tiles.enabled(world) and Tiles.valid_rectangle(rect) and int(rect.width)<=MAX_SIDE and int(rect.depth)<=MAX_SIDE and int(rect.x)+int(rect.width)<=world.side_length_m and int(rect.z)+int(rect.depth)<=world.side_length_m
static func rect_points(world,a:Variant,b:Variant)->Dictionary:
	if not Tiles.enabled(world):return {}
	var points:Array=[]
	for p in [a,b]:
		if not p is Array or p.size()!=2:return {}
		for v in p:
			if not (v is int or v is float) or not is_finite(float(v)):return {}
		if not world.valid_location(float(p[0]),float(p[1])):return {}
		var m:Array=world.global_meters(float(p[0]),float(p[1]))
		if m.size()!=2:return {}
		points.append(Vector2i(floori(m[0]),floori(m[1])))
	var x:=mini(points[0].x,points[1].x);var z:=mini(points[0].y,points[1].y)
	var r:Dictionary={"x":x,"z":z,"width":absi(points[0].x-points[1].x)+1,"depth":absi(points[0].y-points[1].y)+1}
	return r if _rect_ok(world,r) else {}
func rows()->Array[Dictionary]:return _rows.duplicate(true)
func record(id:int)->Dictionary:
	for row in _rows:
		if int(row.id)==id:return row.duplicate(true)
	return {}
func at_point(world,point:Variant)->Dictionary:
	var rect:=rect_points(world,point,point)
	if rect.is_empty():return {}
	for row in _rows:
		if Tiles.overlaps(rect,row.tiles):return row.duplicate(true)
	return {}
func nearby(world,point:Variant)->Array[Dictionary]:
	var tile:=rect_points(world,point,point)
	if tile.is_empty():return []
	var ranked:Array=[]
	for row in _rows:
		var t:Dictionary=row.tiles
		var dx:=float(t.x)+float(t.width)*.5-float(tile.x)-.5
		var dz:=float(t.z)+float(t.depth)*.5-float(tile.z)-.5
		var distance:=dx*dx+dz*dz
		if distance<=40000.0:ranked.append([distance,int(row.id),row])
	ranked.sort_custom(func(a,b):return a[0]<b[0] if a[0]!=b[0] else a[1]<b[1])
	var out:Array[Dictionary]=[]
	for i in mini(ranked.size(),24):
		var row:Dictionary=ranked[i][2];var t:Dictionary=row.tiles
		var geo:Array=world.from_global_meters(float(t.x)+float(t.width)*.5,float(t.z)+float(t.depth)*.5)
		out.append({"lat":float(geo[0]),"lon":float(geo[1]),"width_m":t.width,"depth_m":t.depth,"orientation_deg":0,"status":"pending","zone_kind":row.kind})
	return out
func snapshot(world)->Dictionary:return {"schema":1,"seed":str(world.world_seed),"next":_next,"rows":rows()}
func empty()->bool:return _rows.is_empty()
static func valid_snapshot(world,raw:Variant,day:int)->bool:
	if not Tiles.enabled(world) or not raw is Dictionary or raw.size()!=4 or raw.get("schema")!=1 or raw.get("seed")!=str(world.world_seed) or not _whole(raw.get("next"),1,MAX_SERIAL) or not raw.get("rows") is Array or raw.rows.size()>MAX_ZONES:return false
	var previous:=0;var rectangles:Array=[]
	for row in raw.rows:
		if not row is Dictionary or row.size()!=4 or not _whole(row.get("id"),previous+1,int(raw.next)-1) or not row.get("kind") is String or row.kind not in TYPES or not _whole(row.get("day"),0,day) or not _rect_ok(world,row.get("tiles")):return false
		previous=int(row.id)
		for r in rectangles:
			if Tiles.overlaps(row.tiles,r):return false
		rectangles.append(row.tiles)
	return true
func restore(world,raw:Variant,day:int)->bool:
	if not valid_snapshot(world,raw,day):return false
	var next_rows:Array[Dictionary]=[]
	for row in raw.rows:
		var t:Dictionary=row.tiles
		next_rows.append({"id":int(row.id),"kind":str(row.kind),"day":int(row.day),"tiles":{"x":int(t.x),"z":int(t.z),"width":int(t.width),"depth":int(t.depth)}})
	_rows=next_rows;_next=int(raw.next)
	return true
func _failure(reason:String)->Dictionary:return {"ok":false,"reason":reason}
func quote(world,owner,day:int,kind:String,rect:Dictionary,editing:int=0)->Dictionary:
	if owner==null or not owner.matches_view_world(world) or owner.current_day()!=day or owner.pending_work() or kind not in TYPES or not _rect_ok(world,rect):return _failure("Choose 1–32 tiles per side in the completed-day city.")
	if editing==0 and (_rows.size()>=MAX_ZONES or _next>=MAX_SERIAL):return _failure("Zone limit reached. Remove or edit an existing zone.")
	if editing!=0 and record(editing).is_empty():return _failure("Selected zone no longer exists.")
	var center:Array=world.from_global_meters(float(rect.x)+float(rect.width)*.5,float(rect.z)+float(rect.depth)*.5)
	if center.size()!=2:return _failure("Site coordinates unavailable.")
	var out:Dictionary={"ok":false,"kind":kind,"tiles":rect.duplicate(true),"lat":float(center[0]),"lon":float(center[1]),"width_m":int(rect.width),"depth_m":int(rect.depth),"orientation_deg":0,"status":"prohibited","zone_kind":kind,"editing":editing,"day":day}
	for row in _rows:
		if row.id!=editing and Tiles.overlaps(row.tiles,rect):
			out.reason="This overlaps zone %d."%row.id;return out
	var evidence:Dictionary=owner.zoning_site_review(rect,day)
	out.merge(evidence,true)
	if not out.get("ok",false):return out
	out.status="suitable"
	out.token=JSON.stringify([str(world.world_seed),day,_next,_rows,editing,kind,rect,evidence],"",true,true).sha256_text()
	out.reason="%s %d × %d tiles; %d m of maintained road frontage. Annotation only; normal Build review still required."%[kind.capitalize(),rect.width,rect.depth,out.frontage_m]
	return out
func commit(world,owner,day:int,proposal:Dictionary)->Dictionary:
	if not proposal.get("kind") is String or not proposal.get("tiles") is Dictionary or not _whole(proposal.get("editing"),0,MAX_SERIAL) or not proposal.get("token") is String:return _failure("Review a valid zone first.")
	var fresh:=quote(world,owner,day,proposal.kind,proposal.tiles,int(proposal.editing))
	if not fresh.get("ok",false) or fresh.get("token","")!=proposal.token:return _failure("The site or zone review changed. Inspect again.")
	var id:=int(proposal.editing)
	if id==0:
		id=_next;_next+=1
		_rows.append({"id":id,"kind":str(fresh.kind),"tiles":fresh.tiles.duplicate(true),"day":day})
	else:
		for i in _rows.size():
			if int(_rows[i].id)==id:
				_rows[i]={"id":id,"kind":str(fresh.kind),"tiles":fresh.tiles.duplicate(true),"day":day};break
	return {"ok":true,"reason":"Zone %d saved as a planning annotation. No buildings or resources created."%id,"id":id}
func erase(id:int)->bool:
	for i in _rows.size():
		if int(_rows[i].id)==id:
			_rows.remove_at(i);return true
	return false
