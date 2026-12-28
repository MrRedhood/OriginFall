extends SceneTree
const Planet = preload("res://planet_world.gd")
const Construction = preload("res://game/scripts/building_construction.gd")
const Workforce = preload("res://game/scripts/originai_workforce.gd")
const ASSETS = {"farms":0,"wells":0,"workshops":0,"trees":0}
const STORES = {"food":100000,"water":100000,"timber":0,"tools":0}
const SKY = "BUILD-00000001"
const WELL = "BUILD-00000002"

func _initialize():
	var world = Planet.new()
	var owner = Construction.new()
	owner._world = world
	owner._world_seed = world.world_seed
	for id in [SKY,WELL]:
		var definition := "PBL-000052" if id==SKY else "BLD-000033"
		owner._defs[definition]={"id":definition}
		owner._records[id]={"id":id,"definition_id":definition,"status":"complete","condition":10000,"lat":0.0,"lon":100.0/Planet.RADIUS_M}
	var plain = owner.create_workforce([0,0],1,800,ASSETS,STORES,"realistic")
	assert(not plain.advertise(SKY,665,8))
	var copy = Workforce.new()
	assert(copy.restore(owner,world,plain.checkpoint()))
	assert(copy.tick().magic.mode=="realistic")
	assert(owner.create_workforce([0,0],1,800,ASSETS,STORES,"unknown")==null)
	for mode in ["low_fantasy","high_fantasy"]:
		var api = owner.create_workforce([0,0],1,800,ASSETS,STORES,mode)
		assert(api.professions().size()>=672)
		assert(not api.advertise(WELL,668,4))
		assert(api.advertise(SKY,665,8))
		var report:Dictionary
		for day in 10:
			report=api.tick()
			assert(report.ok and report.magic.mode==mode)
		assert(report.magic.mana>0)
		assert(not api.advertise(SKY,668,1))
		var junctions := [[0,0],[50.0/Planet.RADIUS_M,0.0],[0.0,100.0/Planet.RADIUS_M]]
		assert(not api.advertise_by_road(WELL,668,4,junctions,[[0,1]]))
		assert(api.advertise_by_road(WELL,668,4,junctions,[[0,1],[1,2]]))
		assert(api.checkpoint().sites[WELL].path==junctions)
		var twin = Workforce.new()
		assert(twin.restore(owner,world,api.checkpoint()))
		var total := 0
		for day in 12:
			var before := int(report.water)
			report=api.tick()
			assert(report.ok and report==twin.tick())
			assert(int(report.water)==before-800+int(report.spells.water))
			assert(report.spells.water==report.spells.spent)
			total+=int(report.spells.water)
		assert(total>0)
		owner._records[WELL].condition=0
		for day in 5:
			assert(api.tick().spells.water==0)
		owner._records[WELL].condition=10000
		print("MAGIC_OK ",mode," water=",total)
	quit()
