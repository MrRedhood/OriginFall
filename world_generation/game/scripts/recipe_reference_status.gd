extends RefCounted
## Read-only wording shared by tap profiles and the full World guide.
## This does not grant tech, stock, station access or authorize job enqueue.
static func describe(recipe:Dictionary,construction_catalog)->String:
	if construction_catalog==null:return ""
	var d:Dictionary=construction_catalog.definition(str(recipe.get("workstation","")))
	if d.is_empty():return "Station unavailable in the current terrestrial preview; future environmental/site support required."
	var blockers:Array=d.get("operation_blockers",[])
	if recipe.get("id")=="felt" and recipe.get("workstation")=="BLD-000100" and blockers==["Process water and cloth washing are not yet simulated"] and construction_catalog.has_method("local_water_view"):
		return "Conditional local water service: 2 delivered raw rainwater stock units per accepted job, from a completed nearby catchment. Bronze Age workshop entitlement required; not unlocked by this reference."
	if not blockers.is_empty():return "Operation service blockers: "+", ".join(blockers)
	return ""
