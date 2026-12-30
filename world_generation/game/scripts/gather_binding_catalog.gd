extends RefCounted
## Immutable per-world gather binding view. Historical worlds must keep
## exact previous on-disk digest and lanes. Rev6 appends a separately pinned
## overlay; no legacy save digest or existing lane is rewritten.
const BASE_PATH:="res://data/gather_bindings.json"
const BASE_SHA256:="24faed53819e091a8e455b16e58a0967b9ae79fc80723e360064a392054b8191"
const REV6_PATH:="res://data/gather_bindings_rev6.json"
const REV6_SHA256:="f52442abb12c6ae5ebae5b4ccae7adc22c2210b2634034c54ad5c05310ba2c89"
const REV6_BINDING_DIGEST:="0833e639f8433f16aa9745c050a1ad72c39acbe5636159b3fa5ad89222066561"
const REV7_PATH:="res://data/gather_bindings_rev7.json"
const REV7_SHA256:="bbcab657440457854dadbce02edb88118bfc2ef76c3d22f00ae50633e67ee722"
const REV7_BINDING_DIGEST:="84bbdbb732b83e4c0406e4c3948a10e8060cbedfb1efeb8ab2c3e8fde06e9550"
const REV8_PATH:="res://data/gather_bindings_rev8.json"
const REV8_SHA256:="dcd2a1b3ed52dd77a0dc34b06a82f469185eac75a433c2f7e7dae2bfadf6a772"
const SCHEMA:=1
const REV8_BINDING_DIGEST:="de4a70c9699149fd8fab6e76aa5b12e7980c8c676359f897afe5299d55603a34"
const REV9_PATH:="res://data/gather_bindings_rev9.json"
const REV9_SHA256:="ccb15b93b2d7f3cf3f99315b241255bad9bc7e8d4f902b90b7a3d3ca2a38c178"
const LATEST_REVISION:=13 # newer plant clippings and field propagules use separate exact owners

static func for_revision(revision:int)->Dictionary:
	if revision<0 or revision>LATEST_REVISION:return {}
	var base=JSON.parse_string(FileAccess.get_file_as_string(BASE_PATH))
	if not base is Dictionary or base.get("schema")!=SCHEMA or not base.get("profiles") is Dictionary:return {}
	var digest:=FileAccess.get_sha256(BASE_PATH)
	if revision<6:return {"profiles":base.profiles,"digest":digest}
	# Fail closed rather than silently substituting an old mapping in new
	# worlds. Exact predecessor bytes and new additive mapping are pinned.
	if digest!=BASE_SHA256 or FileAccess.get_sha256(REV6_PATH)!=REV6_SHA256:return {}
	var overlay=JSON.parse_string(FileAccess.get_file_as_string(REV6_PATH))
	if not overlay is Dictionary or overlay.get("schema")!=SCHEMA or overlay.get("minimum_flora_revision")!=6 or overlay.get("base_sha256")!=digest or not overlay.get("profiles") is Dictionary or overlay.profiles.is_empty():return {}
	var profiles:Dictionary=base.profiles.duplicate(true)
	for asset in overlay.profiles:
		if not asset is String or profiles.has(asset):return {}
		var row=overlay.profiles[asset]
		if not row is Dictionary or not row.get("lanes") is Dictionary or row.lanes.size()!=1 or not row.lanes.get("edible") is String or not row.get("evidence") is Dictionary or not row.evidence.get("edible") is String:return {}
		profiles[asset]=row
	var rev6_digest:=(digest+":"+REV6_SHA256).sha256_text()
	if revision==6:return {"profiles":profiles,"digest":rev6_digest}
	if rev6_digest!=REV6_BINDING_DIGEST or FileAccess.get_sha256(REV7_PATH)!=REV7_SHA256:return {}
	var next=JSON.parse_string(FileAccess.get_file_as_string(REV7_PATH))
	if not next is Dictionary or next.get("schema")!=SCHEMA or next.get("minimum_flora_revision")!=7 or next.get("parent_binding_digest")!=rev6_digest or not next.get("profiles") is Dictionary or next.profiles.is_empty():return {}
	for asset in next.profiles:
		if not asset is String or profiles.has(asset):return {}
		var row=next.profiles[asset]
		if not row is Dictionary or not row.get("lanes") is Dictionary or row.lanes.size()!=1 or not row.lanes.get("edible") is String or not row.get("evidence") is Dictionary or not row.evidence.get("edible") is String:return {}
		profiles[asset]=row
	var rev7_digest:=(rev6_digest+":"+REV7_SHA256).sha256_text()
	if revision==7:return {"profiles":profiles,"digest":rev7_digest}
	if rev7_digest!=REV7_BINDING_DIGEST or FileAccess.get_sha256(REV8_PATH)!=REV8_SHA256:return {}
	var seeds=JSON.parse_string(FileAccess.get_file_as_string(REV8_PATH))
	if not seeds is Dictionary or seeds.get("schema")!=SCHEMA or seeds.get("minimum_flora_revision")!=8 or seeds.get("parent_binding_digest")!=rev7_digest or not seeds.get("lane_additions") is Dictionary or seeds.lane_additions.is_empty():return {}
	for asset in seeds.lane_additions:
		if not asset is String or not profiles.has(asset) or profiles[asset].lanes.has("seed"):return {}
		var addition=seeds.lane_additions[asset]
		if not addition is Dictionary or not addition.get("lanes") is Dictionary or addition.lanes.size()!=1 or not addition.lanes.get("seed") is String or not addition.get("evidence") is Dictionary or not addition.evidence.get("seed") is String:return {}
		var prior:Dictionary=profiles[asset].duplicate(true)
		prior.lanes["seed"]=addition.lanes.seed;prior.evidence["seed"]=addition.evidence.seed
		profiles[asset]=prior
	var rev8_digest:=(rev7_digest+":"+REV8_SHA256).sha256_text()
	if revision==8:return {"profiles":profiles,"digest":rev8_digest}
	if rev8_digest!=REV8_BINDING_DIGEST or FileAccess.get_sha256(REV9_PATH)!=REV9_SHA256:return {}
	var expansion=JSON.parse_string(FileAccess.get_file_as_string(REV9_PATH))
	if not expansion is Dictionary or expansion.get("schema")!=SCHEMA or expansion.get("minimum_flora_revision")!=9 or expansion.get("parent_binding_digest")!=rev8_digest or not expansion.get("profiles") is Dictionary or expansion.profiles.is_empty():return {}
	for asset in expansion.profiles:
		if not asset is String or profiles.has(asset):return {}
		var row=expansion.profiles[asset]
		if not row is Dictionary or not row.get("lanes") is Dictionary or row.lanes.size()!=1 or not row.get("evidence") is Dictionary:return {}
		var lane:String=str(row.lanes.keys()[0])
		if lane not in ["edible","wood"] or not row.lanes.get(lane) is String or not row.evidence.get(lane) is String:return {}
		profiles[asset]=row
	return {"profiles":profiles,"digest":(rev8_digest+":"+REV9_SHA256).sha256_text()}
