extends RefCounted
## A compiled reference collection, not a content loader or gameplay authority.
## Only the build-staged, hash-bound file can add browsing groups. Neither
## user:// files nor arbitrary paths, scripts, packs or native modules are read.
const INDEX:="res://game/data/optional_content_index.json"
const BASE_INDEX:="res://game/data/asset_profiles/search_index.json"
const DIGEST_SETTING:="application/config/optional_content_sha256"
const MAX_BYTES:=128*1024
const MAX_GROUPS:=16
const MAX_MEMBERS:=1024
const MAX_PER_GROUP:=256
const NativeContract=preload("res://game/scripts/originai_resource_view.gd")

static func _matches(value:Variant,pattern:String)->bool:
	if not value is String:return false
	var rx:=RegEx.new()
	if rx.compile(pattern)!=OK:return false
	return rx.search(value)!=null

static func _digest(value:Variant)->bool:return _matches(value,"^[a-f0-9]{64}$")
static func _pack_id(value:Variant)->bool:return _matches(value,"^[a-z][a-z0-9_-]{0,31}(\\.[a-z][a-z0-9_-]{0,31}){1,2}$")
static func _version(value:Variant)->bool:return _matches(value,"^(0|[1-9][0-9]{0,4})\\.(0|[1-9][0-9]{0,4})\\.(0|[1-9][0-9]{0,4})$")
static func _keys(value:Dictionary,expected:Array)->bool:
	return value.size()==expected.size() and expected.all(func(key):return value.has(key))

static func _plain(value:Variant,max_chars:int)->bool:
	if not value is String or value.is_empty() or value.length()>max_chars or value.strip_edges()!=value:return false
	for i in value.length():
		var ch:int=value.unicode_at(i)
		if ch<32 or (ch>=127 and ch<=159) or ch in [0x2028,0x2029,0x202a,0x202b,0x202c,0x202d,0x202e,0x2066,0x2067,0x2068,0x2069]:return false
	return true

## Fail closed; a missing, disabled or invalid index adds no browsing groups.
## The core catalog remains independently available and unchanged.
static func load_checked(known:Dictionary)->Dictionary:
	var expected:Variant=ProjectSettings.get_setting(DIGEST_SETTING,"")
	if expected=="":return {"ok":true,"enabled":false,"groups":[]}
	if not _digest(expected):return {"ok":false,"groups":[],"reason":"Malformed compiled pack digest"}
	var f:=FileAccess.open(INDEX,FileAccess.READ)
	if f==null or f.get_length()<=0 or f.get_length()>MAX_BYTES:return {"ok":false,"groups":[],"reason":"Optional index unavailable or over budget"}
	var raw:=f.get_buffer(f.get_length())
	var hash:=HashingContext.new()
	hash.start(HashingContext.HASH_SHA256);hash.update(raw)
	if hash.finish().hex_encode()!=expected:return {"ok":false,"groups":[],"reason":"Optional index digest mismatch"}
	var doc:Variant=JSON.parse_string(raw.get_string_from_utf8())
	var base_sha:=FileAccess.get_sha256(BASE_INDEX)
	var tier:=str(ProjectSettings.get_setting("application/config/v1_content_tier","legacy"))
	return validate(doc,known,base_sha,tier)

static func validate(doc:Variant,known:Dictionary,base_sha:String,tier:String)->Dictionary:
	var failure:={"ok":false,"groups":[],"reason":"Invalid optional reference index"}
	if not doc is Dictionary or not _keys(doc,["schema","source_commit","content_tier","catalog_sha256","groups"]):return failure
	if doc.schema!=1 or not _matches(doc.source_commit,"^[a-f0-9]{40}$") or not _digest(doc.catalog_sha256) or doc.catalog_sha256!=base_sha or doc.content_tier!=tier:return failure
	if tier not in ["legacy","v1"] or not doc.groups is Array or doc.groups.is_empty() or doc.groups.size()>MAX_GROUPS:return failure
	var seen:Dictionary={}
	var result:Array=[]
	var total:=0
	for row in doc.groups:
		if not row is Dictionary or not row.get("kind") is String or row.kind not in ["biome","era","mod","originai"]:return failure
		var keys:Array=["id","version","kind","scope","title","description","asset_ids","dependencies","manifest_sha256"]
		if row.kind=="originai":keys.append("originai_abi")
		if not _keys(row,keys) or not _pack_id(row.id) or seen.has(row.id) or not _version(row.version) or row.scope!="reference_only" or not _digest(row.manifest_sha256):return failure
		if not _plain(row.title,60) or not _plain(row.description,240):return failure
		if row.kind=="originai" and row.originai_abi!=NativeContract.ABI_VERSION:return failure
		if not row.dependencies is Array or row.dependencies.size()>=MAX_GROUPS:return failure
		var deps:Dictionary={}
		for dep in row.dependencies:
			if not dep is Dictionary or not _keys(dep,["id","version"]) or not _pack_id(dep.id) or deps.has(dep.id) or not seen.has(dep.id) or seen[dep.id]!=dep.version:return failure
			deps[dep.id]=true
		if not row.asset_ids is Array or row.asset_ids.is_empty() or row.asset_ids.size()>MAX_PER_GROUP:return failure
		var members:Dictionary={}
		for id in row.asset_ids:
			if not id is String or not known.has(id) or members.has(id):return failure
			members[id]=true
		total+=members.size()
		if total>MAX_MEMBERS:return failure
		seen[row.id]=row.version
		result.append({"id":row.id,"title":row.title,"kind":row.kind,"description":row.description,"members":members})
	return {"ok":true,"enabled":true,"groups":result}
