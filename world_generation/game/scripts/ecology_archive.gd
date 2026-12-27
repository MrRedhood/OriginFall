extends RefCounted
## Cold records only, not a second simulator. The ecology owner determines
## admissibility and retains all live/stocked authority. Exact terminal records
## are compressed independently, and empty patch rows are reversible.
const SCHEMA:=1
const MAX_ACTORS:=8192
const MAX_PATCHES:=8192
const MAX_MATERIALIZED_PATCHES:=512
const MAX_RAW_RECORD:=16384
const MAX_PACKED_TOTAL:=8*1024*1024 # base64 ASCII bytes
const MAX_ID_LENGTH:=4096
const MAX_WORK:=256
var actors:Dictionary={}
var patches:Dictionary={}
var packed_bytes:=0
var dead_individuals:=0
var materialized_patches:=0
var actor_cursor:=""
var patch_cursor:=""
var phase:=0

func _integer(x:Variant,lo:int,hi:int)->bool:
	return typeof(x) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(x)) and floorf(float(x))==float(x) and x>=lo and x<=hi

func _valid_id(id:Variant)->bool:
	return id is String and not id.is_empty() and id.length()<=MAX_ID_LENGTH

func pack_actor(id:String,row:Dictionary)->bool:
	if actors.size()>=MAX_ACTORS or actors.has(id) or not _valid_id(id):return false
	var text:=JSON.stringify(_encode_exact(row),"",true,true)
	var raw:=text.to_utf8_buffer()
	if raw.is_empty() or raw.size()>MAX_RAW_RECORD:return false
	var compressed:=raw.compress(FileAccess.COMPRESSION_DEFLATE)
	if compressed.is_empty():return false
	var encoded:=Marshalls.raw_to_base64(compressed)
	if packed_bytes+encoded.length()>MAX_PACKED_TOTAL:return false
	actors[id]={"raw_bytes":raw.size(),"sha256":text.sha256_text(),"payload":encoded}
	packed_bytes+=encoded.length();dead_individuals+=int(row.represented_count)
	return true

## JSON full_precision can still round a binary double by one ULP in Godot's
## parser. Encode non-integer doubles by their exact 8-byte value in our private
## record format. Never round coordinates, bearings or lifecycle physiology.
func _encode_exact(v:Variant)->Variant:
	if v is float:
		var bytes:=PackedByteArray();bytes.resize(8);bytes.encode_double(0,v)
		return {"@f64":bytes.hex_encode()}
	if v is Dictionary:
		var out:Dictionary={}
		for k in v:out[k]=_encode_exact(v[k])
		return out
	if v is Array:
		var out:Array=[]
		for item in v:out.append(_encode_exact(item))
		return out
	return v

func _decode_exact(v:Variant)->Variant:
	if v is Dictionary:
		if v.has("@f64"):
			if v.size()!=1 or not v["@f64"] is String or v["@f64"].length()!=16:return null
			for c in v["@f64"]:
				if not c in "0123456789abcdef":return null
			var bytes:PackedByteArray=v["@f64"].hex_decode()
			if bytes.size()!=8:return null
			var value:=bytes.decode_double(0)
			return value if is_finite(value) else null
		var out:Dictionary={}
		for k in v:
			var decoded:Variant=_decode_exact(v[k])
			if decoded==null and v[k]!=null:return null
			out[k]=decoded
		return out
	if v is Array:
		var out:Array=[]
		for item in v:
			var decoded:Variant=_decode_exact(item)
			if decoded==null and item!=null:return null
			out.append(decoded)
		return out
	return v

func unpack_actor(id:String)->Dictionary:
	if not actors.has(id):return {}
	return _unpack(actors[id])

func _unpack(record:Variant)->Dictionary:
	if not record is Dictionary or record.size()!=3 or not _integer(record.get("raw_bytes"),1,MAX_RAW_RECORD) or not record.get("sha256") is String or record.sha256.length()!=64 or not record.get("payload") is String:return {}
	var encoded:String=record.payload
	# Cap decoded input before allocating. A record's raw output limit is fixed.
	if encoded.is_empty() or encoded.length()>4*(MAX_RAW_RECORD+64) or encoded.length()%4!=0:return {}
	for c in encoded:
		if not c in "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/=":return {}
	var compressed:=Marshalls.base64_to_raw(encoded)
	if compressed.is_empty() or compressed.size()>MAX_RAW_RECORD+64:return {}
	var raw:=compressed.decompress(int(record.raw_bytes),FileAccess.COMPRESSION_DEFLATE)
	if raw.size()!=int(record.raw_bytes):return {}
	var text:=raw.get_string_from_utf8()
	if text.sha256_text()!=record.sha256:return {}
	# Raw record bytes are bounded; reject excessive nesting before parsing.
	var depth:=0;var quoted:=false;var escaped:=false
	for c in raw:
		if quoted:
			if escaped:escaped=false
			elif c==92:escaped=true
			elif c==34:quoted=false
			continue
		if c==34:quoted=true
		elif c==123 or c==91:
			depth+=1
			if depth>32:return {}
		elif c==125 or c==93:
			depth-=1
			if depth<0:return {}
	if depth!=0 or quoted:return {}
	var parsed=JSON.parse_string(text)
	var decoded:Variant=_decode_exact(parsed) if parsed is Dictionary else null
	return decoded if decoded is Dictionary else {}

func can_pack_patch(generated:bool)->bool:
	return patches.size()<MAX_PATCHES and (not generated or materialized_patches<MAX_MATERIALIZED_PATCHES)

func pack_patch(id:String,row:Dictionary)->bool:
	if not can_pack_patch(row.generated) or patches.has(id) or not _valid_id(id):return false
	# Eligibility guarantees all remaining row fields are immutable zero/empty
	# stock; retain exact coordinates, prior materialization and regen clock.
	patches[id]=[int(row.row),int(row.col),bool(row.generated),int(row.last_regen_tick)]
	if row.generated:materialized_patches+=1
	return true

func unpack_patch(id:String)->Dictionary:
	if not patches.has(id):return {}
	var r:Array=patches[id]
	return {"key":id,"row":int(r[0]),"col":int(r[1]),"plankton":0,"plankton_initial":0,"plankton_capacity":0,"plankton_regenerated":0,"plankton_consumed":0,"last_regen_tick":int(r[3]),"generated":bool(r[2]),"plant_ids":[]}

func take_patch(id:String)->Dictionary:
	var row:=unpack_patch(id)
	if not row.is_empty():
		if row.generated:materialized_patches-=1
		patches.erase(id)
	return row

func snapshot()->Dictionary:
	if actors.is_empty() and patches.is_empty() and actor_cursor.is_empty() and patch_cursor.is_empty() and phase==0:return {}
	return {"schema":SCHEMA,"actors":actors.duplicate(true),"patches":patches.duplicate(true),"packed_bytes":packed_bytes,"dead_individuals":dead_individuals,"materialized_patches":materialized_patches,"actor_cursor":actor_cursor,"patch_cursor":patch_cursor,"phase":phase}

func restore(raw:Dictionary,check_actor:Callable,check_patch:Callable)->bool:
	# Called only on a fresh helper from ecology's transaction. All decoded
	# records are checked against authoritative snapshot identity and clocks.
	if raw.is_empty():return true
	if raw.get("schema")!=SCHEMA or not raw.get("actors") is Dictionary or not raw.get("patches") is Dictionary or raw.actors.size()>MAX_ACTORS or raw.patches.size()>MAX_PATCHES:return false
	if not _integer(raw.get("packed_bytes"),0,MAX_PACKED_TOTAL) or not _integer(raw.get("phase"),0,1):return false
	for k in ["actor_cursor","patch_cursor"]:
		if not raw.get(k) is String or raw[k].length()>MAX_ID_LENGTH:return false
	var total:=0;var dead:=0;var materialized:=0
	if not _integer(raw.get("dead_individuals"),0,MAX_ACTORS*12):return false
	for id in raw.patches:
		var row=raw.patches[id]
		if not _valid_id(id) or not row is Array or row.size()!=4 or not _integer(row[0],0,2147483647) or not _integer(row[1],0,2147483647) or not row[2] is bool or not _integer(row[3],0,9007199254740991):return false
		if row[2]:materialized+=1
		if materialized>MAX_MATERIALIZED_PATCHES or not check_patch.call(id,row):return false
	for id in raw.actors:
		if not _valid_id(id):return false
		var record=raw.actors[id]
		if not record is Dictionary or not record.get("payload") is String:return false
		total+=record.payload.length()
		if total>MAX_PACKED_TOTAL:return false
		var row:=_unpack(record)
		if row.is_empty() or not check_actor.call(id,row):return false
		dead+=int(row.represented_count)
	if total!=int(raw.packed_bytes) or dead!=int(raw.dead_individuals) or materialized!=raw.get("materialized_patches",-1):return false
	actors=raw.actors.duplicate(true);patches=raw.patches.duplicate(true);packed_bytes=total;dead_individuals=dead;materialized_patches=materialized
	actor_cursor=raw.actor_cursor;patch_cursor=raw.patch_cursor;phase=int(raw.phase)
	return true
