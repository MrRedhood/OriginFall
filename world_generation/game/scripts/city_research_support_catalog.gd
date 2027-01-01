extends RefCounted
## Exact historical science-campus exteriors provide a finite named
## research-facilitation shift, never an independent point generator.
## Existing paid shells, materials, art and construction fingerprints are
## unchanged. Subject names are the visual theme; no experiment output,
## specialist skill, assay, product or automatic resource grant is implied.
const Shell=preload("res://game/scripts/city_exterior_plans.gd")
const TIER="research_support"
const ADVANCED_GATE="education_advanced_research"
const ROWS:={
	"BLD-000901":3,"BLD-000902":3,"BLD-000903":3,"BLD-000904":3,
	"BLD-000911":3,"BLD-000912":3,"BLD-000913":3,"BLD-000914":3,
	"BLD-000931":3,"BLD-000932":3,"BLD-000933":3,"BLD-000934":3,
	"BLD-000941":3,"BLD-000942":3,"BLD-000943":3,"BLD-000944":3,
	"BLD-000905":10,"BLD-000906":10,"BLD-000907":10,"BLD-000908":10,
	"BLD-000915":10,"BLD-000916":10,"BLD-000917":10,"BLD-000918":10,
	"BLD-000935":10,"BLD-000936":10,"BLD-000937":10,"BLD-000938":10,
	"BLD-000945":10,"BLD-000946":10,"BLD-000947":10,"BLD-000948":10,
	# Knowledge archives support general education research documentation;
	# their subject label does not unlock a recipe or industry.
	"BLD-000891":3,"BLD-000892":3,"BLD-000893":3,"BLD-000894":3,"BLD-000895":3,
	"BLD-000896":10,"BLD-000897":10,"BLD-000898":10,"BLD-000899":10,
	# Modern independent research support tier. Still no actual computing
	# trainer, climate control, autonomous AI, or specialty research product.
	"BLD-000900":20,"BLD-000909":20,"BLD-000919":20,"BLD-000939":20,"BLD-000949":20,
	"BLD-003796":20,"BLD-006831":20,
}
static func has(id:String)->bool:return ROWS.has(id)
static func bonus(id:String)->int:return int(ROWS.get(id,0))
static func gate(id:String)->String:return ADVANCED_GATE if bonus(id)>=20 else ("education_university" if bonus(id)>=10 else ("education_advanced" if has(id) else ""))
static func minimum_grade(id:String)->int:return 2 if bonus(id)>=20 else 1
static func matches(d:Dictionary,owner)->bool:
	return has(str(d.get("id",""))) and Shell.matches(d) and owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled()
static func entitled(owner,site:Dictionary)->bool:
	var id:=str(site.get("definition_id",""))
	return owner!=null and has(id) and matches(owner.definition(id),owner) and owner.research_family(id)==gate(id) and "research."+gate(id) in site.get("accepted_techs",[])
static func description(id:String)->String:
	return "Subject-themed research facilitation only. A willing named adult with completed %s education must work here; strongest eligible staffed research facility contributes up to %d%% to existing active education research-point clocks. No new clock, no stack, no specialist experimental output or free materials."%["high school" if minimum_grade(id)==2 else "elementary",bonus(id)]
