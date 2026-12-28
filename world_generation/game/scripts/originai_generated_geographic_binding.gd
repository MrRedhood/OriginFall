class_name OriginFallGeneratedGeographicBinding
extends "res://game/scripts/originai_local_geographic_binding.gd"
## Locally generated, bounded source selection contract. No arbitrary imported
## receipt or native resource conversion. Selection revision is persistent.

const SEED_SAVE_ROOT="user://native_geographic_seeded_v1"
const SELECTION_REVISION=1
const SOURCE_MODE="seeded_local"
const MAX_ATLAS_PROBES=448 # 16 latitude rows x 28 longitude columns
const MAX_CANDIDATES=16
const EXPECTED_CELLS=9216

class Cancellation:
	extends RefCounted
	var lock:=Mutex.new()
	var cancelled:=false
	func cancel()->void:
		lock.lock();cancelled=true;lock.unlock()
	func stopped()->bool:
		lock.lock();var result:=cancelled;lock.unlock();return result

static func valid_seed(seed:Variant)->bool:
	# No imprecise JSON float path, overflowing int clamp or alternate spelling.
	return seed is String and seed.length()<=20 and seed.is_valid_int() and str(int(seed))==seed and seed!="0"

static func native_seed_for(seed:String)->String:
	if not valid_seed(seed):return ""
	# Deterministic dedicated native RNG stream, not a planet coordinate or stock.
	# A 60-bit prefix stays within Godot signed integer precision when used as int.
	return str(("OriginFall seeded local terrain v1:"+seed).sha256_text().substr(0,15).hex_to_int())

static func directory_for(seed:String)->String:
	return ProjectSettings.globalize_path(SEED_SAVE_ROOT.path_join("seed_"+seed)) if valid_seed(seed) else ""

static func dry_class(code:int)->String:
	if code>=1 and code<=3:return "Forest"
	if code==4:return "Plains"
	return ""

static func _sample_code(sample:Dictionary)->int:
	var biome:Variant=sample.get("biome")
	# Do not map water, missing/invalid samples, salt, or unsupported dry biomes.
	if sample.get("water")!="none" or not Frame._integer(biome,0,14):return -1
	return int(biome) if not dry_class(int(biome)).is_empty() else -1

static func _candidate(planet:Planet,seed:String,native_seed:String,anchor:Array[float],stop:Cancellation)->Dictionary:
	if stop.stopped():return {}
	var desc:=Frame.describe(planet,"seeded-local-source-v1",native_seed,Vector2i.ZERO,anchor[0],anchor[1],128)
	var chart:=Frame.new()
	if desc.is_empty() or desc.planet_seed!=seed or not chart.bind(planet,desc,"seeded-local-source-v1",native_seed):return {}
	var rows:Array=[]
	var mask:Dictionary={}
	for cx in range(-1,2):
		for cy in range(-1,2):
			if stop.stopped():return {}
			var samples:Array[int]=[]
			var class_name_value:=""
			for y in 32:
				if stop.stopped():return {}
				for x in 32:
					var point:=chart.project(cx*32+x,cy*32+y)
					if not point.ok:return {}
					var code:=_sample_code(planet.sample(point.latitude_radians,point.longitude_radians,0))
					var cls:=dry_class(code)
					if cls.is_empty():return {}
					if class_name_value.is_empty():class_name_value=cls
					elif class_name_value!=cls:return {} # reject any mixed native chunk
					samples.append(code)
			# A wooded centre is required for the initial primitive survival site.
			if cx==0 and cy==0 and class_name_value!="Forest":return {}
			rows.append({"x":cx,"y":cy,"samples":samples,"classification":class_name_value})
			mask[Vector2i(cx,cy)]=true
	var receipt={"schema":1,"native_seed_u64":native_seed,"planet_seed":seed,"atlas_sha256":desc.atlas_sha256,"environment_sha256":desc.environment_sha256,"generator_revision":desc.generator_revision,"environment_revision":desc.environment_revision,"flora_revision":desc.flora_revision,"flora_contract":desc.flora_contract,"latitude_prad":int(desc.latitude_prad),"longitude_prad":int(desc.longitude_prad),"radius_cells":128,"sample_day":0,"chunks":rows}
	var payload:=JSON.stringify(receipt,"",false,true)
	if payload.to_utf8_buffer().size()>MAX_RECEIPT_BYTES:return {}
	return {"ok":true,"receipt":receipt,"payload":payload,"digest":payload.sha256_text(),"allowed":mask,"sample_count":EXPECTED_CELLS,"selection_revision":SELECTION_REVISION,"planet":planet}

## Bounded worker: existing planet generator's finite four-attempt build is
## not preempted; cancellation is checked before/after it and between sampled
## rows. Never installs a native world or calls UI from this worker.
static func generate(seed:String,stop:Cancellation)->Dictionary:
	if not valid_seed(seed) or stop==null:return _error("Invalid signed, nonzero decimal sphere seed")
	if stop.stopped():return _error("Source generation cancelled")
	var planet:=Planet.new()
	if not planet.new_world(int(seed),Planet.FLORA_LEGACY):return _error("OriginFall planet generation failed")
	if stop.stopped():return _error("Source generation cancelled")
	var native_seed:=native_seed_for(seed)
	# Stable rotated coarse atlas scan, away from the mathematical poles, only
	# suitable actual forest cells. 30 km geodesic offset is part of revision 1.
	# Candidate filtering does not attest a native chunk: every final centre is
	# sampled by _candidate before acceptance.
	var offset:=posmod(int(native_seed),Planet.WIDTH)
	var probes:=0
	var candidates:=0
	for y in range(120,380,17):
		for k in 28:
			if stop.stopped():return _error("Source generation cancelled")
			probes+=1
			if probes>MAX_ATLAS_PROBES:return _error("Bounded suitable source search exhausted")
			var c:=Vector2i(posmod(offset+k*37,Planet.WIDTH),y)
			var field:=planet.field(c)
			if field.ocean!=0 or int(field.biome) not in [1,2,3]:continue
			var center:=planet.center(c)
			var anchor:=planet.geodesic(center[0],center[1],30000.0,30000.0)
			if _sample_code(planet.sample(anchor[0],anchor[1],0)) not in [1,2,3]:continue
			candidates+=1
			var result:=_candidate(planet,seed,native_seed,anchor,stop)
			if result.get("ok",false):
				if stop.stopped():return _error("Source generation cancelled")
				result["probes"]=probes;result["candidates"]=candidates
				return result
			if candidates>=MAX_CANDIDATES:return _error("No suitable 3×3 dry source within bounded candidates; choose another sphere seed")
	return _error("No suitable 3×3 dry source within bounded atlas scan; choose another sphere seed")

static func generated_manifest(result:Dictionary)->Dictionary:
	if not result.get("ok",false) or result.get("sample_count")!=EXPECTED_CELLS or result.get("selection_revision")!=SELECTION_REVISION or not result.get("receipt") is Dictionary or not result.get("payload") is String or not Frame._hash(result.get("digest")):return {}
	var r:Dictionary=result.receipt
	if not valid_seed(r.get("planet_seed")) or native_seed_for(r.planet_seed)!=r.get("native_seed_u64") or r.get("schema")!=1 or r.get("generator_revision")!=1 or r.get("environment_revision")!=1 or r.get("flora_revision")!=0 or r.get("flora_contract")!="" or r.get("radius_cells")!=128 or r.get("sample_day")!=0:return {}
	if not Frame._hash(r.get("atlas_sha256")) or not Frame._hash(r.get("environment_sha256")) or not Frame._integer(r.get("latitude_prad"),-Frame.MAX_LAT_PRAD,Frame.MAX_LAT_PRAD) or not Frame._integer(r.get("longitude_prad"),-Frame.MAX_LON_PRAD,Frame.MAX_LON_PRAD):return {}
	if not r.get("chunks") is Array or r.chunks.size()!=9 or not result.get("allowed") is Dictionary or result.allowed.size()!=9:return {}
	for i in 9:
		var row:Variant=r.chunks[i]
		var x:=i/3-1;var y:=i%3-1
		if not row is Dictionary or row.get("x")!=x or row.get("y")!=y or row.get("classification") not in ["Forest","Plains"] or (x==0 and y==0 and row.classification!="Forest") or not row.get("samples") is Array or row.samples.size()!=1024 or result.allowed.get(Vector2i(x,y))!=true:return {}
		for code in row.samples:
			if not Frame._integer(code,1,4) or dry_class(int(code))!=row.classification:return {}
	if result.payload!=JSON.stringify(r,"",false,true) or result.payload.to_utf8_buffer().size()>MAX_RECEIPT_BYTES or result.payload.sha256_text()!=result.digest:return {}
	return {"schema":1,"mode":SOURCE_MODE,"selection_revision":SELECTION_REVISION,"source_digest":result.digest,"native_seed_u64":r.native_seed_u64,"planet_seed":r.planet_seed,"atlas_sha256":r.atlas_sha256,"environment_sha256":r.environment_sha256,"generator_revision":r.generator_revision,"environment_revision":r.environment_revision,"flora_revision":r.flora_revision,"flora_contract":"","origin_x":0,"origin_y":0,"latitude_prad":r.latitude_prad,"longitude_prad":r.longitude_prad,"radius_cells":128,"sample_day":0,"sample_count":EXPECTED_CELLS}

static func load_manifest_seed(directory:String)->String:
	if directory.is_empty() or not directory.is_absolute_path() or directory.contains("\r") or directory.contains("\n"):return ""
	var f:=FileAccess.open(directory.path_join(META_FILE),FileAccess.READ)
	if f==null or f.get_length()>4096:return ""
	var m:Variant=JSON.parse_string(f.get_as_text())
	if not m is Dictionary or m.get("schema")!=1 or m.get("mode")!=SOURCE_MODE or m.get("selection_revision")!=SELECTION_REVISION or not valid_seed(m.get("planet_seed")) or native_seed_for(m.planet_seed)!=m.get("native_seed_u64") or not Frame._hash(m.get("source_digest")):return ""
	return m.planet_seed

func bind_verified(result:Dictionary,world_key:String,native_digest:String)->bool:
	frame=null;metadata={};allowed={}
	var m:=generated_manifest(result)
	if m.is_empty() or m.source_digest!=native_digest or not result.get("planet") is Planet or not Frame._token(world_key):return false
	var r:Dictionary=result.receipt
	var d:=Frame.describe(result.planet,world_key,r.native_seed_u64,Vector2i.ZERO,float(r.latitude_prad)/Frame.PICORAD,float(r.longitude_prad)/Frame.PICORAD,128)
	var candidate:=Frame.new()
	if not candidate.bind(result.planet,d,world_key,r.native_seed_u64):return false
	for key in ["planet_seed","atlas_sha256","environment_sha256","generator_revision","environment_revision","flora_revision","flora_contract","latitude_prad","longitude_prad","radius_cells"]:
		if d.get(key)!=r.get(key):return false
	frame=candidate;metadata=m;allowed=result.allowed.duplicate()
	return true

func is_bound()->bool:
	return frame!=null and frame.is_bound() and metadata.get("mode")==SOURCE_MODE and metadata.get("selection_revision")==SELECTION_REVISION and Frame._hash(metadata.get("source_digest"))
