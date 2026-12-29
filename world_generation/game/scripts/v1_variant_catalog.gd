extends RefCounted
## Verified V1 visual variants reuse an existing authoritative housing archetype.
## This is an append-only construction catalog, not a new economy or save owner.
const PATH := "res://game/data/v1_variant_definitions.json"
const LIMIT := 100
const ROLE_FIELDS := ["complete", "near", "far", "construction", "damaged"]
const PRESENTATION_FIELDS := ["id", "name", "width_m", "depth_m", "site_width_m", "site_depth_m", "asset_path", "pack_file", "mesh_roles", "state_mesh_proxy", "archetype_id", "source"]

static func _valid_id(id: Variant) -> bool:
	return id is String and id.length() == 10 and (id.begins_with("BLD-") or id.begins_with("PBL-")) and id.substr(4).is_valid_int() and id.substr(4) == "%06d" % int(id.substr(4))

static func _valid_hash(value: Variant) -> bool:
	if not value is String or value.length() != 64:
		return false
	for c in value:
		if not c in "0123456789abcdef":
			return false
	return true

static func _positive_dimension(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) >= 1.0 and float(value) <= 2000.0

static func _whole_positive(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floorf(float(value)) and value > 0

static func read() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return {}
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not doc is Dictionary or doc.get("schema") != 1 or not doc.get("records") is Array or doc.records.size() > LIMIT or not doc.get("variant_packs") is Array or doc.variant_packs.size() > LIMIT:
		return {}
	var approvals: Dictionary = {}
	var checked_ids: Dictionary = {}
	for p in doc.variant_packs:
		if not p is Dictionary or not p.get("file") is String or not p.get("repository_path") is String or not p.get("path") is String or not p.get("mesh_names") is Array or not p.get("model_ids") is Array or not _valid_hash(p.get("sha256")) or not _whole_positive(p.get("bytes")):
			return {}
		var file: String = p.file
		if not file.ends_with(".glb") or file != file.get_file() or file.contains("..") or approvals.has(file):
			return {}
		if p.repository_path not in ["assets/runtime/buildings/"+file, "assets/runtime/buildings/priority/"+file] or p.path != "res://game/building_assets/"+file:
			return {}
		if p.model_ids.is_empty() or p.model_ids.size() > LIMIT or p.mesh_names.is_empty() or p.mesh_names.size() > LIMIT*5:
			return {}
		var names: Dictionary = {}
		var model_ids: Dictionary = {}
		for id in p.model_ids:
			if not _valid_id(id) or model_ids.has(id) or checked_ids.has(id):
				return {}
			model_ids[id] = true
			checked_ids[id] = file
		for mesh in p.mesh_names:
			if not mesh is String or names.has(mesh):
				return {}
			var id: String = mesh.left(10)
			if not model_ids.has(id) or mesh.substr(10) not in ["_R0", "_R1", "_R2", "_frame", "_damaged"]:
				return {}
			names[mesh] = true
		approvals[file] = {"pack":p, "names":names, "ids":model_ids}
	var seen: Dictionary = {}
	for d in doc.records:
		if not d is Dictionary or not _valid_id(d.get("id")) or not _valid_id(d.get("archetype_id")) or seen.has(d.id) or not checked_ids.has(d.id) or checked_ids[d.id] != d.get("pack_file") or not d.get("name") is String or d.name.is_empty() or d.get("role") != "shelter" or not d.get("mesh_roles") is Dictionary or d.mesh_roles.size() != 5:
			return {}
		var a: Dictionary = approvals[d.pack_file]
		if d.id == d.archetype_id or d.get("asset_path") != a.pack.repository_path:
			return {}
		for key in ROLE_FIELDS:
			var role: Variant = d.mesh_roles.get(key)
			if not role is String or not a.names.has(d.id+"_"+role):
				return {}
		if d.mesh_roles.near != "R0" or d.mesh_roles.complete != "R1" or d.mesh_roles.far != "R2":
			return {}
		# Require intact tier names even if the site uses an allowed state proxy.
		for tier in ["R0", "R1", "R2"]:
			if not a.names.has(d.id+"_"+tier):
				return {}
		for prop in ["width_m", "depth_m", "site_width_m", "site_depth_m"]:
			if not _positive_dimension(d.get(prop)):
				return {}
		if d.site_width_m < d.width_m or d.site_depth_m < d.depth_m:
			return {}
		seen[d.id] = true
	if seen.size() != checked_ids.size():
		return {}
	return doc

## A visual variant cannot change costs, unlocks, capacity, upkeep, roles,
## workstation tags or site rules. Match the exact archetype except documented
## identity/geometry/presentation fields, and preserve the reserved site footprint (up to 20% wider for measured pivot asymmetry).
static func expand(base: Dictionary) -> Dictionary:
	var doc := read()
	if doc.is_empty() or not base.get("records") is Array or base.records.is_empty():
		return {}
	if doc.records.is_empty():
		return base.duplicate(true)
	var by_id: Dictionary = {}
	for r in base.records:
		if not r is Dictionary or not _valid_id(r.get("id")) or by_id.has(r.id):
			return {}
		by_id[r.id] = r
	for v in doc.records:
		if by_id.has(v.id) or not by_id.has(v.archetype_id):
			return {}
		var canonical: Dictionary = by_id[v.archetype_id]
		if canonical.get("role") != "shelter" or v.site_width_m < canonical.site_width_m or v.site_depth_m < canonical.site_depth_m or v.site_width_m > canonical.site_width_m*1.2 or v.site_depth_m > canonical.site_depth_m*1.2 or v.width_m > canonical.site_width_m or v.depth_m > canonical.site_depth_m:
			return {}
		var baseline := canonical.duplicate(true)
		var candidate: Dictionary = v.duplicate(true)
		# JSON round trips normalize numbers; all fields come from JSON here.
		for prop in PRESENTATION_FIELDS:
			baseline.erase(prop)
			candidate.erase(prop)
		if JSON.stringify(baseline) != JSON.stringify(candidate):
			return {}
	var out := base.duplicate(true)
	var prefixes: Array = out.get("compatible_prefix_counts", [])
	prefixes.append(base.records.size())
	out.compatible_prefix_counts = prefixes
	out.records.append_array(doc.records.duplicate(true))
	return out
