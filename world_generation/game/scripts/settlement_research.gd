extends RefCounted
## One research ledger, one payment per technology family. Grants actual
## construction and recipe prerequisites; age, stock, labor and site checks
## remain in the workshop. No automatic technology grants from age alone.
const Camp=preload("res://game/scripts/settler_camp.gd")
const STARTER_SCHOOL:="BLD-000031" # historical communal hearth, open-air learning circle
# Each level earns on one shared clock regardless of duplicate buildings.
const SCHOOL_TIERS:={"BLD-000031":"starter","PBL-000045":"elementary","BLD-910011":"high","BLD-910001":"university","BLD-910015":"university"}
const INSTITUTES:={"BLD-000928":3,"BLD-910010":10,"BLD-000929":20}
const MAX_BONUS:=20
const WORK_PER_DAY:=100
const TIER_YEARS:={"starter":35,"elementary":30,"high":25,"university":15}
const TIER_LABELS:={"starter":"Starter school","elementary":"Elementary school","high":"High school / academy","university":"University"}
const DAYS_PER_YEAR:=365
const StockGroups=preload("res://game/scripts/settlement_stock_categories.gd")
const SPECIAL:={"BLD-910003":"medicine_novice","BLD-000116":"medicine_novice","BLD-910009":"medicine_intermediate","PBL-000039":"medicine_advanced","PBL-000040":"medicine_advanced","PBL-000045":"education_school","BLD-910001":"education_advanced","BLD-910011":"education_advanced","BLD-910015":"education_university","BLD-000928":"education_university","BLD-000929":"education_university","PBL-000115":"agriculture_basic","PBL-000114":"agriculture_irrigated","PBL-000113":"agriculture_irrigated","PBL-000208":"agriculture_specialized","PBL-000209":"agriculture_specialized","PBL-000119":"agriculture_specialized","BLD-000036":"safety_watch","BLD-920010":"safety_police"}
const LEGACY_MAX_DAILY:=24
var nodes:Dictionary={}
var gates:Dictionary={}
var technology_names:Dictionary={}
var starter:Array=[]
var ages:Array=[]
var purchased:Dictionary={}
var legacy:Array=[]
var earned:=0
var spent:=0
var last_day:=0
var previous_earned:=0
var tier_work:Dictionary={"starter":0,"elementary":0,"high":0,"university":0}

func _family(name:String,role:String,tech:String="")->String:
	var s:=(name+" "+tech).to_lower()
	if role=="shelter" or s.contains("housing"):return "housing"
	if role in ["livestock","farm"]:return "food"
	if role=="water" or s.contains("water"):return "water"
	if role in ["road","path"] or s.contains("transport") or s.contains("road"):return "transport"
	if role=="storage" or s.contains("storage"):return "storage"
	for word in ["food","farm","fish","bread","crop","fruit","oil","grain","dairy","ferment","smok","agri"]:
		if s.contains(word):return "food"
	for word in ["medicine","medical","herbal","health","clinic","hospital","pharma"]: 
		if s.contains(word):return "medicine"
	for word in ["electric","energy","power","fuel","heat"]:
		if s.contains(word):return "energy"
	if role=="civic" or s.contains("school") or s.contains("research") or s.contains("science"):return "civic"
	return "industry"

func _node(id:String,title:String,rank:int,cost:int,prior:String="")->Dictionary:
	if not nodes.has(id):nodes[id]={"id":id,"name":title,"rank":rank,"cost":cost,"prior":prior,"grants":[],"buildings":[],"categories":[],"recipes":[],"methods":[]}
	return nodes[id]
func _tag(row:Dictionary,category:String)->void:
	if not category.is_empty() and category not in row.categories:row.categories.append(category)
func _tag_asset_domains(row:Dictionary)->void:
	# Connect actual family subjects to the same broad categories as the
	# asset guide. Natural species/people themselves are never research locks.
	for category in row.categories.duplicate():
		if category in ["Housing","Civic","Education","Medical"]:_tag(row,"People")
		if category in ["Water","Energy"]:_tag(row,"Utilities")
		if category in ["Timber","Stone","Minerals","Goods","Advanced"]:_tag(row,"Materials")
		if category in ["Industry","Craft"]:_tag(row,"Tools")
		if category=="Aquatic":_tag(row,"Animals")
		if category in ["Transport","Water","Stone"]:_tag(row,"Landscape")
func _grant(node:Dictionary,tech:String,catalog)->void:
	if tech.is_empty() or tech in starter or tech in node.grants:return
	node.grants.append(tech)
	var info:Dictionary=catalog.technology(tech)
	technology_names[tech]=str(info.get("name",tech))

func bind(owner,catalog,base:Array)->void:
	nodes.clear();gates.clear();technology_names.clear();starter=base.duplicate();ages=owner.ERA_ORDER.duplicate()
	_node("medicine_novice","Novice Medicine",0,3)
	_node("medicine_intermediate","Intermediate Medicine",ages.find("Medieval"),8,"medicine_novice")
	_node("medicine_advanced","Advanced Medicine",ages.find("Industrial"),16,"medicine_intermediate")
	_node("education_school","Elementary Education",ages.find("Classical"),6)
	_node("education_advanced","High School & Advanced Education",ages.find("Classical"),10,"education_school")
	_node("education_university","University & Applied Research",ages.find("Industrial"),18,"education_advanced")
	if not owner.definition("BLD-000085").is_empty():
		var method:=_node("animal_processing","Animal Processing Methods",ages.find("Neolithic"),3)
		method.methods=["Specialist fat, bone and sinew recovery at a Smoke-Curing Hut; owned stone blanks required.","Feather collection after Bronze Age with an operational Felt-Making Workshop and owned stone blank."]
		_tag(method,"Animals");_tag(method,"Tools");_tag(method,"Materials");_tag(method,"Clothes")
	if not owner.definition("BLD-000036").is_empty():
		var watch:=_node("safety_watch","Community Safety & Watch",ages.find("Neolithic"),3)
		watch.methods=["Staffed watchtower, organized watch officers and stronger theft prevention."]
		var police:=_node("safety_police","Police & Public Safety",ages.find("Classical"),5,"safety_watch")
		police.methods=["Operational police station, police-officer duty, stronger deterrence and stolen stock recovery."]
	if not owner.definition("PBL-000115").is_empty():
		_node("agriculture_basic","Field Cultivation Methods",ages.find("Neolithic"),3)
		_node("agriculture_irrigated","Irrigated Crop Methods",ages.find("Neolithic"),3,"agriculture_basic")
		_node("agriculture_specialized","Specialized Fibre & Oilseed Crops",ages.find("Copper Age"),5,"agriculture_basic")
	for d in owner.definitions():
		var rank:=maxi(0,ages.find(Camp.required(d,ages,true)))
		var gate:String=SPECIAL.get(d.id,"")
		if gate.is_empty():
			var needed:=false
			for tech in d.techs:
				if tech not in starter:needed=true
			if rank==0 and not needed:continue
			var domain:=_family(str(d.name),str(d.role))
			gate="family_%d_%s"%[rank,domain]
			_node(gate,str(ages[rank])+" "+domain.capitalize(),rank,3+rank*2)
		var row:Dictionary=nodes[gate]
		_tag(row,"Buildings")
		_tag(row,"Education" if gate.begins_with("education_") else ("Medical" if gate.begins_with("medicine_") else _family(str(d.name),str(d.role)).capitalize()))
		var display_name:String=str(d.name)
		if d.id=="BLD-910003":display_name="Starter Clinic · Restoration Infirmary"
		elif d.id=="PBL-000045":display_name="Elementary School · Schoolhouse"
		elif d.id=="BLD-910011":display_name="High School · Academy"
		gates[d.id]=gate;row.buildings.append({"id":d.id,"name":display_name,"era":Camp.required(d,ages,true)})
		for tech in d.techs:_grant(row,str(tech),catalog)
	for rank in ages.size():
		for recipe in catalog.list_recipes(ages[rank]):
			var tech:String=str(recipe.tech)
			if tech in starter:continue
			var gate:String=str(gates.get(recipe.workstation,""))
			# Research the whole family, never one building at a time. A
			# later-era recipe still needs its genuine later-era branch.
			if gate.is_empty() or int(nodes[gate].rank)<rank:
				var domain:=_family(str(recipe.name),"",tech)
				gate="family_%d_%s"%[rank,domain]
				_node(gate,str(ages[rank])+" "+domain.capitalize(),rank,3+rank*2)
			_grant(nodes[gate],tech,catalog)
			# Catalog list_recipes includes earlier eras; index each recipe on
			# its own actual era only, without changing existing grant IDs.
			if str(recipe.era)==str(ages[rank]):
				var row:Dictionary=nodes[gate]
				row.recipes.append({"id":recipe.id,"name":recipe.name})
				for output in recipe.outputs:
					var output_category:String=str(catalog.resource(str(output)).get("category",""))
					var category:String=StockGroups.MAP.get(output_category,"")
					_tag(row,category)
					if output_category=="Textile products":_tag(row,"Clothes")
				_tag(row,"Craft")
	for id in nodes:
		var row:Dictionary=nodes[id]
		if id.begins_with("medicine_"):_tag(row,"Medical")
		if id.begins_with("education_"):_tag(row,"Education")
		if id.begins_with("safety_"):_tag(row,"Safety");_tag(row,"People")
		if id.begins_with("agriculture_"):
			_tag(row,"Plants");_tag(row,"Food")
			if id=="agriculture_specialized":_tag(row,"Materials");_tag(row,"Clothes")
		for b in row.buildings:
			if b.id in INSTITUTES:_tag(row,"Education")
		_tag_asset_domains(row)
		row.categories.sort()
	if owner.has_method("set_research_gates"):owner.set_research_gates(gates)

func techs()->Array:
	var result:=starter.duplicate()
	for tech in legacy:
		if tech not in result:result.append(tech)
	for id in purchased:
		result.append("research."+str(id))
		for tech in nodes[id].grants:
			if tech not in result:result.append(tech)
	return result
func points()->int:return earned-spent
func locked_building(id:String)->String:
	var gate:String=gates.get(id,"")
	return "" if gate.is_empty() or purchased.has(gate) else str(nodes[gate].name)
func active_tiers(owner,population:int)->Dictionary:
	var active:Dictionary={}
	if population<=0:return active
	for record in owner.list_instances():
		var tier:String=SCHOOL_TIERS.get(record.definition_id,"")
		if not tier.is_empty() and not active.has(tier) and owner.is_operational(record.id):active[tier]=true
	return active
func institute_bonus(owner,population:int)->int:
	if population<=0:return 0
	var bonus:=0
	for record in owner.list_instances():
		if INSTITUTES.has(record.definition_id) and owner.is_operational(record.id):
			bonus=maxi(bonus,int(INSTITUTES[record.definition_id]))
			if bonus>=MAX_BONUS:return MAX_BONUS
	return bonus
func advance_day(day:int,owner,population:int)->void:
	if day!=last_day+1:return
	var active:=active_tiers(owner,population)
	var bonus:=institute_bonus(owner,population)
	for tier in TIER_YEARS:
		if not active.has(tier):continue
		var interval:int=int(TIER_YEARS[tier])*DAYS_PER_YEAR*WORK_PER_DAY
		var before:int=tier_work[tier]
		tier_work[tier]+=WORK_PER_DAY+bonus
		@warning_ignore("integer_division")
		earned+=int(tier_work[tier])/interval-before/interval
	last_day=day
func tier_view(owner,population:int)->Array:
	var active:=active_tiers(owner,population)
	var rows:Array=[]
	var speed:=WORK_PER_DAY+institute_bonus(owner,population)
	for tier in TIER_YEARS:
		var interval:int=TIER_YEARS[tier]*DAYS_PER_YEAR*WORK_PER_DAY
		var progress:int=int(tier_work[tier])%interval
		rows.append({"id":tier,"name":TIER_LABELS[tier],"years":TIER_YEARS[tier],"active":active.has(tier),"progress_days":float(progress)/WORK_PER_DAY,"remaining_days":ceili(float(interval-progress)/speed)})
	return rows
func buy(id:String,rank:int,day:int)->Dictionary:
	if not nodes.has(id) or purchased.has(id):return {"ok":false,"reason":"Unknown or already researched family"}
	var row:Dictionary=nodes[id]
	if day!=last_day or rank<int(row.rank):return {"ok":false,"reason":"Requires "+str(ages[row.rank])+" and a completed day"}
	if not str(row.prior).is_empty() and not purchased.has(row.prior):return {"ok":false,"reason":"Requires "+str(nodes[row.prior].name)}
	if points()<int(row.cost):return {"ok":false,"reason":"Not enough research points"}
	spent+=int(row.cost);purchased[id]=day
	return {"ok":true,"reason":str(row.name)+" researched","buildings":row.buildings.size(),"grants":row.grants.size(),"methods":row.methods.size()}
func view(owner,rank:int,population:int)->Dictionary:
	var rows:Array=[]
	for id in nodes:
		var n:Dictionary=nodes[id].duplicate(true)
		n["era"]=ages[n.rank];n["unlocked"]=purchased.has(id)
		n["ready"]=not n.unlocked and rank>=int(n.rank) and points()>=int(n.cost) and (str(n.prior).is_empty() or purchased.has(n.prior))
		n["prerequisite"]=str(nodes[n.prior].name) if not str(n.prior).is_empty() else ""
		rows.append(n)
	rows.sort_custom(func(a,b):return int(a.rank)<int(b.rank) if a.rank!=b.rank else str(a.name)<str(b.name))
	var categories:Array=["All"]
	for row in rows:
		for category in row.categories:
			if category not in categories:categories.append(category)
	categories.erase("All");categories.sort();categories.push_front("All")
	return {"points":points(),"earned":earned,"spent":spent,"tiers":tier_view(owner,population),"institute_bonus":institute_bonus(owner,population),"categories":categories,"nodes":rows,"starter_school":STARTER_SCHOOL}
func snapshot()->Dictionary:return {"schema":2,"earned":earned,"spent":spent,"last_day":last_day,"purchased":purchased.duplicate(true),"legacy":legacy.duplicate(),"previous_earned":previous_earned,"tier_work":tier_work.duplicate(true)}
func _integer(value:Variant,low:int,high:int)->bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)==floorf(float(value)) and int(value)>=low and int(value)<=high
func restore(raw:Variant,day:int,rank:int,old_skills:Array)->bool:
	if raw==null:
		# Preserve skills already obtained before research existed; no retroactive points.
		last_day=day
		for tech in old_skills:
			if tech not in starter and tech not in legacy:legacy.append(tech)
		return true
	if not raw is Dictionary or not _integer(raw.get("schema"),1,2) or raw.size()!=(6 if raw.schema==1 else 8) or not _integer(raw.get("last_day"),day,day) or not _integer(raw.get("earned"),0,day*LEGACY_MAX_DAILY) or not _integer(raw.get("spent"),0,int(raw.earned)) or not raw.get("purchased") is Dictionary or not raw.get("legacy") is Array:return false
	var inherited:int=int(raw.earned)
	var restored_work:Dictionary={"starter":0,"elementary":0,"high":0,"university":0}
	if raw.schema==2:
		if not _integer(raw.get("previous_earned"),0,int(raw.earned)) or not raw.get("tier_work") is Dictionary or raw.tier_work.size()!=TIER_YEARS.size():return false
		inherited=int(raw.previous_earned)
		var total:int=inherited
		for tier in TIER_YEARS:
			if not _integer(raw.tier_work.get(tier),0,day*(WORK_PER_DAY+MAX_BONUS)):return false
			restored_work[tier]=int(raw.tier_work[tier])
			@warning_ignore("integer_division")
			total+=int(restored_work[tier])/(int(TIER_YEARS[tier])*DAYS_PER_YEAR*WORK_PER_DAY)
		if total!=int(raw.earned):return false
	var sum:=0
	for id in raw.purchased:
		if not nodes.has(id) or not _integer(raw.purchased[id],0,day) or int(nodes[id].rank)>rank:return false
		var prior:String=nodes[id].prior
		if not prior.is_empty() and (not raw.purchased.has(prior) or int(raw.purchased[prior])>int(raw.purchased[id])):return false
		sum+=int(nodes[id].cost)
	if sum!=int(raw.spent) or raw.legacy.size()>256:return false
	for tech in raw.legacy:
		if not tech is String or tech not in old_skills or tech in starter or tech in legacy:return false
		legacy.append(tech)
	earned=int(raw.earned);spent=sum;last_day=day;previous_earned=inherited;tier_work=restored_work;purchased.clear()
	for id in raw.purchased:purchased[id]=int(raw.purchased[id])
	return true
