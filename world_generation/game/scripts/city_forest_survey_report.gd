extends RefCounted
## Paid original forest survey hut uses only actual materialized ecological
## tree identities. Bounded 96 m radius, no unseen procedural visuals or
## stock estimates, no registration/felling/regeneration, no ranger patrol.
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const ID:="BLD-000125"
const RADIUS:=96.0
const DETAILS:=6
static func matches(d:Dictionary)->bool:
	return d.get("id")==ID and d.get("name")=="Forest Survey Hut" and d.get("role")=="exterior" and Exteriors.matches(d)
static func notes()->String:
	return "Read-only forest survey: completed, maintained and historically researched original hut. Reports only actual materialized tree identity, stage, wood/edible/seed stock within 96 m; up to six nearby verified tree records and existing selective-felling reserve witnesses. Does not register unseen trees, harvest, replant, regenerate resources or protect forests automatically."
static func read(session,board:Dictionary,day:int)->Dictionary:
	if session==null or session.gathering==null or not session.synchronized(day) or not session.gathering._boundary():return {}
	var gather=session.gathering;var e=gather.ecology
	if not matches(session.construction.definition(str(board.definition_id))) or not gather.selective_felling_enabled() or e==null or int(e.tick)/e.DAY_TICKS!=day:return {}
	var tile:Vector2i=e.tile(float(board.lat),float(board.lon))
	var center_known:bool=e.patches.has(e.key(tile))
	var visited:Dictionary={};var totals:Dictionary={"mature":0,"growing":0,"other":0,"wood":0,"edible":0,"seeds":0}
	var nearest:Array=[]
	for z in range(-1,2):
		for x in range(-1,2):
			var patch:Dictionary=e.patches.get(e.key(tile+Vector2i(x,z)),{})
			for id in patch.get("plant_ids",[]):
				if visited.has(id):continue
				visited[id]=true
				var loc:Dictionary=e.plant_locations.get(id,{})
				if loc.is_empty():continue
				var meters:float=session.world.distance_m(float(board.lat),float(board.lon),float(loc.lat),float(loc.lon))
				if not is_finite(meters) or meters>RADIUS:continue
				var mapping:Dictionary=gather.bindings.get(str(loc.asset),{})
				if not mapping.get("lanes",{}).has("wood"):continue
				var tree:Dictionary=e.plants.view(id)
				if tree.is_empty() or tree.get("asset")!=loc.asset:continue
				var stage:String=str(tree.stage)
				if stage=="mature" and int(tree.wood)>0:totals.mature+=1
				elif stage in ["seed","seedling","sapling","young","growing","juvenile"]:totals.growing+=1
				else:totals.other+=1
				var wood:=maxi(0,int(tree.get("wood",0)));var edible:=maxi(0,int(tree.get("edible",0)));var seeds:=maxi(0,int(tree.get("seeds",0)))
				totals.wood+=wood;totals.edible+=edible;totals.seeds+=seeds
				var row:Dictionary={"id":str(id),"asset":str(tree.asset),"generation":int(tree.generation),"stage":stage,"distance_m":roundi(meters),"wood":wood,"edible":edible,"seeds":seeds,"wood_resource":str(mapping.lanes.wood),"position":{"lat":float(loc.lat),"lon":float(loc.lon)}}
				nearest.append(row);nearest.sort_custom(func(a,b):return a.distance_m<b.distance_m if a.distance_m!=b.distance_m else a.id<b.id)
				if nearest.size()>DETAILS:nearest.pop_back()
	for row in nearest:
		row["reserve_witnesses"]=gather.woodland_reserve(row.id).size() if row.stage=="mature" and row.wood>0 else 0
	return {"day":day,"radius_m":RADIUS,"materialized_center_patch":center_known,"trees":totals.mature+totals.growing+totals.other,"totals":totals,"nearest":nearest}
static func text(report:Dictionary)->String:
	var rows:Array[String]=["Forest survey • game day %d · %.0f m radius"%[report.day,report.radius_m],"Observed materialized tree records: %d · mature standing timber %d · growing %d · other/depleted %d."%[report.trees,report.totals.mature,report.totals.growing,report.totals.other],"Owned-by-nature stock observed: %d wood · %d edible · %d seed units (not settlement inventory)."%[report.totals.wood,report.totals.edible,report.totals.seeds]]
	if not report.materialized_center_patch:rows.append("Center patch not materialized; omission does not mean barren woodland.")
	for r in report.nearest:rows.append("%s · %d m · %s · %d wood · %d retained-neighbor witnesses"%[r.asset,r.distance_m,r.stage,r.wood,r.reserve_witnesses])
	rows.append("No resource collection or new trees. Existing gathering range, technology and selective-felling restrictions still apply.")
	return "\n".join(rows)
