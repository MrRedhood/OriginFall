extends RefCounted
## Optional native district. Construction retains ownership of physical buildings.
## Paths are surveyed walking routes, in radians, from a common district hub.
## Use arrays of two doubles rather than single-precision Vector2 coordinates.
const EXTENSION := "res://native/workforce/workforce.gdextension"
var _session: Object
var _owner: Object
var _owner_revision := -1
var _planet: Object
var _seed: String
var _hub: Array
var _sites := {}
var _campus_roles := {}
var _positions := {}
var _research := 0
var _scan := true
var _building_count := -1
# Attached calendars have independent, explicit local/native starting days.
var _calendar := {}
const MAX_NATIVE_DAY := 10000000000000
const MAX_OWNER_DAY := 40000000

func _call_on(session: Object, payload: Dictionary) -> Dictionary:
	var result: Variant = JSON.parse_string(session.call("request", JSON.stringify(payload)))
	if result is Dictionary and result.get("ok") is bool:
		return result
	return {"ok":false, "error":"Malformed native response"}

func _point(p: Array) -> bool:
	return p.size() == 2 and (p[0] is float or p[0] is int) and (p[1] is float or p[1] is int) and is_finite(p[0]) and is_finite(p[1]) and absf(p[0]) <= PI/2 and p[1] >= -PI and p[1] < PI

func _new_session() -> Object:
	if not ClassDB.class_exists("OriginAIWorkforce"):
		if not FileAccess.file_exists(EXTENSION):
			return null
		GDExtensionManager.load_extension(EXTENSION)
	if not ClassDB.class_exists("OriginAIWorkforce"):
		return null
	return ClassDB.instantiate("OriginAIWorkforce")

func _bound() -> bool:
	return is_instance_valid(_session) and is_instance_valid(_owner) and is_instance_valid(_planet) and str(_planet.world_seed) == _seed and _owner.matches_view_world(_planet) and _owner.view_binding_revision()==_owner_revision

func start(owner: Object, planet: Object, hub: Array, region: int, count: int, assets: Dictionary, stores: Dictionary) -> bool:
	if _session != null or owner == null or planet == null or not owner.matches_view_world(planet) or not _point(hub):
		return false
	var candidate := _new_session()
	if candidate == null:
		return false
	var result := _call_on(candidate, {"op":"start","seed":str(planet.world_seed),"region":region,"count":count,"assets":assets,"stores":stores})
	if not result.ok:
		return false
	_owner = owner
	_owner_revision = owner.view_binding_revision()
	_planet = planet
	_seed = str(planet.world_seed)
	_hub = hub.duplicate()
	_session = candidate
	return true

func professions() -> Array:
	if not _bound():
		return []
	return _call_on(_session, {"op":"catalog"}).get("roles", [])

func spellbook() -> Dictionary:
	if not _bound():
		return {"ok":false}
	return _call_on(_session,{"op":"spellbook"})

# Automatic vacancies are restricted to dedicated campuses in this district.
# Explicit road postings made before the first tick take precedence.
func _staff_campuses() -> void:
	var total: int = _owner.instance_count(true)
	if not _scan and _building_count == total:
		return
	_building_count = total
	_scan = false
	if _campus_roles.is_empty():
		for role in professions():
			for definition in role.workplaces:
				if not definition.begins_with("BLD-910"):
					continue
				if not _campus_roles.has(definition):
					_campus_roles[definition] = []
				_campus_roles[definition].append(int(role.id))
	for b in _owner.list_instances():
		if not _campus_roles.has(b.definition_id):
			continue
		if not _owner.is_operational(b.id):
			_scan = true
			continue
		var via := []
		if _sites.has(b.id):
			via = _sites[b.id].path.slice(1,-1)
		var remaining := int(_owner.definition(b.definition_id).get("capacity",0))
		for places in _positions.get(b.id,{}).values():
			remaining -= int(places)
		for role in _campus_roles[b.definition_id]:
			if remaining<=0:
				break
			if _positions.get(b.id,{}).has(role):
				continue
			if advertise(b.id,role,1,via):
				remaining-=1

func _length(planet: Object, path: Array) -> int:
	if path.size() < 2 or path.size() > 128:
		return -1
	var total := 0.0
	for i in range(path.size()):
		if not path[i] is Array or not _point(path[i]):
			return -1
		if i > 0:
			var a: Array = path[i-1]
			var b: Array = path[i]
			total += float(planet.distance_m(a[0],a[1],b[0],b[1]))
	if not is_finite(total) or total <= 0 or total > 2000:
		return -1
	return ceili(total)

func _usable(owner: Object, id: String, site: Dictionary) -> bool:
	if not owner.is_operational(id):
		return false
	var b: Dictionary = owner.get_instance(id)
	return b.get("definition_id") == site.definition and site.path[-1] == [b.lat,b.lon] and not owner.definition(site.definition).is_empty()

func advertise(id: String, role: int, places: int, via: Array = []) -> bool:
	if not _bound() or not _owner.is_operational(id):
		return false
	var serial := id.substr(6).to_int()
	if serial <= 0 or id != "BUILD-%08d" % serial:
		return false
	var b: Dictionary = _owner.get_instance(id)
	var path := [_hub] + via + [[b.lat,b.lon]]
	if not _usable(_owner,id,{"definition":b.definition_id,"path":path}):
		return false
	var distance := _length(_planet,path)
	if distance < 1 or (_sites.has(id) and _sites[id].path != path):
		return false
	if b.definition_id.begins_with("BLD-910"):
		var used := 0
		for filled in _positions.get(id,{}).values():
			used += int(filled)
		if used+places>int(_owner.definition(b.definition_id).get("capacity",0)):
			return false
	var vacancy := {"building":serial,"definition":b.definition_id,"profession":role,"places":places,"meters":distance,"open":true}
	if not _call_on(_session, {"op":"post","vacancy":vacancy}).ok:
		return false
	if not _positions.has(id):
		_positions[id] = {}
	_positions[id][role] = places
	_sites[id] = {"path":path.duplicate(true),"definition":b.definition_id,"open":true}
	return true

# Native workforce day crosses the JSON ABI as canonical decimal text.
func _day_value(value: Variant) -> int:
	if not value is String or value.is_empty() or value.length()>14 or not value.is_valid_int():
		return -1
	var day: int = value.to_int()
	return day if day>=0 and day<=MAX_NATIVE_DAY and str(day)==value else -1

func _owner_day_value(value: Variant) -> int:
	if not (value is int or value is float) or not is_finite(float(value)) or value<0 or value>MAX_OWNER_DAY or floorf(float(value))!=float(value):
		return -1
	return int(value)

func _native_day() -> int:
	var current := _call_on(_session,{"op":"view","offset":0,"limit":1})
	return _day_value(current.get("day")) if current.ok else -1

func _calendar_expected(owner_day: int) -> int:
	if _calendar.is_empty() or owner_day<_calendar.owner_start:
		return -1
	var expected: int = _calendar.native_start + owner_day-_calendar.owner_start
	return expected if expected<=MAX_NATIVE_DAY else -1

## Explicit attachment: a manually stepped district can begin a new local
## calendar anchor, but a previously bound district may not be re-anchored.
func bind_calendar(owner: Object, owner_day: int) -> bool:
	if not _bound() or owner!=_owner or owner_day!=_owner.current_day() or owner_day<0 or owner_day>MAX_OWNER_DAY:
		return false
	var native_day:=_native_day()
	if native_day<0:
		return false
	if not _calendar.is_empty():
		return native_day==_calendar_expected(owner_day)
	_calendar={"owner_start":owner_day,"native_start":native_day}
	return true

func tick_calendar(owner: Object, target_day: int) -> Dictionary:
	if not _bound() or owner!=_owner or _calendar.is_empty() or target_day!=_owner.current_day()+1 or target_day>MAX_OWNER_DAY or not owner.permits_district_tick(self,target_day):
		return {"ok":false,"error":"Invalid attached district calendar target"}
	var expected:=_calendar_expected(_owner.current_day())
	if expected<0 or _native_day()!=expected:
		return {"ok":false,"error":"District calendar mismatch"}
	var result:=_tick()
	if not result.ok:
		return result
	if _day_value(result.get("day"))!=expected+1:
		return {"ok":false,"error":"Native district returned a mismatched day"}
	return result

func tick() -> Dictionary:
	if not _calendar.is_empty():
		return {"ok":false,"error":"Attached district must advance through construction calendar"}
	return _tick()

func _tick() -> Dictionary:
	if not _bound():
		return {"ok":false}
	for id in _sites:
		var site: Dictionary = _sites[id]
		var valid := _usable(_owner,id,site)
		if valid != site.open:
			var changed := _call_on(_session,{"op":"availability","building":id.substr(6).to_int(),"open":valid})
			if not changed.ok:
				return changed
			site.open = valid
	_staff_campuses()
	var report := _call_on(_session, {"op":"tick"})
	if report.ok:
		if _research<16 and report.magic.research>=16:
			_scan = true
		_research = int(report.magic.research)
		if _owner.has_signal("campus_activity") and _owner.has_connections("campus_activity"):
			for id in _positions:
				if not _sites[id].open:
					continue
				for role in _positions[id]:
					var index: int = role-664
					if index>=0 and index<54 and report.spells.casts[floori(index/27.0)][index%27]>0:
						_owner.emit_signal("campus_activity",id)
						break
	return report

func _location(path: Array, meters: float) -> Array:
	for i in range(1,path.size()):
		var a: Array = path[i-1]
		var b: Array = path[i]
		var length := float(_planet.distance_m(a[0],a[1],b[0],b[1]))
		if length > 0 and meters < length:
			var t := meters / length
			return [lerpf(a[0],b[0],t),wrapf(a[1]+wrapf(b[1]-a[1],-PI,PI)*t,-PI,PI)]
		meters -= length
	return path[-1].duplicate()

func residents(offset: int, limit: int) -> Dictionary:
	if not _bound():
		return {"ok":false}
	var result := _call_on(_session,{"op":"view","offset":offset,"limit":limit})
	for row in result.get("rows",[]):
		row.position_rad = _hub.duplicate()
		if row.job != null:
			var id := "BUILD-%08d" % int(row.job.building)
			if not _sites.has(id):
				return {"ok":false}
			row.job.instance_id = id
			row.job.workplace_available = _usable(_owner,id,_sites[id])
			if not row.job.workplace_available and row.job.phase in ["Outbound","Working"]:
				row.job.phase = "Suspended"
			row.position_rad = _location(_sites[id].path,row.job.progress)
	return result

func checkpoint() -> Dictionary:
	if not _bound():
		return {}
	var calendar_data: Dictionary = {}
	if not _calendar.is_empty():
		var owner_day: int = _owner.current_day()
		var expected:=_calendar_expected(owner_day)
		if expected<0 or _native_day()!=expected:
			return {}
		calendar_data={"owner_start":_calendar.owner_start,
			"native_start":str(_calendar.native_start),
			"owner_day":owner_day,"native_day":str(expected)}
	var saved := _call_on(_session,{"op":"save"})
	if not saved.ok:
		return {}
	var result: Dictionary = {"version":2,"seed":_seed,"hub":_hub.duplicate(),"sites":_sites.duplicate(true),"hex":saved.hex}
	if not calendar_data.is_empty():
		result.version=3
		result.calendar=calendar_data
	return result

func restore(owner: Object, planet: Object, data: Dictionary, require_calendar: bool = false) -> bool:
	# JSON.parse produces numeric floats. Normalize only whole finite numbers,
	# not bools, strings, or malformed fractional schema versions.
	var version:=_owner_day_value(data.get("version"))
	if _session != null or owner == null or planet == null or not owner.matches_view_world(planet) or version not in [1,2,3] or data.get("seed") != str(planet.world_seed):
		return false
	if version<3 and data.has("calendar"):
		return false
	if not data.get("hub") is Array or not _point(data.hub) or not data.get("sites") is Dictionary or not data.get("hex") is String:
		return false
	var candidate := _new_session()
	if candidate == null or not _call_on(candidate,{"op":"load","hex":data.hex}).ok:
		return false
	var view := _call_on(candidate,{"op":"view","offset":0,"limit":1})
	if not view.ok or view.get("seed") != str(planet.world_seed):
		return false
	var next_calendar: Dictionary = {}
	var native_day:=_day_value(view.get("day"))
	if native_day<0:
		return false
	if version==3:
		var calendar: Variant = data.get("calendar")
		if not calendar is Dictionary or calendar.size()!=4:
			return false
		var owner_start:=_owner_day_value(calendar.get("owner_start"))
		var owner_day:=_owner_day_value(calendar.get("owner_day"))
		var native_start:=_day_value(calendar.get("native_start"))
		if owner_start<0 or owner_day<owner_start or owner_day!=owner.current_day() or native_start<0 or _day_value(calendar.get("native_day"))!=native_day or native_start+owner_day-owner_start!=native_day:
			return false
		next_calendar={"owner_start":owner_start,"native_start":native_start}
	elif require_calendar:
		# Legacy attached saves do not store their late-start offset.
		# Only zero-offset legacy chronology is provable under the old
		# start-at-native-day-zero rule; never silently invent an offset.
		if native_day!=owner.current_day() or native_day>MAX_OWNER_DAY:
			return false
		next_calendar={"owner_start":0,"native_start":0}
	var checked := {}
	var positions := {}
	for post in view.posts:
		var id := "BUILD-%08d" % int(post.building)
		if not positions.has(id):
			positions[id] = {}
		positions[id][int(post.profession)] = int(post.places)
		var site: Variant = data.sites.get(id)
		if not site is Dictionary or not site.get("path") is Array or _length(planet,site.path) != int(post.meters) or site.path[0] != data.hub:
			return false
		var b: Dictionary = owner.get_instance(id)
		if not b.is_empty() and (b.get("definition_id") != post.definition or [b.lat,b.lon] != site.path[-1]):
			return false
		# Construction is authoritative even when the snapshot predates demolition.
		if not checked.has(id):
			var restored := {"path":site.path.duplicate(true),"definition":post.definition}
			var available := _usable(owner,id,restored)
			if available != post.open:
				var change := _call_on(candidate,{"op":"availability","building":int(post.building),"open":available})
				if not change.ok:
					return false
			restored.open = available
			checked[id] = restored
	if version>=2 and checked.size() != data.sites.size():
		return false
	_session = candidate
	_owner = owner
	_owner_revision = owner.view_binding_revision()
	_planet = planet
	_seed = data.seed
	_hub = data.hub.duplicate()
	_sites = checked
	_positions = positions
	_research = int(view.magic.research)
	_calendar = next_calendar
	return true

## A surveyed road graph. Junctions are lat/lon pairs in radians, including
## the hub and entrance. Each open two-way edge is a pair of array indices.
## Reuse this graph for multiple vacancies. No direct fallback across gaps.
func advertise_by_road(id: String, role: int, places: int, junctions: Array, edges: Array) -> bool:
	if not _bound() or not _owner.is_operational(id) or junctions.size()>8192 or edges.size()>32768:
		return false
	var b: Dictionary = _owner.get_instance(id)
	var source := junctions.find(_hub)
	var target := junctions.find([b.lat,b.lon])
	if source<0 or target<0 or source==target:
		return false
	var graph := AStar3D.new()
	# Unit-sphere chord distance avoids a discontinuity at the date line.
	# Rotate the hub to zero longitude before narrowing to float vectors.
	for i in junctions.size():
		var p: Variant = junctions[i]
		if not p is Array or not _point(p):
			return false
		var longitude: float = p[1]-_hub[1]
		var x := cos(p[0])*cos(longitude)
		graph.add_point(i,Vector3(x-cos(_hub[0]),cos(p[0])*sin(longitude),sin(p[0])-sin(_hub[0]))*float(_planet.RADIUS_M))
	for edge in edges:
		if not edge is Array or edge.size()!=2 or not edge[0] is int or not edge[1] is int:
			return false
		if not graph.has_point(edge[0]) or not graph.has_point(edge[1]) or edge[0]==edge[1]:
			return false
		graph.connect_points(edge[0],edge[1])
	var route := graph.get_id_path(source,target)
	if route.size()<2 or route.size()>128:
		return false
	var via := []
	for i in range(1,route.size()-1):
		via.append(junctions[route[i]])
	return advertise(id,role,places,via)

