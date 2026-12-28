extends SceneTree
const Planet = preload("res://planet_world.gd")
const Construction = preload("res://game/scripts/building_construction.gd")
const Workforce = preload("res://game/scripts/originai_workforce.gd")
const ASSETS = {"farms":0,"wells":0,"workshops":0,"trees":0}
const STORES = {"food":400000,"water":400000,"timber":0,"tools":0}
const WELL = "BUILD-00000005"

# The test uses the shipped construction definitions with an isolated stock provider.
class TestStock:
	var clock := 0
	func reserve_inputs(): pass
	func available(): pass
	func reservation(): pass
	func consume_reservation(): pass
	func release_reservation(): pass

func _initialize():
	var world = Planet.new()
	var owner = Construction.new()
	var defs = JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	var base = Construction.new()
	assert(base.configure(world,TestStock.new(),defs))
	var expanded=preload("res://game/scripts/campus_catalog.gd").expand(defs)
	assert(owner.configure(world,TestStock.new(),expanded))
	assert(owner.definitions().size()==110)
	assert(owner._predecessor_definition_ids(base.catalog_fingerprint()).size()==95)
	var presenter=preload("res://game/scripts/building_presenter.gd").new()
	assert(presenter.bind(world,owner))
	presenter.free()
	var timed = base.create_workforce([0,0],3,50,ASSETS,STORES)
	base.follow_calendar(timed)
	assert(base.advance_budget(3,1).ok and int(timed.residents(0,1).day)==1)
	assert(base.advance_budget(3,3).ok and int(timed.residents(0,1).day)==3)
	assert(base.advance_budget(3,1).ok and int(timed.residents(0,1).day)==3)
	assert(owner.definition("BLD-910001").name=="Arcane University")
	assert(owner.definition("BLD-910015").name=="University of Applied Science")
	for n in [1,2,5,15]:
		var id := "BUILD-%08d" % n
		owner._records[id]={"id":id,"definition_id":"BLD-%06d" % (910000+n),"status":"complete","condition":10000,"lat":0.0,"lon":float(20*n)/Planet.RADIUS_M}
	var pulses := []
	owner.campus_activity.connect(func(site): pulses.append(site))
	var api = owner.create_workforce([0,0],1,800,ASSETS,STORES)
	assert(api.professions().size()==717)
	var book:Dictionary=api.spellbook()
	assert(book.ok and book.spells.size()==216 and book.known.size()<216)
	for role in api.professions():
		if role.id>=664:
			assert(role.workplaces.size()==1 and not owner.definition(role.workplaces[0]).is_empty())
	assert(not api.advertise("BUILD-00000015",664,1))
	assert(not api.advertise("BUILD-00000001",567,1))
	assert(not api.advertise(WELL,668,4))
	owner._records[WELL].status="building"
	var report:Dictionary
	for day in 40:
		report=api.tick()
		assert(report.ok and report.spells.water==0 and not report.magic.has("mode"))
	print("CAMPUS_RESEARCH ", report.magic.research," technology=",report.magic.technology," mana=",report.magic.mana)
	assert(report.magic.mana>0 and report.magic.research>=16 and report.magic.technology>=24)
	owner._records[WELL].status="complete"
	var junctions := [[0,0],[50.0/Planet.RADIUS_M,0.0],[0.0,100.0/Planet.RADIUS_M]]
	assert(not api.advertise_by_road(WELL,668,4,junctions,[[0,1]]))
	assert(api.advertise_by_road(WELL,668,4,junctions,[[0,1],[1,2]]))
	assert(api.checkpoint().sites[WELL].path==junctions)
	var beacon=preload("res://game/scripts/campus_beacon.gd").new()
	assert(beacon.build("BLD-910005",api.professions()))
	var twin = Workforce.new()
	assert(twin.restore(owner,world,api.checkpoint()))
	var total := 0
	for day in 140:
		var before := int(report.water)
		report=api.tick()
		assert(report.ok and report==twin.tick())
		assert(int(report.water)==before-800+int(report.spells.water))
		total+=int(report.spells.water)
		beacon.present(report,true)
		if report.spells.water>0:
			assert(beacon._pulse>0)
	beacon.free()
	assert(total>0 and WELL in pulses)
	assert(api.spellbook().known.size()==216)
	owner._records[WELL].condition=0
	for day in 5:
		assert(api.tick().spells.water==0)
	print("CAMPUS_OK professions=717 spells=216 magic_sites=14 water=",total)
	quit()
