extends RefCounted
## Local paid covered emergency refuge for actual thermal weather danger.
## Not a permanent dwelling, earthquake model, emergency vehicle or fire system.
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const ID:="PBL-000160"
const REACH:=160.0
const CAPACITY:=20
const MAX_SITES:=8
static func matches(d:Dictionary)->bool:return d.get("id")==ID and d.get("name")=="Earthquake-resistant emergency shelter exterior" and Exteriors.matches(d)
static func notes()->String:return "Covered emergency weather refuge. On an actual dangerous cold or hot day, up to 20 idle unhoused residents per completed site within 160 m of camp receive existing indoor thermal protection. No permanent beds, births, free heating, rations, transport, earthquake resistance or disaster simulation."
static func danger(world,camp:Array,day:int)->bool:
	return danger_sample(world.sample(float(camp[0]),float(camp[1]),180+day))
static func danger_sample(q:Dictionary)->bool:
	var climate:Dictionary=q.get("climate",{})
	var t:Variant=q.get("temp",climate.get("temperature_c"))
	if not (t is float or t is int) or not is_finite(float(t)):return false
	return float(t)<2.0 or float(t)>32.0 or (climate.get("storm",false)==true and (float(t)<5.0 or float(t)>30.0))
static func dry_site(world,row:Dictionary,day:int)->bool:
	var q:Dictionary=world.sample(float(row.lat),float(row.lon),180+day)
	return q.get("water")=="none" and q.get("climate",{}).get("flooded",false)!=true
static func researched(owner,row:Dictionary,techs:Array)->bool:
	var d:Dictionary=owner.definition(str(row.get("definition_id","")))
	if not owner.tile_placement_enabled() or not matches(d):return false
	var gate:String=owner.research_family(ID)
	if not gate.is_empty() and ("research."+gate not in techs or "research."+gate not in row.get("accepted_techs",[])):return false
	for token in d.get("techs",[]):
		if token not in techs:return false
	return true
static func plan(world,owner,camp:Array,day:int,positions:Dictionary,ordered:Array,techs:Array,camp_sample:Dictionary={})->Dictionary:
	if not owner.tile_placement_enabled() or camp.size()!=2 or not (danger(world,camp,day) if camp_sample.is_empty() else danger_sample(camp_sample)):return {}
	var sites:Array=[]
	for row in owner.building_view_nearest(float(camp[0]),float(camp[1]),REACH,MAX_SITES,[ID]):
		var full:Dictionary=owner.get_instance(str(row.id))
		if owner.is_operational(str(row.id)) and researched(owner,full,techs) and dry_site(world,row,day):sites.append(row)
	var assignment:Dictionary={};var counts:Dictionary={}
	for id in ordered:
		if not positions.has(id) or positions[id].kind!="camp":continue
		for site in sites:
			if int(counts.get(site.id,0))>=CAPACITY:continue
			assignment[id]={"lat":site.lat,"lon":site.lon,"id":site.id,"kind":"evacuation"}
			counts[site.id]=int(counts.get(site.id,0))+1
			break
	return assignment
# Exact paid site proof is used on load; cancelled or repaired after the
# observation remains historical, not a new admission authorization.
static func observed_site(world,owner,camp:Array,row:Dictionary,day:int,production:Dictionary)->bool:
	if camp.size()!=2 or not owner.tile_placement_enabled() or row.get("definition_id")!=ID or not matches(owner.definition(ID)) or not danger(world,camp,day) or not dry_site(world,row,day) or int(row.created_day)>=day or world.distance_m(float(camp[0]),float(camp[1]),float(row.lat),float(row.lon))>REACH+.001:return false
	var gate:String=owner.research_family(ID)
	if not gate.is_empty() and "research."+gate not in row.get("accepted_techs",[]):return false
	if row.has("demolition") and int(row.demolition.day)<day:return false
	var d:Dictionary=owner.definition(ID)
	var receipt:Variant=production.reservations.get("build:"+str(row.id)+":stage:"+str(d.stages.size()-1),{})
	return receipt is Dictionary and receipt.get("status")=="consumed" and (receipt.get("hour") is float or receipt.get("hour") is int) and is_finite(float(receipt.hour)) and float(receipt.hour)==floorf(float(receipt.hour)) and int(receipt.hour)<=day*24
