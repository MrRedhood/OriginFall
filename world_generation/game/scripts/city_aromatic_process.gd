extends RefCounted
## Non-food extraction only. Each paid single-use pot permanently contains
## its own spent process water. No treated water or reusable stock is credited.
const STATION:="BLD-000117"
const TECH:="fiber.aromatic_stock"
const BLOCK:="Process water, heat and effluent management are not yet simulated"
const FEEDS:={"basil_leaf":"basil","chamomile_flower":"chamomile","oregano_leaf":"oregano","peppermint_leaf":"peppermint","sage_leaf":"sage","vetiver_root":"vetiver"}
const SUPPLIES:={"rainwater":2,"dry_firewood":2,"clay_pot":1}
const MAX_VESSELS:=12

static func match_recipe(r:Dictionary)->bool:
	var id:String=str(r.get("id",""))
	if not id.begins_with("aroma_") or r.get("workstation")!=STATION or r.get("tech")!=TECH or r.get("era")!="Medieval":return false
	var feed:=id.trim_prefix("aroma_")
	if not FEEDS.has(feed) or r.get("inputs",{}).size()!=1 or r.inputs.get(feed)!=10 or r.get("outputs",{}).size()!=1 or r.outputs.get(str(FEEDS[feed])+"_essential_oil")!=2:return false
	return r.get("labor_hours")==6 and r.get("loss_units")==8 and r.get("min_hours")==8 and r.get("max_workers")==2

static func accepts(d:Dictionary,r:Dictionary,enabled:bool)->bool:
	return enabled and d.get("id")==STATION and d.get("role")=="processing" and d.get("operation_blockers")==[BLOCK] and match_recipe(r)

static func applies(r:Dictionary,job:String,site:String)->bool:
	return job.begins_with("BUILDJOB-") and site.begins_with("BUILD-") and match_recipe(r)

static func bill(r:Dictionary,job:String,site:String)->Dictionary:
	return ingredients(r) if applies(r,job,site) else r.inputs

static func occupancy(jobs:Dictionary,site:String)->Dictionary:
	var sealed:=0
	var held:=0
	for id in jobs:
		var j:Dictionary=jobs[id]
		if j.station_instance!=site or j.station_type!=STATION or not str(id).begins_with("BUILDJOB-"):continue
		if j.status=="completed":sealed+=1
		elif j.status!="cancelled":held+=1
	return {"sealed":sealed,"effluent":sealed*int(SUPPLIES.rainwater),"held":held,"free":MAX_VESSELS-sealed-held}

static func gate_at(research,started:int)->bool:
	for key in research.purchased:
		if int(research.purchased[key])*24<=started and TECH in research.nodes[key].grants:return true
	return false

static func ingredients(r:Dictionary)->Dictionary:
	if not match_recipe(r):return r.inputs
	var req:Dictionary=r.inputs.duplicate()
	req.merge(SUPPLIES)
	return req
