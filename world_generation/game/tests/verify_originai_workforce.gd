extends SceneTree
const Planet = preload("res://planet_world.gd")
const Construction = preload("res://game/scripts/building_construction.gd")
const Workforce = preload("res://game/scripts/originai_workforce.gd")

func _initialize():
	var world = Planet.new()
	world.world_seed = -876543210123456789
	var owner = Construction.new()
	# Isolated construction fixture using the actual owner and condition checks.
	owner._world = world
	owner._world_seed = world.world_seed
	var id := "BUILD-00000001"
	var clinic := "BLD-000811"
	owner._defs = {clinic:{"id":clinic}}
	var entrance := 1100.0/Planet.RADIUS_M
	owner._records[id] = {"id":id,"definition_id":clinic,"status":"complete","condition":10000,"lat":0.0,"lon":entrance}
	var api = owner.create_workforce([0.0,0.0],4,800,{"farms":0,"wells":0,"workshops":0,"trees":0},{"food":20000,"water":20000,"timber":0,"tools":0})
	assert(api != null)
	var roles: Array = api.professions()
	assert(roles.size() >= 500 and roles[0].name=="Doctor")
	assert(not api.advertise("BUILD-00000002",1,2))
	owner._records[id].status="building"
	assert(not api.advertise(id,1,2))
	assert(api.tick().shifts==0)
	for row in api.residents(0,800).rows:
		assert(row.job==null)
	owner._records[id].status="complete"
	assert(not api.advertise(id,11,1))
	assert(api.advertise(id,1,2))
	assert(not api.advertise(id,1,2))
	var on_site := false
	var traveled := false
	for step in 9:
		var report:Dictionary = api.tick()
		assert(report.ok and report.shifts<=2)
		var snap:Dictionary = api.residents(0,800)
		assert(snap.ok)
		var seen := 0
		for row in snap.rows:
			if row.job==null:
				continue
			seen+=1
			assert(row.age>=18 and row.job.title=="Doctor" and row.job.instance_id==id)
			if row.job.phase=="Outbound":
				assert(row.position_rad[1]>0 and row.position_rad[1]<entrance)
				traveled=true
			if row.job.phase=="Working":
				assert(row.position_rad[1]==entrance)
				on_site=true
		assert(seen==2)
	assert(on_site and traveled)
	var saved:Dictionary = api.checkpoint()
	var other = Workforce.new()
	assert(other.restore(owner,world,saved))
	assert(other.residents(0,800)==api.residents(0,800))
	owner._records[id].condition=1000
	for i in 5:
		var r:Dictionary = api.tick()
		assert(r.ok and r.shifts==0 and r==other.tick())
	for row in api.residents(0,800).rows:
		assert(row.job==null)
	owner._records.erase(id)
	var demolished = Workforce.new()
	assert(demolished.restore(owner,world,saved))
	for row in demolished.residents(0,800).rows:
		if row.job!=null:
			assert(not row.job.workplace_available and row.job.phase!="Working")
	for step in 6:
		var result:Dictionary = demolished.tick()
		assert(result.ok and result.shifts==0 and result.care==0)
	for row in demolished.residents(0,800).rows:
		assert(row.job==null)
	print("WORKFORCE_OK missing unfinished incompatible demolition roles=",roles.size()," doctors=2 arrival closure replay")
	quit()
