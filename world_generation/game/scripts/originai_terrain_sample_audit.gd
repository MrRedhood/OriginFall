class_name OriginFallNativeTerrainAudit
extends RefCounted
## Bounded diagnostic for independently generated worlds. It NEVER certifies
## terrain equivalence, navigation, ownership, or authorization from samples.
const Frame=preload("res://game/scripts/originai_local_coordinate_frame.gd")
const CHUNK_SIDE:=32
const MAX_CHUNKS:=25
const CHUNK_LIMIT:=Frame.NATIVE_LIMIT/CHUNK_SIDE
const COSTS:=[1,2,2,3,0,0,3,2,1] # exact current OriginAI Terrain enum 1..9
const SAMPLE_OFFSETS:=[Vector2i(0,0),Vector2i(31,0),Vector2i(0,31),Vector2i(31,31),Vector2i(15,15)]

static func inspect(planet:Variant,frame:Variant,receipt:Variant,originfall_day:int)->Dictionary:
	if not frame is Frame or not frame.is_bound() or not receipt is Dictionary or not Frame._integer(receipt.get("schema"),1,1) or not Frame._integer(receipt.get("native_day"),0,4294967295) or originfall_day<0 or originfall_day>40000000:
		return {"ok":false,"reason":"invalid terrain receipt or time"}
	var desc:Dictionary=frame.descriptor()
	# Revalidate exact planet identity once, not per sample. Native and game
	# day are explicit separate fields; equality is not assumed.
	var validated:=Frame.new()
	if not Frame._token(receipt.get("world_key")) or not Frame._u64(receipt.get("native_seed_u64")) or not validated.bind(planet,desc,receipt.world_key,receipt.native_seed_u64) or not receipt.get("chunks") is Array or receipt.chunks.is_empty() or receipt.chunks.size()>MAX_CHUNKS:
		return {"ok":false,"reason":"mismatched world or invalid chunk page"}
	var seen:Dictionary={}
	var planned:Array=[]
	for row in receipt.chunks:
		if not row is Dictionary or not Frame._integer(row.get("x"),-CHUNK_LIMIT,CHUNK_LIMIT-1) or not Frame._integer(row.get("y"),-CHUNK_LIMIT,CHUNK_LIMIT-1) or not Frame._integer(row.get("terrain"),1,COSTS.size()) or not Frame._integer(row.get("travel_cost"),0,3) or int(row.travel_cost)!=COSTS[int(row.terrain)-1]:
			return {"ok":false,"reason":"invalid native terrain observation"}
		var c:=Vector2i(int(row.x),int(row.y))
		if seen.has(c):return {"ok":false,"reason":"duplicate native chunk"}
		seen[c]=true
		var points:Array=[]
		for offset in SAMPLE_OFFSETS:
			var p:Dictionary=frame.project(c.x*CHUNK_SIDE+offset.x,c.y*CHUNK_SIDE+offset.y)
			if not p.ok:return {"ok":false,"reason":"chunk sample outside frame"}
			points.append(p)
		planned.append({"chunk":c,"terrain":int(row.terrain),"travel_cost":int(row.travel_cost),"points":points})
	var rows:Array=[]
	var mismatches:=0
	var mixed:=0
	for row in planned:
		var wet:=0
		var samples:Array=[]
		for point in row.points:
			var terrain:Dictionary=planet.sample(point.latitude_radians,point.longitude_radians,originfall_day)
			if not terrain.get("water") is String or not Frame._integer(terrain.get("biome"),0,14):
				return {"ok":false,"reason":"unavailable OriginFall sample"}
			var is_water:bool=terrain.water!="none"
			if is_water:wet+=1
			samples.append({"native_cell":point.native_cell,"water":terrain.water,"biome":int(terrain.biome)})
		# Compare only wet/dry observations. A dry surface may have cliffs,
		# snow, road constraints or other hazards. Never call it passable.
		var expected_wet:int=SAMPLE_OFFSETS.size() if row.travel_cost==0 else 0
		var mismatch:bool=wet!=expected_wet
		if mismatch:mismatches+=1
		if wet>0 and wet<SAMPLE_OFFSETS.size():mixed+=1
		rows.append({"chunk":row.chunk,"native_terrain":row.terrain,"native_travel_cost":row.travel_cost,"originfall_wet_samples":wet,"wet_dry_mismatch":mismatch,"samples":samples})
	return {"ok":true,"native_day":int(receipt.native_day),"originfall_day":originfall_day,"frame_sha256":frame.fingerprint(),"chunks":rows,"sample_count":rows.size()*SAMPLE_OFFSETS.size(),"mismatched_chunks":mismatches,"mixed_originfall_samples":mixed,"terrain_equivalence_verified":false,"movement_authorized":false}
