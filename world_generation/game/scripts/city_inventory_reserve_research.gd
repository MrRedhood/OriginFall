extends RefCounted
## A paid scheduling capability. This policy never changes real stock bills,
## creates inputs or claims future output.
const GATE:="production_dual_reserves"
const TOKEN:="research."+GATE
const ERA:="Copper Age"
const PRIOR:="family_1_industry"
const SCHEMA:=3
static func supported(owner,catalog)->bool:
	if owner==null or not owner.has_method("tile_placement_enabled") or not owner.tile_placement_enabled() or owner.definition("BLD-000040").is_empty():return false
	var recipe:Dictionary=catalog.recipe("brick_from_clay")
	var bill:Dictionary=recipe.get("inputs",{})
	return recipe.get("workstation")=="BLD-000040" and bill.size()==2 and int(bill.get("alluvial_clay",0))==10 and int(bill.get("dry_firewood",0))==2
static func allowed(techs:Array,era:String,catalog)->bool:
	return TOKEN in techs and catalog.era_allows(era,ERA)
static func minimum_purchase_day_valid(rule:Dictionary,purchased:Dictionary)->bool:
	var day:Variant=purchased.get(GATE)
	return (day is int or day is float) and is_finite(float(day)) and floorf(float(day))==float(day) and int(day)>=0 and int(day)<=int(rule.secondary_set_day)
