extends RefCounted
## Explicit compact admission chronology. Any later alias or changed common
## catalogue must have an independently reviewed append/migration contract;
## never insert earlier developer-only rows into this V1 tail implicitly.
const Paved=preload("res://game/scripts/city_paved_road_variants.gd")
const PRE_ROADS_DEVELOPER_COUNT:=2373
const Reserve=preload("res://game/scripts/city_manual_reserve_depot.gd")
const Glass=preload("res://game/scripts/city_glass_workshop.gd")
const BASE_COUNT:=2364
const BASE_SHA:="2ed51e1f15e376a312cb6328a7f99b2a2be48b35de5ca7b67ab8819cab67f22d"
const IDS:=[Reserve.ID,Glass.ID]

static func expand(base:Dictionary)->Dictionary:
	if not base.get("records") is Array or base.records.size()!=BASE_COUNT or JSON.stringify(base).sha256_text()!=BASE_SHA:return {}
	var out:=Glass.expand(Reserve.expand(base))
	if not out.get("records") is Array or out.records.size()!=BASE_COUNT+IDS.size() or out.records.slice(BASE_COUNT).map(func(d):return d.id)!=IDS:return {}
	return out

## Alternate exact V1 writer, not a generic subset/foreign fingerprint
## bypass. A developer reader already owns both identical canonical
## definitions; reconstruct the historical V1 catalogue using its own
## unchanged common prefix and this exact two-entry chronology.
static func developer_predecessor_ids(catalog:Dictionary,fingerprint:String)->Dictionary:
	if ProjectSettings.get_setting("application/config/v1_content_tier","legacy")!="legacy" or not catalog.get("records") is Array or catalog.records.size()<BASE_COUNT+4:return {}
	if catalog.records[BASE_COUNT+2]!=Reserve.definition(Reserve.ID) or catalog.records[BASE_COUNT+3]!=Glass.definition(Glass.ID):return {}
	if catalog.records[BASE_COUNT].get("id")!="BLD-930005" or catalog.records[BASE_COUNT+1].get("id")!="BLD-930006":return {}
	var base:=catalog.duplicate(false)
	base.records=catalog.records.slice(0,BASE_COUNT)
	base.compatible_prefix_counts=catalog.get("compatible_prefix_counts",[]).filter(func(n):return int(n)<BASE_COUNT)
	var prior:=expand(base)
	if prior.is_empty():return {}
	if JSON.stringify(prior).sha256_text()!=fingerprint:
		# Exact new compact chronology: its two existing paid aliases,
		# followed by the same two canonical paved road definitions at the
		# reviewed append-only developer suffix. Older V1 fingerprints are
		# still accepted above; arbitrary subsets are not reconstructed.
		if catalog.records.size()<PRE_ROADS_DEVELOPER_COUNT+Paved.IDS.size():return {}
		for i in Paved.IDS.size():
			if catalog.records[PRE_ROADS_DEVELOPER_COUNT+i]!=Paved.definition(Paved.IDS[i]):return {}
		prior=Paved.expand(prior)
		if prior.is_empty() or JSON.stringify(prior).sha256_text()!=fingerprint:return {}
	var allowed:Dictionary={}
	for row in prior.records:allowed[row.id]=true
	return allowed
