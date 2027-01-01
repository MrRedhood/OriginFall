extends RefCounted
const Power=preload("res://game/scripts/city_commissioned_power.gd")
const Aromatic=preload("res://game/scripts/city_aromatic_process.gd")
const PaidMetallurgy=preload("res://game/scripts/city_paid_metallurgy.gd")
const PaidKiln=preload("res://game/scripts/city_paid_kiln.gd")
## Read-only wording shared by tap profiles and the full World guide.
## This does not grant tech, stock, station access or authorize job enqueue.
static func describe(recipe:Dictionary,construction_catalog)->String:
	if construction_catalog==null:return ""
	var d:Dictionary=construction_catalog.definition(str(recipe.get("workstation","")))
	if d.is_empty():return "Station unavailable in the current terrestrial preview; future environmental/site support required."
	var blockers:Array=d.get("operation_blockers",[])
	if recipe.get("id")=="felt" and recipe.get("workstation")=="BLD-000100" and blockers==["Process water and cloth washing are not yet simulated"] and construction_catalog.has_method("local_water_view"):
		return "Conditional local water service: 2 delivered raw rainwater stock units per accepted job, from a completed nearby catchment. Bronze Age workshop entitlement required; not unlocked by this reference."
	if Aromatic.accepts(d,recipe,construction_catalog.has_method("tile_placement_enabled") and construction_catalog.tile_placement_enabled()):
		return "Conditional sealed extraction requires 2 rainwater, 2 dry firewood and 1 clay pot per batch in addition to the plant feed. The workshop holds 12 sealed vessels with no disposal service."
	if PaidMetallurgy.accepts(d,recipe,construction_catalog.has_method("tile_placement_enabled") and construction_catalog.tile_placement_enabled()):return "Conditional exact paid manual metal stock: owned metal, charcoal and fireclay, named labor, paid original research and elapsed work. No general utilities or legacy unaccounted recipe."
	if PaidKiln.accepts(d,recipe,construction_catalog.has_method("tile_placement_enabled") and construction_catalog.tile_placement_enabled()):return "Conditional paid kiln service: exact finite fuel, feedstock, labor and time in the abstract game ledger; no general heat or other blocked recipe is authorized."
	if Power.accepts(d,recipe,construction_catalog.has_method("tile_placement_enabled") and construction_catalog.tile_placement_enabled()):return "Conditional commissioned power: one exact paid electric sawmill, owned inputs, commissioned solar feeder and full daily named-labor electricity authorization. No guaranteed output or other powered recipe."
	if not blockers.is_empty():return "Operation service blockers: "+", ".join(blockers)
	return ""
