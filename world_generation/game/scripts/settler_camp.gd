extends RefCounted
## Independent scenario. Stable residents and one opening shipment per world.
const PEOPLE=["Arun","Dev","Jai","Kabir","Nikhil","Rohan","Samir","Veer","Yash","Kiran",
	"Asha","Bina","Diya","Esha","Farah","Gauri","Hina","Ira","Jaya","Leela",
	"Meera","Nadia","Pia","Radha","Sana","Tara","Uma","Vani","Zara","Neha"]
const SUPPLIES={"river_pebble":36,"oak_branch":54,"willow_twig":18,"oak_leaf":30,"common_reed_fiber":6,"hazelnut":90,"rainwater":90}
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

func populate(lat:float,lon:float)->void:
	point=[lat,lon]
	residents.clear()
	for i in PEOPLE.size():
		residents.append({"entity_id":"camp-%02d"%(i+1),"species_id":"SPC-000001","visual_stage":"adult","sex":"male" if i<10 else "female","display_name":PEOPLE[i]})

func snapshot()->Dictionary:
	return {"version":1,"lat":point[0],"lon":point[1],"people":residents.duplicate(true)}

func validate(w,data:Variant,stock:Dictionary)->bool:
	if not data is Dictionary or data.size()!=4 or data.get("version")!=1:return false
	for field in ["lat","lon"]:
		if typeof(data.get(field)) not in [TYPE_INT,TYPE_FLOAT]:return false
	if not site(w,data.lat,data.lon).is_empty():return false
	populate(data.lat,data.lon)
	if data.get("people")!=residents:return false
	for id in SUPPLIES:
		var row:Dictionary=stock.external.get("camp:"+id,{})
		if row.get("resource")!=id or row.get("quantity")!=SUPPLIES[id] or row.get("hour")!=0:return false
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
