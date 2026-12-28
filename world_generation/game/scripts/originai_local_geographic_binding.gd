class_name OriginFallLocalGeographicBinding
extends RefCounted
## Explicit experimental source: one approved actual spherical region, nine
## native chunks. The sampler validates source identity and each discrete
## centre before any native world is installed. No resource/clock owner.
const Planet=preload("res://planet_world.gd")
const Frame=preload("res://game/scripts/originai_local_coordinate_frame.gd")
const APPROVED_PATH="res://data/native_local_geography_receipt_v1.json"
const APPROVED_FILE_SHA="d6324d16a9f7bf9b5f99086781e8f82f49571ef738fa46badb198bcb0dbcee7e"
const SOURCE_DIGEST="512d384e9eacafe5633a82dbec17270d31c2ee7f8e1dfc5462c217b121b27342"
const NATIVE_SEED="20261227"
const PLANET_SEED="42891"
const SAVE_ROOT="user://native_geographic_local_v1"
const WATER=["none","river","freshwater lake","saline lake","ocean"]
const META_FILE="geography_v1.json"
const MAX_RECEIPT_BYTES=256*1024
var frame:Frame
var metadata:Dictionary={}
var allowed:Dictionary={}

static func _error(reason:String)->Dictionary:return {"ok":false,"reason":reason}

static func approved()->Dictionary:
	# A fixed signed-off fixture, not arbitrary user-provided terrain input.
	# Canonical serialization exactly matches native Rust source digest.
	var file:=FileAccess.open(APPROVED_PATH,FileAccess.READ)
	if file==null or file.get_length()>MAX_RECEIPT_BYTES or FileAccess.get_sha256(APPROVED_PATH)!=APPROVED_FILE_SHA:return _error("Approved sampled geography is unavailable or altered")
	var text:=file.get_as_text()
	if text.to_utf8_buffer().size()>MAX_RECEIPT_BYTES:return _error("Oversized approved geography")
	var r:Variant=JSON.parse_string(text)
	if not r is Dictionary or r.get("schema")!=1 or r.get("native_seed_u64")!=NATIVE_SEED or r.get("planet_seed")!=PLANET_SEED or not Frame._hash(r.get("atlas_sha256")) or not Frame._hash(r.get("environment_sha256")) or r.get("generator_revision")!=1 or r.get("environment_revision")!=1 or r.get("flora_revision")!=0 or r.get("flora_contract")!="" or r.get("sample_day")!=0 or r.get("radius_cells")!=128 or not r.get("chunks") is Array or r.chunks.size()!=9:
		return _error("Unsupported approved geography identity")
	if not Frame._integer(r.get("latitude_prad"),-Frame.MAX_LAT_PRAD,Frame.MAX_LAT_PRAD) or not Frame._integer(r.get("longitude_prad"),-Frame.MAX_LON_PRAD,Frame.MAX_LON_PRAD):return _error("Invalid fixed frame anchor")
	var rows:Array=[]
	var mask:Dictionary={}
	for i in 9:
		var c:Variant=r.chunks[i]
		var x:=i/3-1;var y:=i%3-1
		if not c is Dictionary or c.get("x")!=x or c.get("y")!=y or c.get("classification")!="Forest" or not c.get("samples") is Array or c.samples.size()!=1024:return _error("Only the approved full 3×3 Forest receipt is supported")
		var samples:Array[int]=[]
		for cell in c.samples:
			if not Frame._integer(cell,1,3):return _error("Approved dry Forest sample mismatch")
			samples.append(int(cell))
		rows.append({"x":x,"y":y,"samples":samples,"classification":"Forest"})
		mask[Vector2i(x,y)]=true
	# Preserve field order; native hashes canonical serde JSON in this order.
	var canonical={"schema":1,"native_seed_u64":NATIVE_SEED,"planet_seed":PLANET_SEED,"atlas_sha256":r.atlas_sha256,"environment_sha256":r.environment_sha256,"generator_revision":1,"environment_revision":1,"flora_revision":0,"flora_contract":"","latitude_prad":int(r.latitude_prad),"longitude_prad":int(r.longitude_prad),"radius_cells":128,"sample_day":0,"chunks":rows}
	var payload:=JSON.stringify(canonical,"",false,true)
	if payload.sha256_text()!=SOURCE_DIGEST:return _error("Approved receipt does not reproduce native source digest")
	return {"ok":true,"receipt":canonical,"payload":payload,"digest":SOURCE_DIGEST,"allowed":mask}

## Runs on one existing-style generation worker. The real planet is rebuilt
## locally and every sample centre is compared with the approved receipt.
static func validate_actual()->Dictionary:
	var result:=approved()
	if not result.ok:return result
	var r:Dictionary=result.receipt
	var planet:=Planet.new()
	if not planet.new_world(int(r.planet_seed),int(r.flora_revision)):return _error("Actual OriginFall planet generation failed")
	var lat:=float(r.latitude_prad)/Frame.PICORAD;var lon:=float(r.longitude_prad)/Frame.PICORAD
	var descriptor:=Frame.describe(planet,"local-geography-receipt-validation",NATIVE_SEED,Vector2i.ZERO,lat,lon,int(r.radius_cells))
	var check:=Frame.new()
	if descriptor.is_empty() or not check.bind(planet,descriptor,"local-geography-receipt-validation",NATIVE_SEED):return _error("Actual sphere cannot bind approved local frame")
	for key in ["planet_seed","atlas_sha256","environment_sha256","generator_revision","environment_revision","flora_revision","flora_contract","latitude_prad","longitude_prad","radius_cells"]:
		if descriptor.get(key)!=r.get(key):return _error("Actual sphere identity mismatch: "+key)
	var samples:=0
	for row in r.chunks:
		for y in 32:
			for x in 32:
				var point:=check.project(int(row.x)*32+x,int(row.y)*32+y)
				if not point.ok:return _error("Approved sample outside actual frame")
				var s:=planet.sample(point.latitude_radians,point.longitude_radians,0)
				var water:=WATER.find(s.get("water",""))
				var biome:Variant=s.get("biome")
				if water<0 or not Frame._integer(biome,0,14) or water*16+int(biome)!=row.samples[y*32+x]:return _error("Actual spherical centre differs from approved sample")
				samples+=1
	result["planet"]=planet;result["sample_count"]=samples
	return result

func bind_verified(result:Dictionary,world_key:String,native_digest:String)->bool:
	frame=null;metadata={};allowed={}
	if not result.get("ok",false) or result.get("digest")!=SOURCE_DIGEST or native_digest!=SOURCE_DIGEST or result.get("sample_count")!=9216 or not result.get("planet") is Planet or not Frame._token(world_key):return false
	var r:Dictionary=result.receipt
	var d:=Frame.describe(result.planet,world_key,NATIVE_SEED,Vector2i.ZERO,float(r.latitude_prad)/Frame.PICORAD,float(r.longitude_prad)/Frame.PICORAD,128)
	var candidate:=Frame.new()
	if not candidate.bind(result.planet,d,world_key,NATIVE_SEED):return false
	for key in ["planet_seed","atlas_sha256","environment_sha256","generator_revision","environment_revision","flora_revision","flora_contract","latitude_prad","longitude_prad","radius_cells"]:
		if d.get(key)!=r.get(key):return false
	frame=candidate;allowed=result.allowed.duplicate()
	metadata=manifest_for(result)
	return true

static func manifest_for(result:Dictionary)->Dictionary:
	if not result.get("ok",false) or result.get("digest")!=SOURCE_DIGEST:return {}
	var r:Dictionary=result.receipt
	return {"schema":1,"source_digest":SOURCE_DIGEST,"native_seed_u64":NATIVE_SEED,"planet_seed":PLANET_SEED,"atlas_sha256":r.atlas_sha256,"environment_sha256":r.environment_sha256,"generator_revision":1,"environment_revision":1,"flora_revision":0,"flora_contract":"","origin_x":0,"origin_y":0,"latitude_prad":r.latitude_prad,"longitude_prad":r.longitude_prad,"radius_cells":128,"sample_day":0,"sample_count":9216}

static func verify_manifest(directory:String,expected:Dictionary)->bool:
	if expected.is_empty() or not directory.is_absolute_path() or directory.contains("\r") or directory.contains("\n"):return false
	var path:=directory.path_join(META_FILE)
	if not FileAccess.file_exists(path):return false
	var content:=FileAccess.open(path,FileAccess.READ)
	if content==null or content.get_length()>4096:return false
	return content.get_as_text()==JSON.stringify(expected,"",true,true)

func is_bound()->bool:return frame!=null and frame.is_bound() and metadata.get("source_digest")==SOURCE_DIGEST
func project(cell:Vector2i)->Dictionary:
	if not is_bound() or not allowed.has(Vector2i(floori(float(cell.x)/32.0),floori(float(cell.y)/32.0))):return _error("Outside approved mapped region")
	return frame.project(cell.x,cell.y)
func _manifest_text()->String:return JSON.stringify(metadata,"",true,true)

func verify_directory(directory:String)->bool:
	return is_bound() and verify_manifest(directory,metadata)

func ensure_directory(directory:String)->bool:
	# Immutable identity sidecar only; native checkpoint owns all game state.
	# No replacing an existing mismatched source or copying any stock.
	if not is_bound() or not directory.is_absolute_path() or directory.contains("\r") or directory.contains("\n"):return false
	if DirAccess.make_dir_recursive_absolute(directory)!=OK:return false
	var path:=directory.path_join(META_FILE)
	if FileAccess.file_exists(path):return verify_directory(directory)
	# One exclusive scene writer. Native checkpoint replacement remains its
	# own two-generation atomic protocol; this source record never changes.
	var temp:=path+".pending"
	var file:=FileAccess.open(temp,FileAccess.WRITE)
	if file==null:return false
	var expected:=_manifest_text()
	file.store_string(expected);file.flush()
	var write_ok:=file.get_error()==OK
	file.close()
	if not write_ok or FileAccess.get_file_as_string(temp)!=expected:
		DirAccess.remove_absolute(temp);return false
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(temp);return verify_directory(directory)
	if DirAccess.rename_absolute(temp,path)!=OK:return false
	return verify_directory(directory)
