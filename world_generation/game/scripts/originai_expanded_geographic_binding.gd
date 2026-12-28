extends "res://game/scripts/originai_local_geographic_binding.gd"
## One conservative extension of an already verified actual source.
## No native state is created here. Every new chart sample is actual sphere data.
const ExpandedGenerated=preload("res://game/scripts/originai_generated_geographic_binding.gd")
const FIXED_SAVE_ROOT="user://native_geographic_local_v2"
const SEEDED_SAVE_ROOT="user://native_geographic_seeded_v2"
const SAMPLE_COUNT=25600

static func directory_for(seed:String,generated:bool)->String:
	if generated:
		return ProjectSettings.globalize_path(SEEDED_SAVE_ROOT.path_join("seed_"+seed)) if ExpandedGenerated.valid_seed(seed) else ""
	return ProjectSettings.globalize_path(FIXED_SAVE_ROOT)

static func _class(code:int)->String:
	var water:=code/16;var biome:=code%16
	if water==1:return "Rivers"
	if water==2 and biome==14:return "Lakes"
	if water!=0:return "Unmapped"
	match biome:
		1,2,3:return "Forest"
		4:return "Plains"
		6:return "Desert"
		9:return "Mountains"
		11:return "Wetlands"
		12:return "Coast"
	return "Unmapped"

static func expand(check:Callable,expected_prior:String,stop:ExpandedGenerated.Cancellation)->Dictionary:
	var old:Dictionary=check.call()
	if stop.stopped():return _error("Expansion cancelled")
	if not old.get("ok",false) or not old.get("planet") is Planet or old.get("sample_count")!=9216:return _error("Original actual source unavailable")
	if not Frame._hash(old.get("digest")) or (not expected_prior.is_empty() and old.digest!=expected_prior):return _error("Original source digest differs from active source")
	var r:Dictionary=old.receipt
	var planet:Planet=old.planet
	var desc:=Frame.describe(planet,"local-source-extension-v2",str(r.native_seed_u64),Vector2i.ZERO,float(r.latitude_prad)/Frame.PICORAD,float(r.longitude_prad)/Frame.PICORAD,192)
	var chart:=Frame.new()
	if desc.is_empty() or not chart.bind(planet,desc,"local-source-extension-v2",str(r.native_seed_u64)):return _error("Wider actual coordinate frame invalid")
	for key in ["planet_seed","atlas_sha256","environment_sha256","generator_revision","environment_revision","flora_revision","flora_contract","latitude_prad","longitude_prad"]:
		if desc.get(key)!=r.get(key):return _error("Actual source identity changed: "+key)
	var rows:Array=[];var mask:Dictionary={}
	var dry_neighbor:=false;var blocked:=0
	for x in range(-2,3):
		for y in range(-2,3):
			if stop.stopped():return _error("Expansion cancelled")
			var c:=Vector2i(x,y)
			if absi(x)<=1 and absi(y)<=1:
				var central:Dictionary=r.chunks[(x+1)*3+y+1]
				if central.x!=x or central.y!=y or central.classification not in ["Forest","Plains"]:return _error("Original nine dry receipts unavailable")
				rows.append(central.duplicate(true));mask[c]=true;continue
			var samples:Array[int]=[];var cls:=""
			for sy in 32:
				if stop.stopped():return _error("Expansion cancelled")
				for sx in 32:
					var p:=chart.project(x*32+sx,y*32+sy)
					if not p.ok:return _error("Wider sampled centre outside actual frame")
					var sample:=planet.sample(p.latitude_radians,p.longitude_radians,0)
					var water:=WATER.find(sample.get("water"));var biome:Variant=sample.get("biome")
					if water<0 or not Frame._integer(biome,0,14):return _error("Actual outer sample missing")
					var code:=water*16+int(biome);var category:=_class(code)
					if cls.is_empty():cls=category
					elif cls!=category:cls="Unmapped"
					samples.append(code)
			rows.append({"x":x,"y":y,"samples":samples,"classification":cls})
			if cls=="Unmapped":blocked+=1
			else:mask[c]=true
			if ((absi(x)==2 and absi(y)<=1) or (absi(y)==2 and absi(x)<=1)) and cls in ["Forest","Plains","Desert","Mountains","Wetlands","Coast"]:dry_neighbor=true
	if not dry_neighbor:return _error("Actual outer ring has no additional adjoining traversable land")
	# Duplicate retains canonical field order; parent lineage is appended last.
	var receipt:=r.duplicate(true);receipt.schema=2;receipt.radius_cells=192;receipt.chunks=rows;receipt.parent_sha256=old.digest
	var payload:=JSON.stringify(receipt,"",false,true)
	if payload.to_utf8_buffer().size()>MAX_RECEIPT_BYTES:return _error("Expansion receipt too large")
	return {"ok":true,"receipt":receipt,"payload":payload,"digest":payload.sha256_text(),"allowed":mask,"sample_count":SAMPLE_COUNT,"planet":planet,"generated":old.has("selection_revision"),"selection_revision":int(old.get("selection_revision",0)),"blocked":blocked}

static func expanded_manifest(result:Dictionary)->Dictionary:
	if not result.get("ok",false) or result.get("sample_count")!=SAMPLE_COUNT or not Frame._hash(result.get("digest")):return {}
	var r:Dictionary=result.receipt
	if r.get("schema")!=2 or not Frame._hash(r.get("parent_sha256")) or r.get("radius_cells")!=192:return {}
	return {"schema":2,"mode":"seeded_local_expansion" if result.get("generated",false) else "fixed_local_expansion","selection_revision":int(result.get("selection_revision",0)),"source_digest":result.digest,"parent_sha256":r.parent_sha256,"native_seed_u64":r.native_seed_u64,"planet_seed":r.planet_seed,"atlas_sha256":r.atlas_sha256,"environment_sha256":r.environment_sha256,"generator_revision":r.generator_revision,"environment_revision":r.environment_revision,"flora_revision":r.flora_revision,"flora_contract":r.flora_contract,"origin_x":0,"origin_y":0,"latitude_prad":r.latitude_prad,"longitude_prad":r.longitude_prad,"radius_cells":192,"sample_day":0,"sample_count":SAMPLE_COUNT}

func bind_verified(result:Dictionary,world_key:String,native_digest:String)->bool:
	frame=null;metadata={};allowed={}
	var m:=expanded_manifest(result)
	if m.is_empty() or native_digest!=result.digest or not Frame._token(world_key) or not result.get("planet") is Planet or result.payload.sha256_text()!=result.digest:return false
	var r:Dictionary=result.receipt
	var d:=Frame.describe(result.planet,world_key,str(r.native_seed_u64),Vector2i.ZERO,float(r.latitude_prad)/Frame.PICORAD,float(r.longitude_prad)/Frame.PICORAD,192)
	var candidate:=Frame.new()
	if not candidate.bind(result.planet,d,world_key,str(r.native_seed_u64)):return false
	for key in ["planet_seed","atlas_sha256","environment_sha256","generator_revision","environment_revision","flora_revision","flora_contract","latitude_prad","longitude_prad","radius_cells"]:
		if d.get(key)!=r.get(key):return false
	frame=candidate;allowed=result.allowed.duplicate();metadata=m
	return true

func is_bound()->bool:
	return frame!=null and frame.is_bound() and metadata.get("schema")==2 and Frame._hash(metadata.get("source_digest")) and Frame._hash(metadata.get("parent_sha256"))
