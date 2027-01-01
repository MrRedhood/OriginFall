extends RefCounted
## Paid original forest-ranger outpost: an actual existing watch duty applies
## the existing selective-felling reserve inside a local conservation zone.
## No new crime deterrence, resource grants, trees, or simulated vehicle.
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const ID:="PBL-000164"
const PROFESSION:="Forest ranger"
const REACH:=96.0
const WORK_REACH:=160.0
const SEATS:=2
const WATCH_GATE:="safety_watch"
const GATE:="family_2_industry"
static func matches(d:Dictionary)->bool:
	return d.get("id")==ID and d.get("name")=="Forest ranger patrol outpost" and d.get("role")=="exterior" and Exteriors.matches(d)
static func notes()->String:
	return "Actual local conservation duty: maintained researched outpost within 160 m of settlement, up to two willing named watch-duty workers. While staffed, every whole-tree harvest within 96 m must use existing selective felling, proving two other actual mature standing timber trees within 96 m of the source. Nearby branch litter is unaffected. No automatic harvest, trees, fires, crime bonus or stock. Protection inactive without a living assigned worker."
static func near_camp(world,owner,b:Dictionary)->bool:
	var center:Array=owner.camp_center
	return center.size()==2 and not b.is_empty() and world.distance_m(center[0],center[1],float(b.lat),float(b.lon))<=WORK_REACH
static func paid_site(world,owner,stock,b:Dictionary,day:int)->bool:
	var d:Dictionary=owner.definition(ID)
	if not owner.tile_placement_enabled() or b.is_empty() or b.definition_id!=ID or not matches(d) or int(b.created_day)>=day or int(b.stage_index)!=d.stages.size() or not near_camp(world,owner,b) or b.has("demolition"):return false
	if (owner.research_active() and owner.research_family(ID)!=GATE) or "research."+GATE not in b.get("accepted_techs",[]):return false
	var receipt:Dictionary=stock.reservation("build:"+str(b.id)+":stage:"+str(d.stages.size()-1))
	return receipt.get("status")=="consumed" and int(receipt.get("hour",-1))>=0 and int(receipt.hour)<=day*24
