class_name OriginFallPlanetAtlasCatalog
extends RefCounted
## Developer-only, read-only presentation adapter for the authoritative seed-built registry.
## It neither generates locations nor grants discoveries, resource stocks, or access.
const World=preload("res://planet_world.gd")
const GROUPS:Array[String]=["ocean","mountain","river","lake","forest","deposit","cave","rock"]
const DISPLAY:Dictionary={"ocean":"Ocean","mountain":"Mountain","river":"River","lake":"Lake","forest":"Forest","deposit":"Deposit","cave":"Cave","rock":"Rock"}
const COUNTS:Array[int]=[3,325,653,884,5683,7894,3452,5942]
const PREFIX:Array[String]=["OCN","MTN","RIV","LAK","FOR","DEP","CAV","RCK"]
const WIDTHS:Array[int]=[4,4,4,4,5,5,5,5]
const TOTAL:=24836
const PAGE_SIZE:=20
const MAX_PAGE_SIZE:=24
const CHUNK_LIMIT:=768
const UI_CHUNK_LIMIT:=256
const UI_TIME_LIMIT_USEC:=3000
const MAX_QUERY_CHARS:=80
const MAX_TOKENS:=6
var _world:World
var _arrays:Array=[]
var _offsets:PackedInt32Array=PackedInt32Array()
var _ocean_anchors:Dictionary={}
var _revision:=0
var _bound_seed:=0
var _total:=0

func bind_world(world)->bool:
	_revision+=1
	_world=null
	_arrays.clear()
	_offsets.clear()
	_ocean_anchors.clear()
	_total=0
	_bound_seed=0
	if not (world is World) or world.atlas.size()!=World.WIDTH*World.HEIGHT*World.RECORD:return false
	var f=world.features
	var arrays:Array=[f.oceans,f.mountains,f.rivers,f.lakes,f.forests,f.deposits,f.caves,f.rocks]
	var offset:=0
	for i in range(arrays.size()):
		if not (arrays[i] is Array) or arrays[i].size()!=COUNTS[i]:return false
		_offsets.append(offset)
		offset+=arrays[i].size()
	if offset!=TOTAL:return false
	_offsets.append(offset)
	_arrays=arrays
	_world=world
	_bound_seed=world.world_seed
	_total=offset
	return true

func revision()->int:return _revision
func seed()->int:return _bound_seed
func count()->int:return _total if is_bound() else 0
func is_bound()->bool:
	# A same-object rebuild to a new seed must be explicitly rebound by the owner.
	return _world!=null and _world.world_seed==_bound_seed and _total==TOTAL

func group_count(group:String)->int:
	if not is_bound():return 0
	var i:=GROUPS.find(group)
	return COUNTS[i] if i>=0 else TOTAL if group=="all" else 0

func _group_index(global_index:int)->int:
	if global_index<0 or global_index>=_total:return -1
	for i in range(GROUPS.size()):
		if global_index<_offsets[i+1]:return i
	return -1

func _key(group_index:int,_index:int,row:Dictionary)->String:
	# Oceans have integer source IDs; OCN-xxxx is explicitly a noncanonical UI locator.
	return "OCN-%04d"%int(row.id) if group_index==0 else str(row.id)

func _summary(global_index:int)->Dictionary:
	var g:=_group_index(global_index)
	if g<0:return {}
	var index:=global_index-_offsets[g]
	var r:Dictionary=_arrays[g][index]
	var extra:=""
	match GROUPS[g]:
		"lake":extra="Freshwater" if r.freshwater else "Saline"
		"forest":extra=str(r.type)
		"deposit":extra=str(r.type)
	return {"key":_key(g,index,r),"source_id":r.id,"name":str(r.name),"group":GROUPS[g],"kind":DISPLAY[GROUPS[g]],"qualifier":extra}

func _normalized_tokens(query:String)->PackedStringArray:
	var q:=query.left(MAX_QUERY_CHARS).strip_edges().to_lower().replace("\t"," ").replace("\n"," ").replace("\r"," ")
	var tokens:=PackedStringArray()
	for t in q.split(" ",false):
		if not t.is_empty() and tokens.size()<MAX_TOKENS:tokens.append(t)
	return tokens

func begin_query(query:String="",group:String="all")->Dictionary:
	if not is_bound():return {"valid":false,"error":"No valid developer atlas bound."}
	var gi:=GROUPS.find(group)
	if gi<0 and group!="all":return {"valid":false,"error":"Unknown feature category."}
	var start:=_offsets[gi] if gi>=0 else 0
	var end:=_offsets[gi+1] if gi>=0 else _total
	var tokens:=_normalized_tokens(query)
	# Empty queries use a virtual contiguous range; no match array or scan required.
	return {"valid":true,"revision":_revision,"seed":_bound_seed,"tokens":tokens,"group":group,"start":start,"end":end,"cursor":start if not tokens.is_empty() else end,"done":tokens.is_empty(),"matches":PackedInt32Array(),"virtual":tokens.is_empty(),"total":end-start if tokens.is_empty() else 0}

func _owns(query:Dictionary)->bool:
	if not is_bound() or not query.get("valid",false) or int(query.get("revision",-1))!=_revision or int(query.get("seed",0))!=_bound_seed:return false
	# Validate query state before indexing. Public query dictionaries are caller-owned.
	for key in ["start","end","cursor","total"]:
		if not (query.get(key) is int):return false
	if not (query.get("matches") is PackedInt32Array) or not (query.get("tokens") is PackedStringArray):return false
	if not (query.get("done") is bool) or not (query.get("virtual") is bool):return false
	var gi:=GROUPS.find(str(query.get("group","")))
	if gi<0 and str(query.get("group",""))!="all":return false
	var start:=_offsets[gi] if gi>=0 else 0
	var end:=_offsets[gi+1] if gi>=0 else _total
	if query.start!=start or query.end!=end or int(query.cursor)<start or int(query.cursor)>end:return false
	if bool(query.done)!=(int(query.cursor)==end):return false
	if query.virtual:return query.tokens.is_empty() and query.matches.is_empty() and query.done and int(query.total)==end-start
	if query.tokens.is_empty() or query.tokens.size()>MAX_TOKENS:return false
	for token in query.tokens:
		if token.is_empty() or token.length()>MAX_QUERY_CHARS:return false
	return int(query.total)==query.matches.size() and query.matches.size()<=int(query.cursor)-start

func _matches(global_index:int,tokens:PackedStringArray)->bool:
	var gi:=_group_index(global_index)
	if gi<0:return false
	var row:Dictionary=_arrays[gi][global_index-_offsets[gi]]
	var haystack:=(str(row.name)+" "+_key(gi,global_index-_offsets[gi],row)+" "+GROUPS[gi]).to_lower()
	# Only actual known catalog qualifiers, never inferred reserves or manufactured descriptions.
	match GROUPS[gi]:
		"lake":haystack+=" freshwater" if row.freshwater else " saline salt lake"
		"forest":haystack+=" "+str(row.type).to_lower()
		"deposit":haystack+=" "+str(row.type).to_lower()+" "+str(row.geology).to_lower()
	for t in tokens:
		if not haystack.contains(t):return false
	return true

func scan_step(query:Dictionary,requested_budget:int=CHUNK_LIMIT,requested_time_limit_usec:int=0)->Dictionary:
	if not _owns(query):return {"ok":false,"error":"Atlas query expired; bind the active world again."}
	if bool(query.done):return {"ok":true,"done":true,"examined":0,"scanned":int(query.end)-int(query.start),"span":int(query.end)-int(query.start),"total":int(query.total)}
	var budget:=clampi(requested_budget,1,CHUNK_LIMIT)
	var cursor:=int(query.cursor)
	var end:=int(query.end)
	var stop:=mini(cursor+budget,end)
	var matches:PackedInt32Array=query.matches
	var tokens:PackedStringArray=query.tokens
	# Optional wall-time guard schedules presentation work only, never changes
	# query ordering/result, seed, world state or simulation outcomes.
	var deadline:=Time.get_ticks_usec()+clampi(requested_time_limit_usec,1000,5000) if requested_time_limit_usec>0 else 0
	var processed:=cursor
	for i in range(cursor,stop):
		if _matches(i,tokens):matches.append(i)
		processed=i+1
		if deadline>0 and (processed-cursor)%16==0 and Time.get_ticks_usec()>=deadline:break
	query.matches=matches
	query.cursor=processed
	query.total=matches.size()
	query.done=processed==end
	return {"ok":true,"done":bool(query.done),"examined":processed-cursor,"scanned":processed-int(query.start),"span":end-int(query.start),"total":int(query.total)}

func page(query:Dictionary,requested_page:int=0,requested_size:int=PAGE_SIZE)->Dictionary:
	if not _owns(query):return {"ok":false,"error":"Atlas query expired."}
	if not bool(query.done):return {"ok":false,"error":"Atlas search still in progress."}
	var size:=clampi(requested_size,1,MAX_PAGE_SIZE)
	var total:=int(query.total)
	var pages:=maxi(1,ceili(float(total)/float(size)))
	var page_no:=clampi(requested_page,0,pages-1)
	var start:=page_no*size
	var stop:=mini(start+size,total)
	var output:Array[Dictionary]=[]
	var matches:PackedInt32Array=query.matches
	for i in range(start,stop):
		var gi:=int(query.start)+i if bool(query.virtual) else int(matches[i])
		if gi<int(query.start) or gi>=int(query.end):return {"ok":false,"error":"Invalid atlas query index."}
		var summary:=_summary(gi)
		if not summary.is_empty():output.append(summary)
	return {"ok":true,"revision":_revision,"seed":_bound_seed,"rows":output,"total":total,"page":page_no,"page_count":pages,"page_size":size,"first":start+1 if total>0 else 0,"last":stop}

func _lookup(key:String)->Array:
	if not is_bound():return []
	var k:=key.strip_edges().to_upper()
	for g in range(PREFIX.size()):
		if not k.begins_with(PREFIX[g]+"-"):continue
		var n:=k.substr(4)
		# Strict decimal format; no overflow, arbitrary indexing or hidden cross-group access.
		if n.length()!=WIDTHS[g] or not n.is_valid_int():return []
		for c in n:
			if c<"0" or c>"9":return []
		var i:=int(n)-1
		if i<0 or i>=_arrays[g].size():return []
		var row:Dictionary=_arrays[g][i]
		if _key(g,i,row)!=k:return []
		return [g,i,row]
	return []

func _valid_cell(c:int)->bool:return c>=0 and c<World.WIDTH*World.HEIGHT
func _cell_center(c:int)->Array[float]:
	if not _valid_cell(c):return []
	return _world.center(Vector2i(c%World.WIDTH,c/World.WIDTH))

func _interior_ocean_cell(i:int,ocean_id:int)->bool:
	var record:=World.RECORD
	var width:=World.WIDTH
	var height:=World.HEIGHT
	if int(_world.atlas[i*record])!=ocean_id:return false
	var x:=i%width
	var y:int=i/width
	if y<=0 or y>=height-1:return false
	return int(_world.atlas[(y*width+posmod(x-1,width))*record])==ocean_id and int(_world.atlas[(y*width+posmod(x+1,width))*record])==ocean_id and int(_world.atlas[(i-width)*record])==ocean_id and int(_world.atlas[(i+width)*record])==ocean_id

func _ocean_anchor(ocean_id:int)->int:
	if _ocean_anchors.has(ocean_id):return int(_ocean_anchors[ocean_id])
	# A deterministic actual interior basin cell, not an invented geographic centroid.
	# Probe a sparse grid first (~8k positions maximum); exact full-grid fallback
	# is used only for unusually narrow basins. Cache at most three numeric anchors.
	var width:=World.WIDTH
	var height:=World.HEIGHT
	for y in range(4,height-1,8):
		for x in range(4,width,8):
			var i:=y*width+x
			if _interior_ocean_cell(i,ocean_id):
				_ocean_anchors[ocean_id]=i
				return i
	var fallback:=-1
	for i in range(width*height):
		if int(_world.atlas[i*World.RECORD])!=ocean_id:continue
		if fallback<0:fallback=i
		if _interior_ocean_cell(i,ocean_id):
			_ocean_anchors[ocean_id]=i
			return i
	if fallback>=0:_ocean_anchors[ocean_id]=fallback
	return fallback

func _point_matches_cell(lat:float,lon:float,c:int)->bool:
	if not is_finite(lat) or not is_finite(lon) or absf(lat)>PI/2.0 or lon< -PI or lon>=PI:return false
	if not _valid_cell(c):return false
	var actual:Vector2i=_world.cell(lat,lon)
	return actual.y*World.WIDTH+actual.x==c

func _point(c:int)->Dictionary:
	var coord:=_cell_center(c)
	if coord.size()!=2:return {}
	return {"cell":c,"latitude_radians":coord[0],"longitude_radians":coord[1]}

func detail(key:String)->Dictionary:
	var lookup:=_lookup(key)
	if lookup.is_empty():return {}
	var gi:int=lookup[0]
	var i:int=lookup[1]
	var r:Dictionary=lookup[2]
	var group:=GROUPS[gi]
	var c:=-1
	var source_point:Dictionary={}
	var kind:="Registered feature coordinate"
	match group:
		"ocean":
			c=_ocean_anchor(int(r.id))
			kind="Representative basin cell, not a centroid"
		"river":
			c=int(r.source_cell)
			kind="Registered headwater cell center"
		"forest":
			if r.cells.is_empty():return {}
			c=int(r.cells[0])
			kind="First registered forest cell center, not a centroid"
		_:
			c=int(r.cell)
			source_point={"cell":c,"latitude_radians":float(r.lat),"longitude_radians":float(r.lon)}
	if not _valid_cell(c):return {}
	var point:=_point(c) if source_point.is_empty() else source_point
	if point.is_empty() or not _point_matches_cell(float(point.latitude_radians),float(point.longitude_radians),c):return {}
	var cell:=Vector2i(c%World.WIDTH,c/World.WIDTH)
	var field:Dictionary=_world.field(cell)
	var known:Dictionary={}
	match group:
		"ocean":
			if int(field.ocean)!=int(r.id):return {}
			known={"area_km2":int(r.area_km2),"basin_source_id":int(r.id)}
		"mountain":
			known={"height_m":int(r.height_m),"radius_m":float(r.radius_m)}
		"river":
			var mouth:=_point(int(r.mouth_cell))
			if mouth.is_empty() or int(r.ocean)<1 or int(r.ocean)>_arrays[0].size():return {}
			known={"headwater_width_m":int(r.headwater_width_m),"path_cell_count":r.path.size(),"source_cell":int(r.source_cell),"mouth_cell":int(r.mouth_cell),"mouth_latitude_radians":mouth.latitude_radians,"mouth_longitude_radians":mouth.longitude_radians,"destination_ocean_source_id":int(r.ocean),"destination_ocean_name":str(_arrays[0][int(r.ocean)-1].name)}
		"lake":
			known={"freshwater":bool(r.freshwater),"radius_m":float(r.radius_m),"surface_m":float(r.surface_m),"eccentricity":float(r.eccentricity),"bearing_radians":float(r.bearing),"lobes":int(r.lobes)}
		"forest":
			known={"forest_type":str(r.type),"area_km2":int(r.area_km2),"cell_count":r.cells.size()}
		"deposit":
			known={"deposit_type":str(r.type),"geology":str(r.geology),"grade_fraction":float(r.grade_fraction),"depth_m":float(r.depth_m),"asset_id":str(r.asset)}
		"cave":
			known={"entrance_width_m":float(r.entrance_width_m),"bearing_radians":float(r.bearing),"asset_id":str(r.asset),"exterior_only":bool(r.exterior_only)}
		"rock":
			known={"height_m":float(r.height_m),"radius_m":float(r.radius_m),"asset_id":str(r.asset)}
	var biome:=int(field.biome)
	var province_id:=0
	var province_name:=""
	var soil:=""
	if _world.environment_revision>0 and _world.environment.provinces.size()==World.WIDTH*World.HEIGHT:
		province_id=int(_world.environment.provinces[c])
		var province:Dictionary=_world.environment.profiles.get(province_id,{})
		province_name=str(province.get("name",""))
		soil=str(province.get("soil",""))
	return {"key":_key(gi,i,r),"source_id":r.id,"name":str(r.name),"group":group,"kind":DISPLAY[group],"location":point,"coordinate_kind":kind,"known":known,"atlas_biome_id":biome,"atlas_biome":World.BIOMES[biome] if biome>=0 and biome<World.BIOMES.size() else "Unknown","environment_province_id":province_id,"environment_province_name":province_name,"regional_soil":soil,"atlas_elevation_m":int(field.elevation),"atlas_temperature_c":int(field.temp),"atlas_moisture_fraction":float(field.moisture),"seed":_bound_seed,"revision":_revision,"developer_only":true}

func locate(key:String,expected_revision:int)->Dictionary:
	# No teleport here. The owner of the world UI decides if a developer jump is allowed.
	if expected_revision!=_revision:return {}
	var d:=detail(key)
	if d.is_empty():return {}
	return {"key":d.key,"latitude_radians":d.location.latitude_radians,"longitude_radians":d.location.longitude_radians,"seed":_bound_seed,"revision":_revision}
