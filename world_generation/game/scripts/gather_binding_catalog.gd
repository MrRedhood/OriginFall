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
const SCHEMA:=1
const LATEST_REVISION:=7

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
	return {"profiles":profiles,"digest":(rev6_digest+":"+REV7_SHA256).sha256_text()}
