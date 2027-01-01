extends RefCounted
## Exact historical science-campus exteriors provide a finite named
## research-facilitation shift, never an independent point generator.
## Existing paid shells, materials, art and construction fingerprints are
## unchanged. Subject names are the visual theme; no experiment output,
## specialist skill, assay, product or automatic resource grant is implied.
const Shell=preload("res://game/scripts/city_exterior_plans.gd")
const TIER="research_support"
const ADVANCED_GATE="education_advanced_research"
const SPACE_GATE="education_space_theory"
const FIELD_BIOMES:={"BLD-006356":[1],"BLD-006116":[6],"BLD-006296":[7,8],"BLD-006396":[10]}
const SKY_SITES:=["PBL-000052","BLD-003896"]
const SPACE_SITES:=["BLD-000910","BLD-000920","BLD-000930","BLD-000940","BLD-000950","BLD-003096"]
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
	# Exact field observers use the live terrain/climate owner below.
	"BLD-006356":20,"BLD-006116":20,"BLD-006296":20,"BLD-006396":20,
	"PBL-000052":20,"BLD-003896":20,
	# Terrestrial theoretical study sites, never orbital habitat or launch
	# infrastructure. Real space modules remain reference-only.
	"BLD-000910":20,"BLD-000920":20,"BLD-000930":20,"BLD-000940":20,
	"BLD-000950":20,"BLD-003096":20,
}
static func has(id:String)->bool:return ROWS.has(id)
static func bonus(id:String)->int:return int(ROWS.get(id,0))
static func gate(id:String)->String:return SPACE_GATE if id in SPACE_SITES else (ADVANCED_GATE if bonus(id)>=20 else ("education_university" if bonus(id)>=10 else ("education_advanced" if has(id) else "")))
static func minimum_grade(id:String)->int:return 2 if bonus(id)>=20 else 1
static func matches(d:Dictionary,owner)->bool:
	return has(str(d.get("id",""))) and Shell.matches(d) and owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled()
static func entitled(owner,site:Dictionary)->bool:
	var id:=str(site.get("definition_id",""))
	return owner!=null and has(id) and matches(owner.definition(id),owner) and owner.research_family(id)==gate(id) and "research."+gate(id) in site.get("accepted_techs",[])
static func site_requirement(id:String)->String:
	return str({"BLD-006356":"rainforest","BLD-006116":"desert","BLD-006296":"tundra or polar ice","BLD-006396":"volcanic land"}.get(id,""))
static func site_error(id:String,sample:Dictionary)->String:
	if not FIELD_BIOMES.has(id):return ""
	return "" if sample.get("water","outside world")=="none" and int(sample.get("biome",-1)) in FIELD_BIOMES[id] else "Research station requires dry "+site_requirement(id)+" biome"
static func observation_eligible(owner,site:Dictionary,day:int)->bool:
	var id:=str(site.get("definition_id",""))
	if not FIELD_BIOMES.has(id) and id not in SKY_SITES:return true
	if owner==null or not owner.has_method("research_site_sample"):return false
	var sample:Dictionary=owner.research_site_sample(str(site.get("id","")),day)
	if sample.is_empty() or sample.get("water")!="none" or not site_error(id,sample).is_empty():return false
	var climate:Dictionary=sample.get("climate",{})
	if not climate.has("storm") or not climate.storm is bool or climate.storm:return false
	if id in SKY_SITES:
		# Deliberately use known weather fields only. No invented clear
		# sky, telescope signal, orbit or impact warning data.
		var rain:Variant=climate.get("precipitation_mm_day")
		var light:Variant=climate.get("daylight_hours")
		return (rain is int or rain is float) and is_finite(float(rain)) and float(rain)>=0 and float(rain)<=1.0 and (light is int or light is float) and is_finite(float(light)) and float(light)>=0 and float(light)<=20.0
	return true
static func description(id:String)->String:
	var text:="Subject-themed research facilitation only. A willing named adult with completed %s education must work here; strongest eligible staffed research facility contributes up to %d%% to existing active education research-point clocks. No new clock, no stack, no specialist experimental output or free materials."%["high school" if minimum_grade(id)==2 else "elementary",bonus(id)]
	if FIELD_BIOMES.has(id):text+=" Actual "+site_requirement(id)+" field station; dry matching biome and nonstorm day required."
	if id in SKY_SITES:text+=" Terrestrial sky observation shifts require at most 1 mm daily precipitation, no storm and at least 4 hours night. No impact forecast."
	if id in SPACE_SITES:text+=" Land-based theoretical space studies only. No orbital travel, life support, spacecraft or launch system."
	return text
