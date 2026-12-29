extends RefCounted
## Compact read-only geography excerpt from the exact actual source worker.
## Never retains Planet, native state, deposits, stock, or NPC discoveries.
const Planet=preload("res://planet_world.gd")
const Catalog=preload("res://planet_atlas_catalog.gd")
const Frame=preload("res://game/scripts/originai_local_coordinate_frame.gd")
const GROUPS=["ocean","mountain","river","lake","forest","cave","rock"]
const LABELS=["Oceans","Mountains","Rivers","Lakes","Forests","Caves","Rocks"]
const COUNTS=[3,325,653,884,5683,3452,5942]
const TOTAL=16942
const PIXELS=Planet.WIDTH*Planet.HEIGHT
const PAGE_SIZE=20
const MAX_QUERY_CHARS=80
const MAX_QUERY_TOKENS=6
const MAX_SCAN_PER_FRAME=256
const MAX_SCAN_USEC=3000
var texture:ImageTexture
var metadata:Dictionary={}
var names:=PackedStringArray()
var keys:=PackedStringArray()
var descriptions:=PackedStringArray()
var coords:=PackedFloat64Array()
var cells:=PackedInt32Array()
var groups:=PackedByteArray()
var offsets:=PackedInt32Array()
var codes:=PackedByteArray()
var ocean_areas:=PackedInt64Array()
var season_names:=PackedStringArray()
var image_sha:=""
var catalogue_sha:=""
var text_bytes:=0

static func _sha(bytes:PackedByteArray)->String:
	var ctx:=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256);ctx.update(bytes)
	return ctx.finish().hex_encode()

static func _safe_text(value:Variant,limit:int=240)->bool:
	return value is String and not value.is_empty() and value.to_utf8_buffer().size()<=limit and not value.contains("\n") and not value.contains("\r") and not value.to_utf8_buffer().has(0)

static func _describe(detail:Dictionary)->String:
	var known:Dictionary=detail.known
	var fact:=""
	match str(detail.group):
		"ocean":fact="%s km²"%str(int(known.area_km2))
		"mountain","rock":fact="%s m height"%str(int(known.height_m))
		"river":fact="Headwater %s m wide • to %s"%[str(int(known.headwater_width_m)),str(known.destination_ocean_name)]
		"lake":fact="%s • source radius %s m"%["Freshwater" if known.freshwater else "Saline",str(roundi(float(known.radius_m)))]
		"forest":fact="%s • %s km²"%[str(known.forest_type),str(int(known.area_km2))]
		"cave":fact="Exterior entrance • %s m wide"%str(roundi(float(known.entrance_width_m)))
	return "%s • %s • %s"%[str(detail.coordinate_kind),str(detail.atlas_biome),fact]

static func _pack(result:Dictionary)->Dictionary:
	# The existing verifier has already reconstructed and authenticated the
	# actual seed/atlas/environment. Every retained locator comes from the
	# original catalog's own validated representative-point implementation.
	var planet:Planet=result.planet
	var receipt:Dictionary=result.receipt
	if planet.atlas.size()!=PIXELS*Planet.RECORD or planet.atlas_hash()!=receipt.atlas_sha256 or planet.environment_hash()!=receipt.environment_sha256:return {"error":"Actual source atlas/environment identity mismatch"}
	var catalogue:=Catalog.new()
	if not catalogue.bind_world(planet):return {"error":"Actual geographic feature registry shape invalid"}
	var arrays:Array=[planet.features.oceans,planet.features.mountains,planet.features.rivers,planet.features.lakes,planet.features.forests,planet.features.caves,planet.features.rocks]
	var n:=PackedStringArray();var k:=PackedStringArray();var descriptions_out:=PackedStringArray()
	var p:=PackedFloat64Array();var cell_ids:=PackedInt32Array();var g:=PackedByteArray();var ranges:=PackedInt32Array()
	var areas:=PackedInt64Array();var seasons:=PackedStringArray()
	for i in GROUPS.size():
		ranges.append(n.size())
		if arrays[i].size()!=COUNTS[i]:return {"error":"Unexpected actual source count: "+GROUPS[i]}
		for row in arrays[i]:
			var key:="OCN-%04d"%int(row.id) if i==0 else str(row.id)
			var detail:=catalogue.detail(key)
			if detail.is_empty() or detail.group!=GROUPS[i] or detail.name!=row.name:return {"error":"Invalid actual source locator: "+key}
			var desc:=_describe(detail)
			if not _safe_text(detail.name,128) or not _safe_text(detail.key,32) or not _safe_text(desc,384):return {"error":"Invalid actual source locator text: "+key}
			n.append(detail.name);k.append(detail.key);descriptions_out.append(desc);g.append(i)
			p.append(float(detail.location.latitude_radians));p.append(float(detail.location.longitude_radians));cell_ids.append(int(detail.location.cell))
			if i==0:areas.append(int(detail.known.area_km2))
	ranges.append(n.size())
	if n.size()!=TOTAL or areas.size()!=3:return {"error":"Unexpected actual locator totals"}
	for season in planet.features.seasons:
		if not _safe_text(season,128):return {"error":"Invalid actual source season name"}
		seasons.append(season)
	if seasons.size()!=6:return {"error":"Unexpected actual source season count"}
	var coarse:=PackedByteArray();coarse.resize(PIXELS)
	for i in PIXELS:
		var ocean:int=planet.atlas[i*Planet.RECORD]
		var biome:int=planet.atlas[i*Planet.RECORD+1]
		if ocean<0 or ocean>3 or biome<0 or biome>=Planet.BIOMES.size():return {"error":"Invalid actual source atlas cell"}
		coarse[i]=ocean*16+biome
	var image:=planet.map_image()
	if image.is_empty() or image.get_width()!=Planet.WIDTH or image.get_height()!=Planet.HEIGHT or image.get_format()!=Image.FORMAT_RGB8:return {"error":"Actual source map image unavailable"}
	var name_bytes:="\n".join(n).to_utf8_buffer();var key_bytes:="\n".join(k).to_utf8_buffer();var desc_bytes:="\n".join(descriptions_out).to_utf8_buffer()
	var exact:=HashingContext.new();exact.start(HashingContext.HASH_SHA256)
	for bytes in [coarse,p.to_byte_array(),cell_ids.to_byte_array(),g,name_bytes,key_bytes,desc_bytes,areas.to_byte_array(),"\n".join(seasons).to_utf8_buffer()]:exact.update(bytes)
	return {"source_digest":result.digest,"atlas_sha256":receipt.atlas_sha256,"environment_sha256":receipt.environment_sha256,"planet_seed":receipt.planet_seed,"latitude_prad":receipt.latitude_prad,"longitude_prad":receipt.longitude_prad,"schema":int(receipt.schema),"image":image,"image_sha":_sha(image.get_data()),"catalogue_sha":exact.finish().hex_encode(),"names":n,"keys":k,"descriptions":descriptions_out,"coords":p,"cells":cell_ids,"groups":g,"offsets":ranges,"codes":coarse,"ocean_areas":areas,"season_names":seasons,"text_bytes":name_bytes.size()+key_bytes.size()+desc_bytes.size()}

static func enrich(check:Callable)->Dictionary:
	var result:Dictionary=check.call()
	if not result.get("ok",false):return result
	var packet:=_pack(result) if result.get("planet") is Planet else {}
	if packet.is_empty() or packet.has("error"):result["source_atlas_error"]=str(packet.get("error","Verified local source; compact global atlas unavailable"))
	else:result["source_atlas"]=packet
	return result

func bind_verified(result:Dictionary,digest:String)->bool:
	texture=null;metadata.clear();names.clear();keys.clear();descriptions.clear();coords.clear();cells.clear();groups.clear();offsets.clear();codes.clear();ocean_areas.clear();season_names.clear();image_sha="";catalogue_sha="";text_bytes=0
	var packet:Variant=result.get("source_atlas")
	var receipt:Variant=result.get("receipt")
	if not packet is Dictionary or not receipt is Dictionary or not Frame._hash(digest) or result.get("digest")!=digest or packet.get("source_digest")!=digest:return false
	for key in ["atlas_sha256","environment_sha256","planet_seed","latitude_prad","longitude_prad","schema"]:
		if packet.get(key)!=receipt.get(key):return false
	if not Frame._hash(packet.get("image_sha")) or not Frame._hash(packet.get("catalogue_sha")):return false
	var image:Variant=packet.get("image")
	if not image is Image or image.get_width()!=Planet.WIDTH or image.get_height()!=Planet.HEIGHT or image.get_format()!=Image.FORMAT_RGB8:return false
	if not packet.get("codes") is PackedByteArray or packet.codes.size()!=PIXELS or not packet.get("names") is PackedStringArray or packet.names.size()!=TOTAL or not packet.get("keys") is PackedStringArray or packet.keys.size()!=TOTAL or not packet.get("descriptions") is PackedStringArray or packet.descriptions.size()!=TOTAL:return false
	if not packet.get("coords") is PackedFloat64Array or packet.coords.size()!=2*TOTAL or not packet.get("cells") is PackedInt32Array or packet.cells.size()!=TOTAL or not packet.get("groups") is PackedByteArray or packet.groups.size()!=TOTAL or not packet.get("offsets") is PackedInt32Array or packet.offsets.size()!=GROUPS.size()+1:return false
	var start:=0
	for i in GROUPS.size():
		if packet.offsets[i]!=start:return false
		start+=COUNTS[i]
	if not Frame._integer(packet.get("text_bytes"),0,16*1024*1024) or packet.offsets[-1]!=TOTAL or not packet.get("ocean_areas") is PackedInt64Array or packet.ocean_areas.size()!=3 or not packet.get("season_names") is PackedStringArray or packet.season_names.size()!=6:return false
	texture=ImageTexture.create_from_image(image)
	if texture==null:return false
	metadata={"source_digest":digest,"atlas_sha256":receipt.atlas_sha256,"environment_sha256":receipt.environment_sha256,"planet_seed":receipt.planet_seed,"latitude_prad":int(receipt.latitude_prad),"longitude_prad":int(receipt.longitude_prad),"schema":int(receipt.schema)}
	names=packet.names;keys=packet.keys;descriptions=packet.descriptions;coords=packet.coords;cells=packet.cells;groups=packet.groups;offsets=packet.offsets;codes=packet.codes;ocean_areas=packet.ocean_areas;season_names=packet.season_names
	image_sha=packet.image_sha;catalogue_sha=packet.catalogue_sha;text_bytes=int(packet.text_bytes)
	return true

func is_bound_for(digest:String)->bool:
	return texture!=null and metadata.get("source_digest")==digest and names.size()==TOTAL and codes.size()==PIXELS

func anchor()->Array[float]:
	return [float(metadata.latitude_prad)/Frame.PICORAD,float(metadata.longitude_prad)/Frame.PICORAD]

func stats()->Dictionary:
	return {"source_digest":metadata.get("source_digest",""),"image_sha":image_sha,"catalogue_sha":catalogue_sha,"pixel_count":codes.size(),"image_bytes":PIXELS*3,"code_bytes":codes.size(),"feature_count":names.size(),"group_counts":COUNTS.duplicate(),"text_bytes":text_bytes,"coords_bytes":coords.size()*8,"excluded_deposit_locations":Catalog.COUNTS[5]}

func feature(index:int)->Dictionary:
	if index<0 or index>=names.size():return {}
	return {"name":names[index],"key":keys[index],"description":descriptions[index],"group":GROUPS[groups[index]],"latitude":coords[index*2],"longitude":coords[index*2+1],"cell":cells[index]}

func cell_summary(latitude:float,longitude:float)->Dictionary:
	if codes.size()!=PIXELS or not is_finite(latitude) or not is_finite(longitude):return {}
	# Same exact equal-area atlas indexing as Planet.cell; never a native cell.
	var x:=int(floor(fposmod(longitude+PI,TAU)/TAU*Planet.WIDTH))%Planet.WIDTH
	var y:=clampi(int(floor((sin(clampf(latitude,-PI/2,PI/2))+1)*0.5*Planet.HEIGHT)),0,Planet.HEIGHT-1)
	var code:int=codes[y*Planet.WIDTH+x]
	var ocean:=code/16
	return {"cell":Vector2i(x,y),"biome":Planet.BIOMES[code%16],"ocean":names[ocean-1] if ocean>0 else "","latitude":latitude,"longitude":longitude}

func range_for(group:int)->Vector2i:
	if group<0:return Vector2i(0,names.size())
	if group>=GROUPS.size() or offsets.size()!=GROUPS.size()+1:return Vector2i.ZERO
	return Vector2i(offsets[group],offsets[group+1])

func matches(index:int,tokens:PackedStringArray)->bool:
	if index<0 or index>=names.size():return false
	if tokens.is_empty():return true
	var haystack:String=(names[index]+" "+keys[index]+" "+str(GROUPS[groups[index]])+" "+descriptions[index]).to_lower()
	for token in tokens:
		# A mountain can lie in a "Freshwater lake region". Water type
		# filters refer to the registered lake itself, never its biome.
		if token in ["freshwater","saline"]:
			if GROUPS[groups[index]]!="lake" or not descriptions[index].contains(" • "+token.capitalize()+" • "):return false
		elif not haystack.contains(token):return false
	return true

## Distance to a representative catalogue point, never a route or distance
## to a shoreline. Keep coordinates in double precision across the dateline.
func anchor_km(latitude:float,longitude:float)->float:
	var lat:=float(metadata.latitude_prad)/Frame.PICORAD
	var lon:=float(metadata.longitude_prad)/Frame.PICORAD
	var h:=pow(sin((latitude-lat)*0.5),2)+cos(lat)*cos(latitude)*pow(sin((longitude-lon)*0.5),2)
	return (2.0*Planet.RADIUS_M/1000.0)*asin(sqrt(clampf(h,0.0,1.0)))
