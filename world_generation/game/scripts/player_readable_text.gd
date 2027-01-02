extends RefCounted
## Presentation only. Keep exact stable identifiers in owner state, callbacks,
## search and QA snapshots; do not put them in a player's ordinary prose.
static var _parenthetical:RegEx
static var _asset:RegEx
static var _building:RegEx

static func clean(value:String)->String:
	if _parenthetical==null:
		# Canonical art IDs, actual site IDs and recorded job IDs; don't match
		# ordinary quantities, dimensions, technology ranks or dates.
		var id_pattern:="(?:CIT-SPC-[0-9]{6}(?:-[a-z0-9]+)*|BUILDJOB-[0-9]{5,9}|BUILD-[0-9]{5,9}|(?:JUV-)?[A-Z]{3}-[0-9]{6})"
		_parenthetical=RegEx.create_from_string(" *\\("+id_pattern+"\\)")
		_asset=RegEx.create_from_string("(?<![A-Za-z0-9-])(?:CIT-SPC-[0-9]{6}(?:-[a-z0-9]+)*|(?:JUV-)?[A-Z]{3}-[0-9]{6})(?![A-Za-z0-9-])")
		_building=RegEx.create_from_string("(?<![A-Za-z0-9-])BUILD(?:JOB)?-[0-9]{5,9}(?![A-Za-z0-9-])")
	var result:=_parenthetical.sub(value,"",true)
	result=_asset.sub(result,"related design",true)
	result=_building.sub(result,"existing project",true)
	return result
