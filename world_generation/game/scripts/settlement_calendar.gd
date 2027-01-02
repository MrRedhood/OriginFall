extends RefCounted
## City V2 civil calendar. New worlds arrive on July 1 of Year 1 (existing
## geography begins in its summer climate). Each non-leap month consumes
## exactly 180 speed-adjusted real seconds; civil days retain existing
## 24-hour economy and 365-day biological/seasonal clocks.
const MONTHS:=["January","February","March","April","May","June","July","August","September","October","November","December"]
const MONTH_DAYS:=[31,28,31,30,31,30,31,31,30,31,30,31]
const MONTH_SECONDS:=180.0
const START_DAY:=181
# Historical save-validation ceiling remains unchanged. Live clock retains
# at most one queued day beyond the one becoming due; a stalled renderer/background app
# cannot bank a year and suddenly spend it in a burst.
const CREDIT_LIMIT:=2160.0
const PLAYER_SPEEDS:=[0.0,1.0,2.0,3.0,5.0]

static func player_speed(value:float)->float:
	if not is_finite(value) or value<=0.0:return 0.0
	# Old 4x and developer 8/30/120x controls map to the nearest supported
	# rate without altering any already completed day or receipt.
	if value>=4.0:return 5.0
	if value>=2.5:return 3.0
	if value>=1.5:return 2.0
	return 1.0

static func live_credit(day:int,previous:float,elapsed:float,speed:float)->float:
	var prior:=maxf(0.0,previous) if is_finite(previous) else 0.0
	var delta:=maxf(0.0,elapsed) if is_finite(elapsed) else 0.0
	return minf(day_seconds(day)+day_seconds(day+1),prior+delta*player_speed(speed))
const SEASONS:=["Spring","Summer","Rainy / Autumn","Winter"]
const SOW:={"PLT-000027":[0,2],"PLT-000008":[0,1],"PLT-000005":[0,1],"PLT-000042":[0,1],"PLT-000061":[0,1],"PLT-000007":[0,2]}
const HARVEST:={"PLT-000027":[2],"PLT-000008":[1],"PLT-000005":[1,2],"PLT-000042":[0,1],"PLT-000061":[0,1,2],"PLT-000007":[1,2]}

static func date(day:int)->Dictionary:
	var ordinal:=maxi(0,day)+START_DAY
	@warning_ignore("integer_division")
	var year:int=ordinal/365+1
	var left:=posmod(ordinal,365)
	var month:=0
	while month<11 and left>=MONTH_DAYS[month]:
		left-=int(MONTH_DAYS[month]);month+=1
	return {"year":year,"month":month,"name":MONTHS[month],"day":left+1,"month_days":int(MONTH_DAYS[month]),"season":SEASONS[season_slot(day)]}

static func day_seconds(day:int)->float:
	return MONTH_SECONDS/float(date(day).month_days)

static func season_slot(day:int)->int:
	# Match the existing V2 environmental climate slot exactly. Rainfall
	# remains regional and is not fabricated in deserts or frozen terrain.
	var model_day:=posmod(day+180,365)
	return [3,0,1,2][posmod(floori((model_day+45.0)/91.25),4)]

static func sow_allowed(asset:String,day:int)->bool:
	return season_slot(day) in SOW.get(asset,[])
static func harvest_allowed(asset:String,day:int)->bool:
	return season_slot(day) in HARVEST.get(asset,[])
static func first_harvest_day(asset:String,mature:int)->int:
	if not HARVEST.has(asset):return -1
	var d:=mature
	for _season in 5:
		if harvest_allowed(asset,d):return d
		var local:=posmod(d+180,365)
		var next:=365
		for boundary in [47,138,229,320]:
			if boundary>local:next=boundary;break
		d+=next-local
	return -1
static func names(slots:Array)->String:
	var result:PackedStringArray=[]
	for slot in slots:result.append(SEASONS[int(slot)])
	return ", ".join(result)
