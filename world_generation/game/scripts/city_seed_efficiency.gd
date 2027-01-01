extends RefCounted
## Exact propagation-stock policy for ordinary cultivation fields only.
## The farm owner still owns site authorization, labor, crop yield and stock.
const Camp=preload("res://game/scripts/settler_camp.gd")
const Footpath=preload("res://game/scripts/pedestrian_path_catalog.gd")
const BASIC:="agriculture_basic"
const SELECTION:="agriculture_seed_selection"
const PRECISION:="agriculture_seed_precision"
const SELECTION_ERA:="Classical"
const PRECISION_ERA:="Industrial"
const SELECTION_RANK:=5
const PRECISION_RANK:=7
const SELECTION_PCT:=10
const PRECISION_PCT:=20
const MAX_DAY:=40000000

static func percent(techs:Array,era:String,catalog)->int:
	if catalog==null or "research."+BASIC not in techs or "research."+SELECTION not in techs or not catalog.era_allows(era,SELECTION_ERA):return 0
	if "research."+PRECISION in techs and catalog.era_allows(era,PRECISION_ERA):return PRECISION_PCT
	return SELECTION_PCT

static func units(area:int,pct:int)->int:
	# Authoritative field areas are 1..40000. Never turn any required
	# propagation into a zero-cost planting due to whole-unit rounding.
	@warning_ignore("integer_division")
	return maxi(1,(area*(100-clampi(pct,0,PRECISION_PCT))+99)/100)

static func valid_pct(value:Variant)->bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)==floorf(float(value)) and int(value) in [SELECTION_PCT,PRECISION_PCT]

static func _whole(v:Variant,lo:int,hi:int)->bool:
	return (v is int or v is float) and is_finite(float(v)) and float(v)==floorf(float(v)) and int(v)>=lo and int(v)<=hi

# Same historical milestone semantics as the camp and the commissioned
# material trade owner: hold exact final-stage paid completion evidence,
# and count a demolished route only from its actual demolition day.
static func _completion_hours(construction,production:Dictionary)->Array[int]:
	var out:Array[int]=[]
	for site in construction.list_instances(true):
		var path:=Footpath.is_route(str(site.definition_id))
		if path and not site.has("demolition"):continue
		var d:Dictionary=construction.definition(str(site.definition_id))
		if d.is_empty():continue
		var receipt:Dictionary=production.reservations.get("build:"+str(site.id)+":stage:"+str(d.stages.size()-1),{})
		if receipt.get("status")=="consumed" and _whole(receipt.get("hour"),0,MAX_DAY*24):
			out.append(int(site.demolition.day)*24 if path else int(receipt.hour))
	out.sort()
	return out

static func validate_research(purchased:Dictionary,rows:Dictionary,construction,production:Dictionary)->bool:
	var selected:=purchased.has(SELECTION)
	var advanced:=purchased.has(PRECISION)
	var used:=rows.values().any(func(row):return row.has("seed_efficiency_pct"))
	if not selected and not advanced:return not used
	if not selected or not purchased.has(BASIC) or not production.get("reservations") is Dictionary:return false
	var choice_day:Variant=purchased[SELECTION]
	if not _whole(choice_day,Camp.DAYS[SELECTION_RANK],MAX_DAY) or not _whole(purchased[BASIC],0,int(choice_day)):return false
	var hours:=_completion_hours(construction,production)
	if hours.bsearch(int(choice_day)*24,false)<Camp.TARGETS[SELECTION_RANK]:return false
	var advanced_day:Variant=purchased.get(PRECISION,-1)
	if advanced and (not _whole(advanced_day,maxi(int(choice_day),int(Camp.DAYS[PRECISION_RANK])),MAX_DAY) or hours.bsearch(int(advanced_day)*24,false)<Camp.TARGETS[PRECISION_RANK]):return false
	for row in rows.values():
		if not row.has("seed_efficiency_pct"):continue
		var order:int=int(row.ordered_day)
		if not valid_pct(row.seed_efficiency_pct) or int(choice_day)>order:return false
		if int(row.seed_efficiency_pct)==PRECISION_PCT and (not advanced or int(advanced_day)>order):return false
	return true
