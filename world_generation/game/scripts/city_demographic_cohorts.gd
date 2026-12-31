extends RefCounted
## Read-only age concentration derived from the real compact resident visitor.
## No predicted deaths, births, jobs or enrollment are created.
const YEAR_DAYS:=365
const UPPER: Array[int]=[6,12,18,30,40,50,60,65,70,75,80]
const LABELS: Array[String]=["0–5","6–11","12–17","18–29","30–39","40–49","50–59","60–64","65–69","70–74","75–79","80+"]

static func _peak(bands:Dictionary)->Dictionary:
	var peak:Dictionary={}
	var keys:=bands.keys()
	keys.sort()
	for lower in keys:
		var n:int=bands[lower]
		if n<=int(peak.get("count",0)):continue
		peak={"lower":maxi(18,int(lower)),"upper":int(lower)+4,"count":n}
	return peak

static func build(day:int,survival,expected_living:int)->Dictionary:
	if survival==null or not survival.synchronized(day) or expected_living<0:return {}
	var counts:Array[int]=[]
	counts.resize(LABELS.size());counts.fill(0)
	var adults:Dictionary={}
	var elders:Dictionary={}
	var totals: Dictionary={"living":0,"older":0,"to_school":0,"to_adult":0,"to_older":0,"valid":true}
	var visited:bool=survival.visit_staffing_residents(func(_id:String,birth:int,joined:int,adult:bool,available:bool):
		var age_days:=day-birth
		if age_days<0 or joined>day or adult!=(age_days>=18*YEAR_DAYS) or (available and not adult):
			totals.valid=false;return
		var age:=floori(float(age_days)/YEAR_DAYS)
		var index:=0
		while index<UPPER.size() and age>=UPPER[index]:index+=1
		counts[index]+=1;totals.living+=1
		if adult:
			var lower:=floori(float(age)/5.0)*5
			adults[lower]=int(adults.get(lower,0))+1
			if age>=60:
				elders[lower]=int(elders.get(lower,0))+1;totals.older+=1
		for pair in [[6,"to_school"],[18,"to_adult"],[60,"to_older"]]:
			var threshold:int=int(pair[0])*YEAR_DAYS
			if age_days<threshold and age_days+YEAR_DAYS>=threshold:totals[pair[1]]+=1)
	if not visited or not totals.valid or int(totals.living)!=expected_living:return {}
	totals.erase("valid")
	var rows:Array[Dictionary]=[]
	for i in LABELS.size():rows.append({"label":LABELS[i],"count":counts[i]})
	return {"day":day,"rows":rows,"totals":totals,"adult_peak":_peak(adults),"older_peak":_peak(elders)}
