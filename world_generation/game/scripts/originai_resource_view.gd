extends RefCounted
## Copy-only projection of the exact OriginAIWorldV20 raw/goods arrays.
## This is NOT a migration, inventory owner, quote, or transaction.
## Catalog links describe possible concepts for browsing only, never unit aliases.
const ABI_VERSION := 20
const MAX_U32 := 4294967295
const MAX_U64_TEXT := "18446744073709551615"
const SLOTS := [["raw",0,"food","Food",["wild_apple"]],["raw",1,"water","Water",["river_freshwater","lake_freshwater","spring_water","rainwater"]],["raw",2,"wood","Wood",["oak_log","pine_log"]],["raw",3,"stone","Stone",["flint","limestone"]],["raw",4,"fiber","Fiber",["flax_fiber","nettle_fiber"]],["raw",5,"medicine","Medicinal materials",["calendula_flower","echinacea_root"]],["good",0,"hand_tool","Hand tool",[]],["good",1,"split_timber","Split timber",["oak_plank","pine_plank"]],["good",2,"wood_offcut","Wood offcut",[]],["good",3,"dressed_stone","Dressed stone",["cut_limestone_block"]],["good",4,"stone_rubble","Stone rubble",["cave_limestone_rubble"]],["good",5,"cordage","Cordage",["hemp_rope"]],["good",6,"fiber_residue","Fiber residue",["sisal_waste"]],["good",7,"tool_scrap","Tool scrap",[]],["good",8,"fuel","Fuel",["dry_firewood"]],["good",9,"aggregate","Aggregate",["andesite_crushed_aggregate","gabbro_crushed_aggregate"]],["good",10,"organic_waste","Organic waste",[]],["good",11,"compost","Compost",["water_hyacinth_compost","duckweed_lemna_compost"]],["good",12,"crop_seed","Crop seed",["flax_seed"]],["good",13,"potable_water","Potable water",["potable_water"]],["good",14,"ash","Ash",[]]]
static func _owner_id_valid(value: Variant) -> bool:
	if not value is String or value.is_empty() or value.length() > 20 or value.begins_with("0"):
		return false
	for i in value.length():
		var code: int = value.unicode_at(i)
		if code < 48 or code > 57:
			return false
	return value.length() < 20 or value <= MAX_U64_TEXT

static func _amounts_valid(values: Variant, size: int) -> bool:
	if not (values is Array or values is PackedInt64Array) or values.size() != size:
		return false
	for value in values:
		if not value is int or value < 0 or value > MAX_U32:
			return false
	return true

## Inputs must come from the SAME idle native world, owner and completed day.
## Use v20_entity.inventory / v20_settlement.stock for raw, and
## v20_personal_goods / v20_goods amounts for goods. The caller must guarantee
## source/session coherence; this projection cannot verify foreign handles.
## Never feed district workforce stores or local OriginFall resource quantities.
static func project(owner_kind: String, owner_id: String, completed_day: int, raw: Variant, goods: Variant, catalog: Object = null) -> Dictionary:
	if owner_kind not in ["entity", "settlement"] or not _owner_id_valid(owner_id) or completed_day < 0 or completed_day > MAX_U32:
		return {"ok": false}
	if not _amounts_valid(raw, 6) or not _amounts_valid(goods, 15):
		return {"ok": false}
	if catalog != null and (not is_instance_valid(catalog) or not catalog.has_method("has_resource")):
		return {"ok": false}
	var rows: Array[Dictionary] = []
	for slot in SLOTS:
		var bank: String = slot[0]
		var index: int = slot[1]
		var links: Array[String] = []
		var missing: Array[String] = []
		if catalog != null:
			for candidate in slot[4]:
				if catalog.has_resource(candidate):
					links.append(candidate)
				else:
					missing.append(candidate)
		rows.append({
			"native_key": "originai.v20.%s.%s" % [bank, slot[2]],
			"bank": bank,
			"index": index,
			"label": slot[3],
			"native_amount": raw[index] if bank == "raw" else goods[index],
			"native_mass_per_unit": 3 if bank == "good" and index in [0, 7] else 1,
			"related_catalog_ids": links,
			"missing_catalog_ids": missing,
			"conversion_status": "unverified_no_conversion"
		})
	return {"ok": true, "abi": ABI_VERSION, "scope": owner_kind,
		"owner_id": owner_id, "completed_day": completed_day,
		"quantity_unit": "originai_native_count",
		"catalog_checked": catalog != null, "authoritative": false,
		"transactions_supported": false, "rows": rows}

