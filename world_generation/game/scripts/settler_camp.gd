extends RefCounted
## Independent scenario. Stable residents and one opening shipment per world.
const PEOPLE=["Arun","Dev","Jai","Kabir","Nikhil","Rohan","Samir","Veer","Yash","Kiran",
	"Asha","Bina","Diya","Esha","Farah","Gauri","Hina","Ira","Jaya","Leela",
	"Meera","Nadia","Pia","Radha","Sana","Tara","Uma","Vani","Zara","Neha"]
## Historical opening receipt quantities (camp schemas 1 and 2). Never edit.
const OPENING_POLICY_LEGACY:=1
const OPENING_POLICY_CURRENT:=2
const SUPPLIES={"river_pebble":36,"oak_branch":54,"willow_twig":18,"oak_leaf":30,"common_reed_fiber":6,"hazelnut":90,"rainwater":90}
# Opening supplies only. The seed, world bounds, resident roster and all
# ongoing economic rates are identical between profiles.
const DIFFICULTIES: Array[String] = ["easy","normal","hard","extreme"]
const DIFFICULTY_SUPPLIES = {
	"easy":{"river_pebble":54,"oak_branch":81,"willow_twig":27,"oak_leaf":45,"common_reed_fiber":9,"hazelnut":180,"rainwater":180},
	"normal":SUPPLIES,
	"hard":{"river_pebble":27,"oak_branch":40,"willow_twig":13,"oak_leaf":22,"common_reed_fiber":4,"hazelnut":60,"rainwater":60},
	"extreme":{"river_pebble":18,"oak_branch":27,"willow_twig":9,"oak_leaf":15,"common_reed_fiber":3,"hazelnut":30,"rainwater":30}
}
# First playable V2 settlement: real finite supplies for the original
# 30 adults. No recurring ration grant, rate change or survival immunity.
const PROVISION_DAYS:={"easy":60,"normal":30,"hard":15,"extreme":7}
var opening_policy:=OPENING_POLICY_LEGACY
var difficulty:="normal"
const TARGETS=[0,1,3,5,8,12,16,20,24,30,36]
const DAYS=[0,3,10,20,35,60,90,140,210,365,540]
const CAMPUS_MIN=["Classical","Classical","Medieval","Medieval","Classical","Iron Age","Iron Age","Neolithic","Medieval","Modern","Medieval","Medieval","Neolithic","Classical","Industrial"]
var point:Array=[]
var residents:Array[Dictionary]=[]
var rank:=0
var completed:=0
var skills:Array=[]
var era:="Stone Age"
var _checked_day:=-1

static func valid_difficulty(id:Variant)->bool:return id is String and id in DIFFICULTIES

static func opening_supplies(id:Variant,policy:int=OPENING_POLICY_CURRENT)->Dictionary:
	if not valid_difficulty(id) or policy not in [OPENING_POLICY_LEGACY,OPENING_POLICY_CURRENT]:return {}
	var supply:Dictionary=DIFFICULTY_SUPPLIES[id].duplicate()
	if policy==OPENING_POLICY_CURRENT:
		# Every original resident receives one food and one water per day.
		# Population growth/consuming stock for other uses can shorten this.
		var rations:int=int(PROVISION_DAYS[id])*PEOPLE.size()
		supply.hazelnut=rations;supply.rainwater=rations
	return supply

static func difficulty_name(id:String)->String:return {"easy":"Easy","normal":"Standard","hard":"Hard","extreme":"Extreme"}.get(id,"Invalid")

static func difficulty_summary(id:String)->String:
	var stock:=opening_supplies(id)
	if stock.is_empty():return "Invalid"
	return "%s · %d food / %d water · %d days for 30 settlers before other stock uses."%[difficulty_name(id),stock.hazelnut,stock.rainwater,int(PROVISION_DAYS[id])]

static func required(d:Dictionary,ages:Array,city_research:bool=false)->String:
	if city_research and str(d.id)=="BLD-910003":return "Stone Age"
	if str(d.id).begins_with("BLD-910"):
		var index:=str(d.id).right(3).to_int()-1
		if index>=0 and index<CAMPUS_MIN.size() and ages.find(d.era)<ages.find(CAMPUS_MIN[index]):return CAMPUS_MIN[index]
	return d.era

static func site(w,lat:float,lon:float)->String:
	if not is_finite(lat) or not is_finite(lon) or absf(lat)>PI/2 or absf(lon)>PI:return "Outside world"
	var survey:Dictionary=w.assess_site(lat,lon,18,0)
	if survey.submerged:return "Move the camp onto dry land"
	if survey.result=="prohibited" or survey.slope_degrees>12:return "Find flatter ground"
	for m in [Vector2(9,0),Vector2(-9,0),Vector2(0,9),Vector2(0,-9)]:
		var p:Array=w.geodesic(lat,lon,m.x,m.y)
		if w.sample(p[0],p[1],0).get("water","none")!="none":return "Move away from the shoreline"
	return ""

func populate(lat:float,lon:float,chosen_difficulty:String="normal",policy:int=OPENING_POLICY_LEGACY)->void:
	difficulty=chosen_difficulty;opening_policy=policy
	point=[lat,lon]
	residents.clear()
	for i in PEOPLE.size():
		residents.append({"entity_id":"camp-%02d"%(i+1),"species_id":"SPC-000001","visual_stage":"adult","sex":"male" if i<10 else "female","display_name":PEOPLE[i]})

func snapshot()->Dictionary:
	var data:={"version":1,"lat":point[0],"lon":point[1],"people":residents.duplicate(true)}
	# Current finite provision policy is explicit even for Standard. Legacy
	# restores write their own old camp schema unchanged, without regrading.
	if opening_policy==OPENING_POLICY_CURRENT:
		data.version=3;data["difficulty"]=difficulty;data["opening_policy"]=opening_policy
	elif difficulty!="normal":
		data.version=2;data["difficulty"]=difficulty
	return data

func validate(w,data:Variant,stock:Dictionary)->bool:
	if not data is Dictionary:return false
	var chosen:="normal"
	var policy:=OPENING_POLICY_LEGACY
	if data.get("version")==1 and data.size()==4 and not data.has("difficulty"):
		pass
	elif data.get("version")==2 and data.size()==5 and valid_difficulty(data.get("difficulty")) and data.difficulty!="normal":
		chosen=data.difficulty
	elif data.get("version")==3 and data.size()==6 and valid_difficulty(data.get("difficulty")) and data.get("opening_policy")==OPENING_POLICY_CURRENT:
		chosen=data.difficulty;policy=OPENING_POLICY_CURRENT
	else:return false
	for field in ["lat","lon"]:
		if typeof(data.get(field)) not in [TYPE_INT,TYPE_FLOAT]:return false
	if not site(w,data.lat,data.lon).is_empty():return false
	populate(data.lat,data.lon,chosen,policy)
	if data.get("people")!=residents:return false
	var supplies:=opening_supplies(chosen,policy)
	for id in supplies:
		var row:Dictionary=stock.external.get("camp:"+id,{})
		if row.get("resource")!=id or row.get("quantity")!=supplies[id] or row.get("hour")!=0:return false
	return true

func update(owner,catalog,starter:Array)->void:
	var day:int=owner.current_day()
	if _checked_day==day:return
	_checked_day=day
	completed=owner.finished_structures()
	# Demolished paid buildings count only toward historical development
	# milestones, not current shelter, service capacity or current stock.
	var historical:=completed
	if owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled():
		for record in owner.list_instances(true):
			if record.has("demolition"):historical+=1
	var next:=0
	while next+1<TARGETS.size() and day>=DAYS[next+1] and historical>=TARGETS[next+1]:next+=1
	if rank==next and not skills.is_empty():return
	rank=next;era=owner.ERA_ORDER[rank];skills=starter.duplicate()
	for d in owner.definitions():
		if owner.ERA_ORDER.find(required(d,owner.ERA_ORDER))<=rank:
			for t in d.techs:
				if t not in skills:skills.append(t)
	for r in catalog.list_recipes(era):
		if r.tech not in skills:skills.append(r.tech)

func milestone(ages:Array)->String:
	if rank+1>=TARGETS.size():return "All ages reached"
	return "%s · Day %d · %d/%d buildings"%[ages[rank+1],DAYS[rank+1],completed,TARGETS[rank+1]]
