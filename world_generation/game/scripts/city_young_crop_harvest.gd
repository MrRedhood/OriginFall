extends RefCounted
## Edible young roots/leaves only; cereal grain, seeds, fruit, and fibres
## cannot use this method. Paid seed, weather damage, season, named harvest
## labor and calendar deadlines remain identical to ordinary emergency cuts.
const GATE:="agriculture_young_harvest"
const ERA:="Classical"
const NORMAL_PCT:=60
const YOUNG_PCT:=40
const CROPS:=["carrot_seed","turnip_seed","beetroot_seed","radish_seed","lettuce_seed","spinach_seed","parsnip_seed","kale_seed"]
const SCHEMA:=10
const POLICY:="city_crop_young_harvest_v10"
static func supported(owner,catalog)->bool:
	if owner==null or not owner.has_method("tile_placement_enabled") or not owner.tile_placement_enabled() or not catalog.has_resource("carrot_seed") or not catalog.has_resource("carrot"):return false
	var world=owner.get("_world")
	return world!=null and world.has_method("flora_revision") and int(world.flora_revision())>=11
static func minimum(crop:String,techs:Array,era:String,catalog)->int:
	return YOUNG_PCT if crop in CROPS and "research."+GATE in techs and catalog.era_allows(era,ERA) else NORMAL_PCT
static func allows_row(row:Dictionary)->bool:
	return row.get("crop") in CROPS and row.get("early_harvest")==true and typeof(row.get("young_harvest"))==TYPE_BOOL and row.get("young_harvest")==true
static func validate_history(rows:Dictionary,purchased:Dictionary)->bool:
	for row in rows.values():
		if not row.has("young_harvest"):continue
		var paid:Variant=purchased.get(GATE)
		if not allows_row(row) or not (paid is int or paid is float) or not is_finite(float(paid)) or int(paid)!=float(paid) or int(paid)<0 or int(paid)>int(row.harvest_order_day):return false
	return true
